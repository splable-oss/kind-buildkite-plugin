#!/bin/bash
# Shared by the hooks: where this job's kind and cluster live.

# The kind release a step gets when it names none, and its SHA-256 for each
# platform kind publishes. Raising it is a release of this plugin.
# shellcheck disable=SC2034 # read by the hooks that source this
KIND_DEFAULT_VERSION="v0.33.0"

kind_default_sha256() {
  case "$1" in
    linux-amd64) echo "aee6151561422756b764a4ae28e7f44cda5af5a9eead3cc9985112b1de8d8e0d" ;;
    linux-arm64) echo "20022bee6cfcd5086cb7234d218e3454e6090022f2a8f55d1fa7fcf42c3867a2" ;;
    darwin-amd64) echo "5a99f26f57246dc9319dd294803313197a0f34d33c525b3ea8b655db5916ece0" ;;
    darwin-arm64) echo "0c8c7dbe5e23594a198b786c4bc13dacc101fa6196b0cb0b23a1ca44e61f4b4f" ;;
    *) return 1 ;;
  esac
}

kind_platform() {
  local os arch
  os=$(uname -s | tr '[:upper:]' '[:lower:]')
  arch=$(uname -m)
  case "$arch" in
    x86_64 | amd64) arch=amd64 ;;
    aarch64 | arm64) arch=arm64 ;;
  esac
  echo "$os-$arch"
}

# The cluster is named after the job, so two agents sharing a machine never
# share a cluster. kind allows at most 32 characters, and a job ID is a UUID.
kind_cluster_name() {
  local id=${BUILDKITE_JOB_ID:-local}
  echo "bk-${id:0:29}"
}

# Where this job's kind binary, credentials and anything else it writes go,
# outside the checkout and removed by pre-exit.
kind_dir() {
  echo "${TMPDIR:-/tmp}/kind-buildkite-plugin/$(kind_cluster_name)"
}

sha256_of() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | cut -d' ' -f1
  else
    shasum -a 256 "$1" | cut -d' ' -f1
  fi
}
