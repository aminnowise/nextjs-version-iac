# nextjs-version-iac

Terraform project that creates a local kind cluster, the namespace `dev`, and installs chart nextjs-version 0.0.1 into it.

## What it does

- creates the kind cluster `dev-cluster` (node image `kindest/node` v1.35.8, pinned by digest) with host port 8080 mapped to node port 30080 on 127.0.0.1;
- loads the local image `nextjs-version-app:0.1.0` into the cluster node;
- creates the namespace `dev`;
- installs release `nextjs-version` from the Helm repository at `chart_repository`, pinned to chart version `0.0.1`, as a `NodePort` service on 30080;
- installs metrics-server (chart 3.14.0) into `kube-system` with `--kubelet-insecure-tls`, so `kubectl top` and cluster UIs show CPU and memory; set `enable_metrics_server=false` to skip it;
- waits for the releases to become ready before finishing;
- reports no changes on a second apply.

## Architecture

| Resource | Purpose |
|----------|---------|
| `kind_cluster.this` | cluster and port mapping |
| `terraform_data.load_image` | `kind load docker-image`, reruns when the cluster or image changes |
| `kubernetes_namespace_v1.this` | namespace `dev` |
| `helm_release.app` | the chart release |
| `helm_release.metrics_server` | metrics-server, created when `enable_metrics_server` is true |

Provider versions: kind 0.13.0, helm 3.3.0, kubernetes 3.6.0. State is local (`terraform.tfstate`) and not committed.

| Variable | Default |
|----------|---------|
| `cluster_name` | `dev-cluster` |
| `namespace` | `dev` |
| `release_name` | `nextjs-version` |
| `chart_name` | `nextjs-version` |
| `chart_version` | `0.0.1` |
| `chart_repository` | `https://aminnowise.github.io/nextjs-version-chart` |
| `image_repository`, `image_tag` | `nextjs-version-app`, `0.1.0` |
| `host_port`, `node_port` | `8080`, `30080` |
| `enable_metrics_server` | `true` |
| `metrics_server_version` | `3.14.0` |

## Prerequisites

- Docker with a running daemon;
- Terraform 1.9 or later (developed with 1.17.2), kind 0.33.0, Helm 4, kubectl, Python 3;
- host port 8080 and 8879 free;
- sibling checkouts of `nextjs-version-app` and `nextjs-version-chart` next to this directory, used by the helper scripts;
- no cluster context is needed beforehand; kind adds `kind-dev-cluster` to your kubeconfig.

## Running it

1. Build the application image.

```bash
make image
```

- produces the local image `nextjs-version-app:0.1.0`.

2. Optional: serve the chart as a local Helm repository, in a second terminal. Skip this to use the published repository.

```bash
make chart-repo
```

- packages `nextjs-version-0.0.1.tgz`, writes `index.yaml` and serves them on `http://localhost:8879`;
- then run `make up` with `-var chart_repository=http://localhost:8879`, for example `terraform apply -var chart_repository=http://localhost:8879`.

3. Deploy.

```bash
make up
```

- takes about 1 to 2 minutes when the node image is cached, longer on the first pull;
- ends with `release_status = "deployed"` and `chart_version = "0.0.1"`.

4. Check the result.

```bash
make test
kubectl --context kind-dev-cluster -n dev get pods
kubectl --context kind-dev-cluster top nodes
```

- expect `"chart":{"name":"nextjs-version","version":"0.0.1"}`;
- `top nodes` prints CPU and memory a minute or so after the first apply;
- the first request right after apply can fail with a reset connection for a few seconds; `make test` retries.

## Rollback

```bash
make down
```

- removes the release, the namespace and the cluster;
- stop the `make chart-repo` terminal with Ctrl+C.

## Related stack

- `rancher/` runs Rancher on a separate kind cluster with its own state and registers this cluster in it; see `rancher/README.md`;
- the registration adds the Rancher agent in the `cattle-system` namespace; the resources described above are not changed.

## Limitations

- a snap-packaged Docker cannot read `/tmp`, so the image load uses `.kind-tmp/` inside this directory as its temporary folder;
- the Helm repository at `chart_repository` must be reachable during `make up`;
- metrics-server skips kubelet certificate verification, which is acceptable only on a local kind cluster;
- the metrics-server chart is fetched from its own public Helm repository during `make up`;
- the cluster is single-node and local only.
