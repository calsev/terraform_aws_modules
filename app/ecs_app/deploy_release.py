"""Register and deploy an execution's ECS revision from the applied configuration."""

from __future__ import annotations

import json
import os
import re
import subprocess
import sys
import tempfile
import time
from typing import Any

POLL_SECONDS = float(os.environ.get("RELEASE_POLL_SECONDS", "15"))
# Transient AWS errors are tried again for up to 10 minutes. CodeBuild's timeout for this
# step leaves room for that after CodeDeploy's longest wait (release_build_timeout_minutes).
RETRY_LIMIT = 40
ACTION_PAGE_SIZE = 50
# The repository lifecycle rule keeps this many images with a retention tag.
RETAINED_IMAGES = 1000


def aws(*args: str, request: dict[str, Any] | None = None) -> Any:
    command = ["aws", *args, "--output", "json"]
    if request is None:
        output = subprocess.check_output(command, text=True)
    else:
        # The AWS CLI can read its input file more than once during validation.
        with tempfile.NamedTemporaryFile(mode="w", encoding="utf-8") as body:
            json.dump(request, body)
            body.flush()
            output = subprocess.check_output(
                [*command, "--cli-input-json", f"file://{body.name}"], text=True
            )
    return json.loads(output) if output.strip() else None


def retried(*args: str, request: dict[str, Any] | None = None) -> Any:
    """aws(), tried again after a transient failure that outlasts the CLI's own retries."""
    for attempt in range(1, RETRY_LIMIT + 1):
        try:
            return aws(*args, request=request)
        except subprocess.CalledProcessError:
            if attempt == RETRY_LIMIT:
                raise
            print(
                f"aws {args[0]} {args[1]} failed; trying again",
                file=sys.stderr,
                flush=True,
            )
            time.sleep(POLL_SECONDS)
    raise AssertionError("unreachable")


def digest(value: str) -> str:
    if not re.fullmatch(r"sha256:[a-f0-9]{64}", value):
        raise ValueError("The deployment has no valid published image digest")
    return value


def producer_digest(repository: str, producer: str) -> str:
    retained = aws(
        "ecr",
        "describe-images",
        "--repository-name",
        repository,
        "--image-ids",
        f"imageTag={os.environ['RELEASE_PRODUCER_TAG']}",
        "--query",
        "imageDetails[0].imageDigest",
    )
    selected = digest(retained or "")
    # Newest first, a page at a time, stopping at the newest successful release of the digest
    token = ""
    while True:
        page = aws(
            "codepipeline",
            "list-action-executions",
            "--pipeline-name",
            producer,
            "--max-items",
            str(ACTION_PAGE_SIZE),
            *(["--starting-token", token] if token else []),
        )
        for action in page.get("actionExecutionDetails", []):
            published = (
                action.get("output", {})
                .get("outputVariables", {})
                .get("PUBLISHED_DIGEST")
            )
            if (
                action.get("stageName") != "ImageManifest"
                or action.get("actionName") != "Deploy"
                or action.get("status") != "Succeeded"
                or published != selected
            ):
                continue
            status = aws(
                "codepipeline",
                "get-pipeline-execution",
                "--pipeline-name",
                producer,
                "--pipeline-execution-id",
                action["pipelineExecutionId"],
                "--query",
                "pipelineExecution.status",
            )
            if status == "Succeeded":
                return selected
        token = page.get("NextToken") or ""
        if not token:
            break
    raise ValueError(f"No successful producer release published {selected}: {producer}")


def verify_lifecycle(repository: str) -> None:
    result = aws("ecr", "get-lifecycle-policy", "--repository-name", repository)
    rules = json.loads(result["lifecyclePolicyText"])["rules"]
    first = min(rules, key=lambda rule: rule["rulePriority"])
    selection = first["selection"]
    if (
        selection.get("tagStatus") != "tagged"
        or selection.get("tagPatternList") != ["deployed-*"]
        or selection.get("countType") != "imageCountMoreThan"
        or selection.get("countNumber", 0) < RETAINED_IMAGES
    ):
        raise ValueError(f"The retention lifecycle rule is missing for {repository}")


def register(image: str, selected: str) -> str:
    definition = json.loads(os.environ["RELEASE_TASK_CONFIGURATION"])
    matched = False
    for container in definition["containerDefinitions"]:
        if container["image"] == image:
            container["image"] = f"{image.rsplit(':', 1)[0]}@{selected}"
            matched = True
    if not matched:
        raise ValueError("The applied task configuration has no app image to pin")
    arn = aws("ecs", "register-task-definition", request=definition)["taskDefinition"][
        "taskDefinitionArn"
    ]
    return str(arn)


