"""Waits until a wait_for_old_tasks task may start, then names the image it was approved for.

post_deploy_task.sh runs this before ecs run-task for a post_deploy_task_map entry with
wait_for_old_tasks = true. It polls the app's service until:

1. exactly one task set is PRIMARY, and every other one reports zero desired, pending and
   running tasks (CodeDeploy reports success before the old task set even scales down);
2. every service task not started by the PRIMARY task set is STOPPED (traffic has moved and
   connections have drained), the PRIMARY task set has a RUNNING task, and its live tasks run
   one image digest from the PRIMARY revision's pinned app image.

It prints the verified task definition ARN and the task's overrides with the container's
(POST_DEPLOY_CONTAINER) environment extended by that digest, the build identifiers (the
__IMAGE_BUILD_LABEL__ label) of the image's runnable platform manifests and the service, which
the task's command compares with its own image and the service before doing any work. A failed or incomplete AWS call
leaves a poll unresolved. It exits 1 at the deadline. Progress goes to stderr.

Only the AWS CLI and the standard library: CodeBuild runs it with the image's python3.
"""

import http.client
import json
import os
import re
import signal
import subprocess
import sys
import time
import urllib.request
from typing import Any, NoReturn, cast

POLL_SECONDS = 15
DESCRIBE_TASKS_BATCH = 100  # The most ARNs ecs describe-tasks takes per call
BUILD_ID_LABEL = "__IMAGE_BUILD_LABEL__"
INDEX_MEDIA_TYPES = (
    "application/vnd.oci.image.index.v1+json",
    "application/vnd.docker.distribution.manifest.list.v2+json",
)
MANIFEST_MEDIA_TYPES = (
    "application/vnd.oci.image.manifest.v1+json",
    "application/vnd.docker.distribution.manifest.v2+json",
)
# buildx attaches attestation manifests to the index with this annotation and platform unknown/unknown
ATTESTATION_ANNOTATION = "vnd.docker.reference.type"

Json = dict[str, Any]


class Unresolved(Exception):
    """This poll could not establish that the task may start; poll again."""


class WaitExpired(Exception):
    """The task's wait deadline expired during a poll or sleep."""


def log(message: str) -> None:
    print(message, file=sys.stderr, flush=True)


def aws(*args: str) -> Json:
    """Run an AWS CLI command and return its JSON output; a failure leaves the poll unresolved."""
    operation = f"aws {' '.join(args[:2])}"
    try:
        result = subprocess.run(
            ["aws", *args, "--output", "json"], capture_output=True, text=True
        )
    except WaitExpired as error:
        raise WaitExpired(f"{operation} did not finish") from error
    if result.returncode != 0:
        raise Unresolved(f"aws {' '.join(args[:2])} failed: {result.stderr.strip()}")
    try:
        parsed = json.loads(result.stdout or "{}")
    except json.JSONDecodeError as error:
        raise Unresolved(
            f"aws {' '.join(args[:2])} printed no JSON: {error}"
        ) from error
    if not isinstance(parsed, dict):
        raise Unresolved(f"aws {' '.join(args[:2])} printed no JSON object")
    return cast(Json, parsed)


def as_list(value: Any) -> list[Json]:
    return [
        cast(Json, item)
        for item in cast(list[Any], value or [])
        if isinstance(item, dict)
    ]


def primary_task_set(cluster: str, service: str) -> tuple[str, str]:
    result = aws(
        "ecs", "describe-services", "--cluster", cluster, "--services", service
    )
    if result.get("failures"):
        raise Unresolved(f"describe-services failures: {result['failures']}")
    services = as_list(result.get("services"))
    if len(services) != 1:
        raise Unresolved(f"describe-services returned {len(services)} services")
    task_sets = as_list(services[0].get("taskSets"))
    primary = [
        task_set for task_set in task_sets if task_set.get("status") == "PRIMARY"
    ]
    if len(primary) != 1 or not primary[0].get("id"):
        raise Unresolved(f"{len(primary)} PRIMARY task sets")
    revision = str(primary[0].get("taskDefinition") or "")
    if not re.fullmatch(
        r"arn:[^:]+:ecs:[^:]+:[^:]+:task-definition/[^:]+:[1-9][0-9]*", revision
    ):
        raise Unresolved("PRIMARY has no valid task definition revision")
    for task_set in task_sets:
        if task_set is primary[0]:
            continue
        counts = {
            name: task_set.get(name)
            for name in ("computedDesiredCount", "pendingCount", "runningCount")
        }
        if any(count != 0 for count in counts.values()):
            raise Unresolved(
                f"old task set {task_set.get('id')} is not scaled to zero: {counts}"
            )
    return str(primary[0]["id"]), revision


