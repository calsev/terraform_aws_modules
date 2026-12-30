#!/bin/bash
# Runs one action of an ecs_app pipeline's PreDeploy or PostDeploy stage: a one-off ECS task
# from the app's task definition, with the container's command overridden. Copies the task's
# log here and fails unless the container exits 0. Terraform sets the POST_DEPLOY_* variables
# (named for the first stage that used them) on the CodeBuild project, for either stage.
# A wait_for_old_tasks task (POST_DEPLOY_WAIT_FOR_OLD_TASKS=true) first waits, within the same
# timeout, for a verified PRIMARY revision after the service's old tasks stop.
# The command checks the approved image build and serving state before migrating.
set -euo pipefail

poll_seconds=15
# The stage, for this run's messages and stop reasons: Terraform sets STARTED_BY to pre-deploy-<key> or post-deploy-<key>
if [[ "$POST_DEPLOY_STARTED_BY" == pre-deploy-* ]]; then
  stage=Pre-deploy
else
  stage=Post-deploy
fi

task_arn=""
task_settled=false # Seen stopped, or asked to stop
# A run that ends early (an error, or a TERM or INT signal) stops its task, so a retry never
# runs beside a task that is still going
stop_unsettled_task() {
  if [[ -n "$task_arn" && "$task_settled" == false ]]; then
    echo "Stopping task $task_arn"
    aws ecs stop-task --cluster "$POST_DEPLOY_CLUSTER" --task "$task_arn" \
      --reason "$stage action ended before the task" >/dev/null || true
  fi
}
trap stop_unsettled_task EXIT
trap 'exit 143' TERM INT

overrides=$POST_DEPLOY_OVERRIDES
revision=${RELEASE_TASK_DEFINITION:-$POST_DEPLOY_TASK_DEFINITION}
deadline=""
if [[ "${POST_DEPLOY_WAIT_FOR_OLD_TASKS:-false}" == true ]]; then
  deadline=$((SECONDS + POST_DEPLOY_TIMEOUT_SECONDS)) # The wait counts against the task's timeout
  if ! approved=$(python3 "$POST_DEPLOY_WAIT_SCRIPT" "$POST_DEPLOY_TIMEOUT_SECONDS"); then
    echo "$stage task not started"
    exit 1
  fi
  revision=${approved%%$'\n'*}
  overrides=${approved#*$'\n'}
  if ((SECONDS >= deadline)); then
    echo "$stage task not started: timed out before launch"
    exit 1
  fi
fi
if [[ -z "$revision" ]]; then
  echo "$stage task not started: no deployment revision provided"
  exit 1
fi

run_args=(
  --cluster "$POST_DEPLOY_CLUSTER"
  --task-definition "$revision"
  --capacity-provider-strategy "$POST_DEPLOY_CAPACITY_PROVIDER_STRATEGY"
  --overrides "$overrides"
  --started-by "$POST_DEPLOY_STARTED_BY"
)
if [[ -n "$POST_DEPLOY_NETWORK_CONFIGURATION" ]]; then
  run_args+=(--network-configuration "$POST_DEPLOY_NETWORK_CONFIGURATION")
fi

echo "Starting a one-off task from $revision"
started=$(aws ecs run-task "${run_args[@]}" --query '[tasks[0].taskArn, failures[0].reason]' --output text)
read -r task_arn failure <<<"$started"
if [[ "$task_arn" == None ]]; then
  task_arn=""
  echo "The task did not start: $failure"
  exit 1
fi

task_id=${task_arn##*/}
if [[ -z "$deadline" ]]; then
  deadline=$((SECONDS + POST_DEPLOY_TIMEOUT_SECONDS))
fi
echo "Task $task_id started; waiting up to $(((deadline - SECONDS) / 60)) minutes for it to stop"
timed_out=false
while true; do
  # A call that still fails after the CLI's own retries is tried again here, until the timeout
  status=$(aws ecs describe-tasks --cluster "$POST_DEPLOY_CLUSTER" --tasks "$task_arn" \
    --query 'tasks[0].lastStatus' --output text) || status="unknown (describe-tasks failed)"
  if [[ "$status" == STOPPED ]]; then
    task_settled=true
    break
  fi
  if ((SECONDS >= deadline)); then
    echo "Timed out while $status; stopping the task"
    aws ecs stop-task --cluster "$POST_DEPLOY_CLUSTER" --task "$task_arn" \
      --reason "$stage task timed out" >/dev/null
    task_settled=true
    timed_out=true
    break
  fi
  echo "Status: $status"
  sleep "$poll_seconds"
done

stopped=$(aws ecs describe-tasks --cluster "$POST_DEPLOY_CLUSTER" --tasks "$task_arn" \
  --query "[tasks[0].containers[?name=='$POST_DEPLOY_CONTAINER'].exitCode | [0], tasks[0].stoppedReason]" \
  --output text)
read -r exit_code stopped_reason <<<"$stopped"

stream="$POST_DEPLOY_LOG_STREAM_PREFIX/$POST_DEPLOY_CONTAINER/$task_id"
echo "----- Task log ($POST_DEPLOY_LOG_GROUP $stream) -----"
aws logs filter-log-events --log-group-name "$POST_DEPLOY_LOG_GROUP" --log-stream-names "$stream" \
  --query 'events[].[message]' --output text || echo "(The task log could not be read)"
echo "----- End of task log -----"

if [[ "$timed_out" == false && "$exit_code" == 0 ]]; then
  echo "$stage task succeeded"
  exit 0
fi
echo "$stage task failed: exit code $exit_code ($stopped_reason)"
exit 1