def deploy(arn: str, repository: str, selected: str) -> None:
    # Obtain the manifest by digest before changing traffic. ECR failures can be
    # reported in an HTTP 200, so require an image before starting the deploy.
    image = aws(
        "ecr",
        "batch-get-image",
        "--repository-name",
        repository,
        "--image-ids",
        f"imageDigest={selected}",
    )["images"][0]
    # Terraform gives a service no tasks until its image exists, which is now.
    aws(
        "ecs",
        "update-service",
        "--cluster",
        os.environ["RELEASE_CLUSTER"],
        "--service",
        os.environ["RELEASE_SERVICE"],
        "--desired-count",
        os.environ["RELEASE_DESIRED_COUNT"],
    )
    spec = json.loads(os.environ["RELEASE_APP_SPEC"])
    spec["Resources"][0]["TargetService"]["Properties"]["TaskDefinition"] = arn
    deployment = aws(
        "deploy",
        "create-deployment",
        request={
            "applicationName": os.environ["RELEASE_APPLICATION"],
            "deploymentGroupName": os.environ["RELEASE_DEPLOYMENT_GROUP"],
            "revision": {
                "revisionType": "AppSpecContent",
                "appSpecContent": {"content": json.dumps(spec)},
            },
        },
    )
    deployment_id = deployment["deploymentId"]
    print(f"Waiting for {deployment_id} to deploy {arn}", file=sys.stderr, flush=True)
    while True:
        # Each poll is its own retried call, so a transient error does not end the wait
        status = retried(
            "deploy",
            "get-deployment",
            "--deployment-id",
            deployment_id,
            "--query",
            "deploymentInfo.status",
        )
        if status == "Succeeded":
            break
        if status not in {
            "Created",
            "InProgress",
            "Pending",
            "Queued",
            "Ready",
            "Baking",
        }:
            raise ValueError(f"CodeDeploy {deployment_id} ended with status {status}")
        time.sleep(POLL_SECONDS)
    retain(repository, selected, image)


def retain(repository: str, selected: str, image: dict[str, Any]) -> None:
    """Move the service's retention tag to the deployed digest, retrying transient errors."""
    retention_tag = os.environ["RELEASE_RETENTION_TAG"]
    request = {
        "repositoryName": repository,
        "imageDigest": selected,
        "imageTag": retention_tag,
        "imageManifest": image["imageManifest"],
    }
    if media_type := image.get("imageManifestMediaType"):
        request["imageManifestMediaType"] = media_type
    for attempt in range(1, RETRY_LIMIT + 1):
        try:
            # Checked on each attempt: a write that failed after it landed needs no repeat.
            current = aws(
                "ecr",
                "list-images",
                "--repository-name",
                repository,
                "--filter",
                "tagStatus=TAGGED",
                "--query",
                f"imageIds[?imageTag=='{retention_tag}'].imageDigest | [0]",
            )
            if current != selected:
                aws("ecr", "put-image", request=request)
            return
        except subprocess.CalledProcessError:
            if attempt == RETRY_LIMIT:
                raise
            print(
                f"{retention_tag} not yet moved; trying again",
                file=sys.stderr,
                flush=True,
            )
            time.sleep(POLL_SECONDS)


def main() -> None:
    source_image = os.environ["RELEASE_SOURCE_IMAGE"]
    repository = source_image.split("/", 1)[1].rsplit(":", 1)[0]
    prepare = os.environ.get("RELEASE_PREPARE") == "true"
    producer = os.environ.get("RELEASE_PRODUCER_PIPELINE")
    pinned = os.environ.get("RELEASE_TASK_DEFINITION", "")
    if producer:
        selected = producer_digest(repository, producer)
    else:
        selected = digest(os.environ.get("RELEASE_PUBLISHED_DIGEST", ""))
    verify_lifecycle(repository)
    arn = pinned if pinned else register(source_image, selected)
    family = os.environ["RELEASE_TASK_FAMILY"]
    if not re.fullmatch(re.escape(family) + r":[1-9][0-9]*", arn):
        raise ValueError("The pipeline supplied an invalid pinned task definition ARN")
    if not prepare:
        deploy(arn, repository, selected)
    print(arn)


if __name__ == "__main__":
    main()