def service_task_arns(cluster: str, service: str) -> list[str]:
    """Every task of the service, RUNNING and STOPPED desired status, across all pages.

    startedBy cannot be combined with desiredStatus in ListTasks, so this lists both and
    tells old from new by startedBy, without relying on old taskSets[] entries.
    """
    arns: list[str] = []
    for desired_status in ("RUNNING", "STOPPED"):
        token = ""
        while True:
            # The CLI's own pagination: --max-items pages, NextToken continues
            page = aws(
                "ecs",
                "list-tasks",
                "--cluster",
                cluster,
                "--service-name",
                service,
                "--desired-status",
                desired_status,
                "--max-items",
                str(DESCRIBE_TASKS_BATCH),
                *(["--starting-token", token] if token else []),
            )
            listed = page.get("taskArns")
            if not isinstance(listed, list):
                raise Unresolved(
                    f"list-tasks for {desired_status} returned no taskArns"
                )
            arns.extend(str(arn) for arn in cast(list[Any], listed))
            token = str(page.get("NextToken") or "")
            if not token:
                break
    return sorted(set(arns))


def describe_tasks(cluster: str, arns: list[str]) -> list[Json]:
    tasks: list[Json] = []
    for start in range(0, len(arns), DESCRIBE_TASKS_BATCH):
        batch = arns[start : start + DESCRIBE_TASKS_BATCH]
        described = aws(
            "ecs", "describe-tasks", "--cluster", cluster, "--tasks", *batch
        )
        if described.get("failures"):
            raise Unresolved(f"describe-tasks failures: {described['failures']}")
        found = as_list(described.get("tasks"))
        if {task.get("taskArn") for task in found} != set(batch):
            raise Unresolved("describe-tasks did not account for every requested task")
        if any(not task.get("lastStatus") for task in found):
            raise Unresolved("describe-tasks returned a task with no lastStatus")
        tasks.extend(found)
    return tasks


def serving_revision(
    cluster: str, service: str, container: str, repo_url: str
) -> tuple[str, str]:
    primary_id, revision = primary_task_set(cluster, service)
    tasks = describe_tasks(cluster, service_task_arns(cluster, service))
    old_live = [
        f"{task.get('taskArn')} ({task.get('lastStatus')})"
        for task in tasks
        if task.get("startedBy") != primary_id and task.get("lastStatus") != "STOPPED"
    ]
    if old_live:
        raise Unresolved(f"older tasks not yet STOPPED: {', '.join(old_live)}")
    primary_live = [
        task
        for task in tasks
        if task.get("startedBy") == primary_id and task.get("lastStatus") != "STOPPED"
    ]
    if not any(task.get("lastStatus") == "RUNNING" for task in primary_live):
        raise Unresolved(f"PRIMARY task set {primary_id} has no RUNNING task")
    digests: set[str] = set()
    for task in primary_live:
        if task.get("taskDefinitionArn") != revision:
            raise Unresolved(
                f"PRIMARY task {task.get('taskArn')} has a different revision"
            )
        matching = [
            item
            for item in as_list(task.get("containers"))
            if item.get("name") == container
        ]
        if len(matching) != 1 or not matching[0].get("imageDigest"):
            raise Unresolved(
                f"PRIMARY task {task.get('taskArn')} reports no image digest for {container}"
            )
        if not re.fullmatch(
            re.escape(repo_url) + r"@sha256:[a-f0-9]{64}", str(matching[0].get("image"))
        ):
            raise Unresolved(
                f"PRIMARY task {task.get('taskArn')} has no pinned app image"
            )
        digests.add(str(matching[0]["imageDigest"]))
    if len(digests) != 1:
        raise Unresolved(
            f"PRIMARY tasks do not run one image digest: {sorted(digests)}"
        )
    return revision, digests.pop()


def get_manifest(repository: str, digest: str) -> Json:
    got = aws(
        "ecr",
        "batch-get-image",
        "--repository-name",
        repository,
        "--image-ids",
        f"imageDigest={digest}",
        "--accepted-media-types",
        *INDEX_MEDIA_TYPES,
        *MANIFEST_MEDIA_TYPES,
    )
    images = as_list(got.get("images"))
    if (
        got.get("failures")
        or not images
        or any(
            cast(Json, image.get("imageId") or {}).get("imageDigest") != digest
            or not image.get("imageManifest")
            for image in images
        )
    ):
        raise Unresolved(
            f"batch-get-image found no manifest for {digest}: {got.get('failures')}"
        )
    # ECR can return the same digest and manifest once for each of its tags.
    manifests = {str(image["imageManifest"]) for image in images}
    if len(manifests) != 1:
        raise Unresolved(f"batch-get-image returned conflicting manifests for {digest}")
    try:
        return cast(Json, json.loads(manifests.pop()))
    except json.JSONDecodeError as error:
        raise Unresolved(f"manifest {digest} is not JSON: {error}") from error


