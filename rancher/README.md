# rancher

Terraform stack that runs the community edition of Rancher on its own local kind cluster, next to the `dev-cluster` used by the version service.

## What it does

- creates the kind cluster `rancher-cluster` (same pinned node image as `dev-cluster`) with host port 8081 mapped to node port 80 and host port 8443 mapped to node port 443, both on 127.0.0.1;
- installs Traefik 43.0.0 as the default ingress class, listening on the node ports 80 and 443;
- installs cert-manager v1.21.3 with its CRDs;
- installs Rancher 2.16.0 with one replica and the hostname `rancher.localhost`, using Rancher's own self-signed certificate;
- generates a 24-character admin password with the `random` provider and keeps it only in the local state;
- writes the cluster kubeconfig to `rancher/rancher-cluster-config`, which is ignored by git.

## Architecture

| Resource | Purpose |
|----------|---------|
| `kind_cluster.this` | cluster and host port mappings |
| `helm_release.traefik` | ingress controller on node ports 80 and 443 |
| `helm_release.cert_manager` | certificate manager required by the Rancher chart |
| `helm_release.rancher` | Rancher server |
| `random_password.bootstrap` | initial admin password |

| Variable | Default |
|----------|---------|
| `cluster_name` | `rancher-cluster` |
| `hostname` | `rancher.localhost` |
| `rancher_version` | `2.16.0` |
| `cert_manager_version` | `v1.21.3` |
| `traefik_version` | `43.0.0` |
| `host_http_port`, `host_https_port` | `8081`, `8443` |

## Prerequisites

- Docker with a running daemon, Terraform 1.9 or later, kubectl;
- host ports 8081 and 8443 free;
- about 3.3 GiB of free memory for the node, measured with `docker stats` after install;
- internet access to the Rancher, Jetstack and Traefik chart repositories.

## Running it

1. Create the stack.

```bash
cd rancher
terraform init
terraform apply
```

- takes about 5 minutes the first time;
- the apply ends with the URL `https://rancher.localhost:8443`.

2. Read the admin password.

```bash
terraform output -raw bootstrap_password
```

- the user name is `admin`;
- Rancher asks you to set a new password at the first login.

3. Open `https://rancher.localhost:8443` and accept the self-signed certificate warning.

4. Inspect the cluster with kubectl.

```bash
KUBECONFIG=$PWD/rancher-cluster-config kubectl get pods -A
```

- Rancher keeps installing its system charts for a few minutes after the apply; `helm-operation` pods in `cattle-system` are expected during that time.

## Rollback

```bash
terraform destroy
```

- removes the cluster and the generated password from the state;
- the `dev-cluster` stack in the parent folder is not affected.

## Limitations

- host port 80 is not used, so the URL carries the port 8443; Rancher builds some links from the hostname alone, and pages that depend on those links can fail;
- the certificate is self-signed;
- the generated password is stored in the local state file, which is not committed;
- Rancher is not connected to `dev-cluster`; registering it needs a hostname that the `dev-cluster` pods can resolve, which `rancher.localhost` is not.
