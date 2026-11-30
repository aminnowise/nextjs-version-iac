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

      extra_port_mappings {
        container_port = 80
        host_port      = var.host_http_port
        listen_address = "127.0.0.1"
      }

      extra_port_mappings {
        container_port = 443
        host_port      = var.host_https_port
        listen_address = "127.0.0.1"
      }
    }
  }
}

provider "helm" {
  kubernetes = {
    host                   = kind_cluster.this.endpoint
    client_certificate     = kind_cluster.this.client_certificate
    client_key             = kind_cluster.this.client_key
    cluster_ca_certificate = kind_cluster.this.cluster_ca_certificate
  }
}

# The password is generated once and lives only in the local state.
resource "random_password" "bootstrap" {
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

  depends_on = [kind_cluster.this]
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

  depends_on = [kind_cluster.this]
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
    hostname          = var.hostname
    replicas          = 1
    bootstrapPassword = random_password.bootstrap.result
  })]

  depends_on = [helm_release.traefik, helm_release.cert_manager]
}
