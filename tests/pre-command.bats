#!/usr/bin/env bats

setup() {
  load "${BATS_PLUGIN_PATH}/load.bash"
  export TMPDIR="$BATS_TEST_TMPDIR"
  export BUILDKITE_JOB_ID="0190f2a4-7f6e-4c1b-9d3e-123456789abc"
  export BUILDKITE_PLUGIN_KIND_KUBECTL=false
  name="bk-0190f2a4-7f6e-4c1b-9d3e-12345"
  # What the stubbed download writes: a kind that says how it was called.
  fake="$BATS_TEST_TMPDIR/fake-kind"
  printf '#!/bin/sh\necho "kind $*"\n' >"$fake"
}

teardown() {
  unstub uname || true
  unstub curl || true
  unstub sha256sum || true
}

linux_arm64() {
  stub uname "-s : echo Linux" "-m : echo aarch64"
}

@test "creates a cluster named after the job with the default kind" {
  linux_arm64
  stub curl "-fsSL -o * https://github.com/kubernetes-sigs/kind/releases/download/v0.33.0/kind-linux-arm64 : cp $fake \$3"
  stub sha256sum "* : echo 20022bee6cfcd5086cb7234d218e3454e6090022f2a8f55d1fa7fcf42c3867a2  \$1"

  run "$PWD/hooks/pre-command"

  assert_success
  assert_output --partial "kind v0.33.0"
  assert_output --partial "kind create cluster --name $name --wait 180s --quiet"
  assert_output --partial "Ready in"
}

@test "passes the node image, configuration and wait it is given" {
  export BUILDKITE_PLUGIN_KIND_NODE_IMAGE="kindest/node:v1.36.4@sha256:0123"
  export BUILDKITE_PLUGIN_KIND_CONFIG="kind/cluster.yaml"
  export BUILDKITE_PLUGIN_KIND_WAIT="300s"
  linux_arm64
  stub curl "-fsSL -o * * : cp $fake \$3"
  stub sha256sum "* : echo 20022bee6cfcd5086cb7234d218e3454e6090022f2a8f55d1fa7fcf42c3867a2  \$1"

  run "$PWD/hooks/pre-command"

  assert_success
  assert_output --partial "kind create cluster --name $name --wait 300s --quiet --image kindest/node:v1.36.4@sha256:0123 --config kind/cluster.yaml"
}

@test "refuses a version without its checksum" {
  export BUILDKITE_PLUGIN_KIND_VERSION="v0.34.0"
  linux_arm64

  run "$PWD/hooks/pre-command"

  assert_failure
  assert_output --partial "version needs sha256"
}

@test "refuses a kind whose checksum does not match" {
  linux_arm64
  stub curl "-fsSL -o * * : cp $fake \$3"
  stub sha256sum "* : echo 0000000000000000000000000000000000000000000000000000000000000000  \$1"

  run "$PWD/hooks/pre-command"

  assert_failure
  assert_output --partial "not 20022bee"
}

@test "downloads the version it is given, checked against its checksum" {
  export BUILDKITE_PLUGIN_KIND_VERSION="v0.34.0"
  export BUILDKITE_PLUGIN_KIND_SHA256="1111111111111111111111111111111111111111111111111111111111111111"
  linux_arm64
  stub curl "-fsSL -o * https://github.com/kubernetes-sigs/kind/releases/download/v0.34.0/kind-linux-arm64 : cp $fake \$3"
  stub sha256sum "* : echo 1111111111111111111111111111111111111111111111111111111111111111  \$1"

  run "$PWD/hooks/pre-command"

  assert_success
  assert_output --partial "kind v0.34.0"
}
