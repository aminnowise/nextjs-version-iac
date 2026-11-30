resource "kind_cluster" "this" {
  name           = var.cluster_name
  node_image     = var.node_image
  wait_for_ready = true

  kind_config {
    kind        = "Cluster"
    api_version = "kind.x-k8s.io/v1alpha4"

    node {
      role = "control-plane"

      extra_port_mappings {
        container_port = var.node_port
        host_port      = var.host_port
        listen_address = "127.0.0.1"
      }
    }
  }
}

provider "kubernetes" {
  host                   = kind_cluster.this.endpoint
  client_certificate     = kind_cluster.this.client_certificate
  client_key             = kind_cluster.this.client_key
  cluster_ca_certificate = kind_cluster.this.cluster_ca_certificate
}

provider "helm" {
  kubernetes = {
    host                   = kind_cluster.this.endpoint
    client_certificate     = kind_cluster.this.client_certificate
    client_key             = kind_cluster.this.client_key
    cluster_ca_certificate = kind_cluster.this.cluster_ca_certificate
  }
}

# The image is built locally, so it is copied into the cluster node instead of pulled.
# TMPDIR points inside the project because a snap-packaged Docker cannot read /tmp.
resource "terraform_data" "load_image" {
  triggers_replace = [kind_cluster.this.id, var.image_repository, var.image_tag]

  provisioner "local-exec" {
    command = "mkdir -p \"$TMPDIR\" && kind load docker-image ${var.image_repository}:${var.image_tag} --name ${var.cluster_name}"

    environment = {
      TMPDIR = abspath("${path.module}/.kind-tmp")
    }
  }
}

resource "kubernetes_namespace_v1" "this" {
  metadata {
    name = var.namespace
  }
}

resource "helm_release" "app" {
  name       = var.release_name
  namespace  = kubernetes_namespace_v1.this.metadata[0].name
  repository = var.chart_repository
  chart      = var.chart_name
  version    = var.chart_version

  wait    = true
  timeout = 300

  values = [yamlencode({
    image = {
      repository = var.image_repository
      tag        = var.image_tag
    }
    service = {
      type     = "NodePort"
      nodePort = var.node_port
    }
  })]

  depends_on = [terraform_data.load_image]
}

# kind kubelets serve a self-signed certificate, so metrics-server must skip its verification.
resource "helm_release" "metrics_server" {
  count = var.enable_metrics_server ? 1 : 0

  name       = "metrics-server"
  namespace  = "kube-system"
  repository = "https://kubernetes-sigs.github.io/metrics-server/"
  chart      = "metrics-server"
  version    = var.metrics_server_version

  wait    = true
  timeout = 300

  values = [yamlencode({
    args = ["--kubelet-insecure-tls"]
  })]

  depends_on = [kind_cluster.this]
}
