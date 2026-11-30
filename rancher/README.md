# rancher

Terraform stack that runs the community edition of Rancher on its own local kind cluster and registers `dev-cluster` in it.

## What it does

- creates the kind cluster `rancher-cluster` with the same pinned node image as `dev-cluster`, without host port mappings;
- names Rancher `rancher.<node-ip>.sslip.io`, where `<node-ip>` is the node address on the `kind` Docker network read after the cluster is created; sslip.io resolves that name to the address, so it works from the host and from `dev-cluster` pods on the standard port 443;
- installs Traefik 43.0.0 as the default ingress class on the node ports 80 and 443;
- installs cert-manager v1.21.3 with its CRDs;
- installs Rancher 2.16.0 with one replica and Rancher's own self-signed certificate;
- waits for `rancher-webhook`, which Rancher installs in the background, before calling the Rancher API;
- sets the admin password to a generated 24-character value with `rancher2_bootstrap`; the value stays in the local state;
- registers `dev-cluster` as an imported cluster and installs the Rancher agent into it through `kubectl apply`; the agent pins Rancher's CA by checksum;
- removes the agent namespaces from `dev-cluster` after the cluster is removed from Rancher on destroy;
- writes the kubeconfig of `rancher-cluster` to `rancher/rancher-cluster-config`, which git ignores.

## Architecture

| Resource | Purpose |
|----------|---------|
| `kind_cluster.this` | Rancher cluster |
| `data.external.node` | node IP for the hostname, through `scripts/node-ip.sh` |
| `helm_release.traefik`, `helm_release.cert_manager`, `helm_release.rancher` | ingress, certificates, Rancher |
| `terraform_data.wait_webhook` | waits for `rancher-webhook`, through `scripts/wait-webhook.sh` |
| `rancher2_bootstrap.admin` | admin password and API token |
| `rancher2_cluster.dev` | `dev-cluster` entry in Rancher |
| `terraform_data.dev_agent` | polls the registration token and installs the agent, through `scripts/install-agent.sh` |
| `terraform_data.dev_agent_cleanup` | deletes the agent namespaces on destroy |

| Variable | Default |
|----------|---------|
| `cluster_name` | `rancher-cluster` |
| `rancher_version`, `cert_manager_version`, `traefik_version` | `2.16.0`, `v1.21.3`, `43.0.0` |
| `register_dev_cluster` | `true` |
| `dev_cluster_name` | `dev-cluster` |
| `dev_kubeconfig_path` | `../dev-cluster-config` |

Providers: kind 0.13.0, helm 3.3.0, random 3.9.1, external 2.4.2, rancher2 15.3.0.

## Prerequisites

- the parent stack applied, so `dev-cluster` and `../dev-cluster-config` exist;
- Docker, Terraform 1.9 or later, kubectl, curl and Python 3;
- DNS that resolves `*.sslip.io` to private addresses; check with `getent hosts rancher.172.18.0.3.sslip.io`;
- about 3.3 GiB of free memory for the Rancher node, measured with `docker stats`;
- internet access to the Rancher, Jetstack and Traefik chart repositories.

## Running it

1. Create the stack.

```bash
cd rancher
make up
```

- the apply ends with `url = "https://rancher.<node-ip>.sslip.io"` and `dev_cluster_id`.

2. Read the admin password.

```bash
make password
```

- the user name is `admin`.

3. Open the URL from step 1 and accept the self-signed certificate warning.

- `dev-cluster` appears under Cluster Management as `Active` once the agent connects.

4. Inspect either cluster with kubectl.

```bash
KUBECONFIG=$PWD/rancher-cluster-config kubectl get pods -A
KUBECONFIG=../dev-cluster-config kubectl -n cattle-system get pods
```

## Rollback

```bash
make down
```

- removes `dev-cluster` from Rancher, deletes the agent namespaces in `dev-cluster` and deletes `rancher-cluster`;
- drops the Helm releases from the state instead of uninstalling them, because the Rancher chart's post-delete job fails on kind; a plain `terraform destroy` stops at that job;
- the version service in `dev-cluster` keeps running.

## Limitations

- the node IP can change when Docker restarts the containers; run `make up` again, which renames Rancher, but the registered agent then points to the old name until it is re-registered with `make down` and `make up`;
- the certificate is self-signed;
- the admin password and token are stored in the local state file, which is not committed;
- provider rancher2 15.3.0 is listed for an earlier Rancher minor version than 2.16; only the bootstrap and imported cluster resources are used.
