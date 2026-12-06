#!/bin/bash
# The hooks against a real kind cluster, as the agent runs them: pre-command
# in the command's shell, so what it exports reaches the command, then the
# command, then pre-exit, which has to leave nothing behind. Needs Docker.
set -euo pipefail
cd "$(dirname "$0")/.."
export BUILDKITE_JOB_ID=${BUILDKITE_JOB_ID:-e2e-$$}

# shellcheck source=hooks/pre-command
. hooks/pre-command

echo "--- the command"
kubectl get nodes
kubectl version
[ "$KUBECONFIG" != "$HOME/.kube/config" ]

echo "--- pre-exit"
hooks/pre-exit
if docker inspect "$KIND_NODE" >/dev/null 2>&1; then
  echo "pre-exit left $KIND_NODE running" >&2
  exit 1
fi
echo "deleted"