def build_id(repository: str, manifest: Json) -> str:
    config_digest = str(cast(Json, manifest.get("config") or {}).get("digest") or "")
    if not config_digest:
        raise Unresolved("an image manifest names no config")
    url = str(
        aws(
            "ecr",
            "get-download-url-for-layer",
            "--repository-name",
            repository,
            "--layer-digest",
            config_digest,
        ).get("downloadUrl")
        or ""
    )
    if not url:
        raise Unresolved(f"no download URL for config {config_digest}")
    try:
        with urllib.request.urlopen(
            url, timeout=30
        ) as response:  # noqa: S310 (ECR's presigned URL)
            config = cast(Json, json.loads(response.read()))
    except WaitExpired as error:
        raise WaitExpired(
            f"download of image config {config_digest} did not finish"
        ) from error
    except (OSError, ValueError, http.client.HTTPException) as error:
        raise Unresolved(
            f"config {config_digest} could not be read: {error}"
        ) from error
    labels = cast(Json, cast(Json, config.get("config") or {}).get("Labels") or {})
    value = str(labels.get(BUILD_ID_LABEL) or "")
    if not value:
        raise Unresolved(f"config {config_digest} has no {BUILD_ID_LABEL} label")
    return value


def build_ids(repository: str, digest: str) -> list[str]:
    """The build identifiers of the image's runnable manifests: one, or one per platform."""
    manifest = get_manifest(repository, digest)
    media_type = str(manifest.get("mediaType") or "")
    if media_type in MANIFEST_MEDIA_TYPES or "manifests" not in manifest:
        return [build_id(repository, manifest)]
    runnable = [
        entry
        for entry in as_list(manifest.get("manifests"))
        if ATTESTATION_ANNOTATION not in cast(Json, entry.get("annotations") or {})
        and cast(Json, entry.get("platform") or {}).get("os") not in (None, "unknown")
    ]
    if not runnable:
        raise Unresolved(f"index {digest} has no runnable platform manifest")
    return sorted(
        {
            build_id(repository, get_manifest(repository, str(entry.get("digest"))))
            for entry in runnable
        }
    )


def poll(cluster: str, service: str, container: str, repo_url: str) -> Json:
    revision, digest = serving_revision(cluster, service, container, repo_url)
    return {
        "revision": revision,
        "digest": digest,
        "build_ids": build_ids(repo_url.split("/", 1)[1], digest),
    }


def with_approved_image(
    overrides: Json, container: str, cluster: str, service: str, approved: Json
) -> Json:
    """overrides, with the approved image and the service added to the container's environment."""
    added = {
        "ECS_APP_APPROVED_IMAGE_DIGEST": str(approved["digest"]),
        "ECS_APP_APPROVED_IMAGE_BUILD_IDS": ",".join(
            cast(list[str], approved["build_ids"])
        ),
        "ECS_APP_CLUSTER": cluster,
        "ECS_APP_CONTAINER": container,
        "ECS_APP_SERVICE": service,
    }
    entries = as_list(overrides.get("containerOverrides"))
    if not any(entry.get("name") == container for entry in entries):
        entries.append({"name": container})
    for entry in entries:
        if entry.get("name") == container:
            kept = [
                item
                for item in as_list(entry.get("environment"))
                if item.get("name") not in added
            ]
            entry["environment"] = kept + [
                {"name": name, "value": value} for name, value in added.items()
            ]
    return {**overrides, "containerOverrides": entries}


def fail(message: str) -> NoReturn:
    log(message)
    sys.exit(1)


def main() -> None:
    cluster = os.environ["POST_DEPLOY_CLUSTER"]
    service = os.environ["POST_DEPLOY_SERVICE"]
    repo_url = os.environ["POST_DEPLOY_REPOSITORY_URL"]
    container = os.environ["POST_DEPLOY_CONTAINER"]
    overrides = cast(Json, json.loads(os.environ["POST_DEPLOY_OVERRIDES"]))
    deadline = time.monotonic() + float(sys.argv[1])
    log(f"Waiting for the old tasks of service {service} to stop")
    pending = f"the serving revision of {service} to be verified"

    def expire(_signum: int, _frame: Any) -> NoReturn:
        raise WaitExpired(pending)

    remaining = deadline - time.monotonic()
    if remaining <= 0:
        fail(f"Timed out waiting: {pending}")
    # This helper runs in its own Linux process. One alarm bounds the entire wait,
    # including AWS CLI retries, pagination and reads from the presigned config URLs.
    signal.signal(signal.SIGALRM, expire)
    signal.setitimer(signal.ITIMER_REAL, remaining)
    try:
        while time.monotonic() < deadline:
            try:
                approved = poll(cluster, service, container, repo_url)
            except Unresolved as error:
                pending = str(error)
                log(f"Waiting: {pending}")
                sleep_for = min(POLL_SECONDS, deadline - time.monotonic())
                if sleep_for > 0:
                    subprocess.run(["sleep", str(sleep_for)], check=False)
                continue
            if time.monotonic() >= deadline:
                break
            log(
                f"Old tasks stopped; approved {approved['digest']} (builds {', '.join(approved['build_ids'])})"
            )
            print(approved["revision"])
            print(
                json.dumps(
                    with_approved_image(
                        overrides, container, cluster, service, approved
                    )
                )
            )
            return
    except WaitExpired as error:
        pending = str(error)
    finally:
        signal.setitimer(signal.ITIMER_REAL, 0)
    fail(f"Timed out waiting: {pending}")


if __name__ == "__main__":
    main()
