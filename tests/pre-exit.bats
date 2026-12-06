#!/usr/bin/env bats

setup() {
  load "${BATS_PLUGIN_PATH}/load.bash"
  export TMPDIR="$BATS_TEST_TMPDIR"
  export BUILDKITE_JOB_ID="0190f2a4-7f6e-4c1b-9d3e-123456789abc"
  name="bk-0190f2a4-7f6e-4c1b-9d3e-12345"
  dir="$TMPDIR/kind-buildkite-plugin/$name"
}

teardown() {
  unstub docker || true
}

@test "deletes the job's cluster with the kind pre-command downloaded" {
  mkdir -p "$dir/bin"
  printf '#!/bin/sh\necho "kind $*"\n' >"$dir/bin/kind"
  chmod +x "$dir/bin/kind"

  run "$PWD/hooks/pre-exit"

  assert_success
  assert_output --partial "kind delete cluster --name $name"
  [ ! -d "$dir" ]
}

@test "removes the cluster's containers when its kind is gone" {
  stub docker \
    "inspect $name-control-plane : true" \
    "ps -aq --filter label=io.x-k8s.kind.cluster=$name : echo abc123" \
    "rm -f abc123 : echo removed"

  run "$PWD/hooks/pre-exit"

  assert_success
  assert_output --partial "removed"
}

@test "does nothing when no cluster was made" {
  stub docker "inspect $name-control-plane : false"

  run "$PWD/hooks/pre-exit"

  assert_success
  refute_output --partial "delete"
}
