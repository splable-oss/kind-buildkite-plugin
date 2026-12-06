# kind Buildkite plugin

Gives a step its own [kind](https://kind.sigs.k8s.io/) cluster - Kubernetes
running in Docker on the agent - and deletes it however the step ends.

Before the step's command runs, the plugin downloads kind, checks its SHA-256,
and creates a cluster named after the job, so two agents sharing a machine
never share a cluster. The command finds:

| Variable            | What it is                                                                           |
| ------------------- | ------------------------------------------------------------------------------------ |
| `KUBECONFIG`        | The cluster's credentials, in a directory of the job's own - never `~/.kube/config` |
| `PATH`              | With `kind` on it, and `kubectl` at the cluster's own version if none was there     |
| `KIND_CLUSTER_NAME` | The cluster's name                                                                   |
| `KIND_NODE`         | The control plane's container, for `docker exec` and `kind load docker-image`        |

The cluster is deleted in the `pre-exit` hook, which runs after a failure, a
cancel or a timeout - unlike a trap in the command, which may not.

## Example

```yaml
steps:
  - label: ":kubernetes: manifests apply"
    command: kubectl apply --server-side -R -f manifests/
    plugins:
      - splable-oss/kind#v1.0.0: ~
```

A Kubernetes version other than the kind release's default, and a cluster
configuration of your own:

```yaml
steps:
  - label: ":kubernetes: manifests apply to 1.36"
    command: kubectl apply --server-side -R -f manifests/
    plugins:
      - splable-oss/kind#v1.0.0:
          node-image: kindest/node:v1.36.4@sha256:099e049362a1526b2db71494e1947aae99bd16290d7c895f2b7ea312e3cbfaed
          config: kind/cluster.yaml
```

## Options

| Option       | Default                    | What it does                                                                                                     |
| ------------ | -------------------------- | ---------------------------------------------------------------------------------------------------------------- |
| `version`    | this release's, `v0.33.0`  | The kind release to run. Needs `sha256`.                                                                         |
| `sha256`     | -                          | The SHA-256 of that kind binary for the agent's platform, from the release's `.sha256sum` files.                 |
| `node-image` | the kind release's default | The node image to start, by digest, for another Kubernetes version. Each kind release lists the images it built. |
| `config`     | -                          | A [kind configuration](https://kind.sigs.k8s.io/docs/user/configuration/) file, relative to the checkout.        |
| `wait`       | `180s`                     | How long to wait for the control plane to be Ready.                                                              |
| `kubectl`    | `true`                     | Download `kubectl` at the cluster's version, checked against its published SHA-256, when none is on `PATH`.      |

## Requirements

- Docker on the agent, able to run privileged containers - kind's nodes are.
  A step whose command runs inside another container (the docker plugin) does
  not see the cluster's port; run the command on the agent.
- `curl`, and `sha256sum` or `shasum`.
- Linux or macOS, amd64 or arm64.

## Developing

```sh
docker run --rm -v "$PWD:/plugin:ro" buildkite/plugin-tester:v5.0.0
docker run --rm -v "$PWD:/plugin:ro" buildkite/plugin-linter:v3.2.0 --id splable-oss/kind
docker run --rm -v "$PWD:/mnt:ro" koalaman/shellcheck:stable -x hooks/pre-command hooks/pre-exit lib/kind.bash tests/e2e.sh
tests/e2e.sh   # against a real cluster; needs Docker
```

Pull requests are squashed, and the title becomes the commit, so it follows
[Conventional Commits](https://www.conventionalcommits.org/): `feat:`, `fix:`,
`docs:` and so on. A release is a `vX.Y.Z` tag on `main`.

## Licence

MIT - see [LICENSE](LICENSE).
