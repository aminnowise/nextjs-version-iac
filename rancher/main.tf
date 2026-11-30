# No host port mappings: the host and the dev-cluster nodes reach this node directly on the kind Docker network.
resource "kind_cluster" "this" {
  name            = var.cluster_name
  node_image      = var.node_image
  wait_for_ready  = true
  kubeconfig_path = "${path.module}/${var.cluster_name}-config"

  kind_config {
    kind        = "Cluster"
    api_version = "kind.x-k8s.io/v1alpha4"

    node {
      role = "control-plane"
    }
  }
}

data "external" "node" {
  program    = ["${path.module}/scripts/node-ip.sh", "${var.cluster_name}-control-plane"]
  depends_on = [kind_cluster.this]
}

locals {
  # sslip.io resolves rancher.<ip>.sslip.io to <ip>, so one name works from the host and from other clusters.
  hostname = "rancher.${data.external.node.result.ip}.sslip.io"
  api_url  = "https://${local.hostname}"
}

provider "helm" {
  kubernetes = {
    host                   = kind_cluster.this.endpoint
    client_certificate     = kind_cluster.this.client_certificate
    client_key             = kind_cluster.this.client_key
    cluster_ca_certificate = kind_cluster.this.cluster_ca_certificate
  }
}

resource "random_password" "bootstrap" {
  length  = 24
  special = false
}

resource "random_password" "admin" {
  length  = 24
  special = false
}

# Traefik is the default ingress class and listens on the node's ports 80 and 443.
resource "helm_release" "traefik" {
  name             = "traefik"
  namespace        = "traefik"
  create_namespace = true
  repository       = "https://traefik.github.io/charts"
  chart            = "traefik"
  version          = var.traefik_version
  wait             = true
  timeout          = 300

  values = [yamlencode({
    ports = {
      web       = { hostPort = 80 }
      websecure = { hostPort = 443 }
    }
    service = { spec = { type = "ClusterIP" } }
  })]
}

resource "helm_release" "cert_manager" {
  name             = "cert-manager"
  namespace        = "cert-manager"
  create_namespace = true
  repository       = "https://charts.jetstack.io"
  chart            = "cert-manager"
  version          = var.cert_manager_version
  wait             = true
  timeout          = 300

  values = [yamlencode({
    crds = { enabled = true }
  })]
}

resource "helm_release" "rancher" {
  name             = "rancher"
  namespace        = "cattle-system"
  create_namespace = true
  repository       = "https://releases.rancher.com/server-charts/latest"
  chart            = "rancher"
  version          = var.rancher_version
  wait             = true
  timeout          = 900

  values = [yamlencode({
    hostname          = local.hostname
    replicas          = 1
    bootstrapPassword = random_password.bootstrap.result
  })]

  depends_on = [helm_release.traefik, helm_release.cert_manager]
}

resource "terraform_data" "wait_webhook" {
  triggers_replace = [helm_release.rancher.id, kind_cluster.this.id]

  provisioner "local-exec" {
    command = "${path.module}/scripts/wait-webhook.sh"

    environment = {
      KUBECONFIG_PATH = abspath(kind_cluster.this.kubeconfig_path)
    }
  }
}

# Rancher signs its own certificate, so the provider skips verification. The agent pins the CA by checksum instead.
provider "rancher2" {
  alias     = "bootstrap"
  api_url   = local.api_url
  insecure  = true
  bootstrap = true
  timeout   = "600s"
}

resource "rancher2_bootstrap" "admin" {
  provider         = rancher2.bootstrap
  initial_password = random_password.bootstrap.result
  password         = random_password.admin.result
  token_ttl        = 0

  depends_on = [terraform_data.wait_webhook]
}

provider "rancher2" {
  api_url   = local.api_url
  token_key = rancher2_bootstrap.admin.token
  insecure  = true
  timeout   = "600s"
}

# Destroyed after rancher2_cluster.dev, so Rancher can still reach the agent while it removes the cluster.
resource "terraform_data" "dev_agent_cleanup" {
  count = var.register_dev_cluster ? 1 : 0

  input = {
    kubeconfig = abspath(var.dev_kubeconfig_path)
  }

  provisioner "local-exec" {
    when       = destroy
    on_failure = continue
    command    = "kubectl --kubeconfig \"$KUBECONFIG_PATH\" delete namespace cattle-system cattle-fleet-system cattle-impersonation-system --ignore-not-found --wait=false"

    environment = {
      KUBECONFIG_PATH = self.input.kubeconfig
    }
  }
}

resource "rancher2_cluster" "dev" {
  count       = var.register_dev_cluster ? 1 : 0
  name        = var.dev_cluster_name
  description = "Local kind cluster that runs the version service"

  depends_on = [terraform_data.dev_agent_cleanup]
}

resource "terraform_data" "dev_agent" {
  count = var.register_dev_cluster ? 1 : 0

  input = {
    kubeconfig = abspath(var.dev_kubeconfig_path)
    cluster_id = rancher2_cluster.dev[0].id
  }

  provisioner "local-exec" {
    command = "${path.module}/scripts/install-agent.sh"

    environment = {
      RANCHER_URL     = local.api_url
      RANCHER_TOKEN   = rancher2_bootstrap.admin.token
      CLUSTER_ID      = self.input.cluster_id
      KUBECONFIG_PATH = self.input.kubeconfig
    }
  }
}
