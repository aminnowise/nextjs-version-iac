variable "cluster_name" {
  description = "Name of the kind cluster that runs Rancher."
  type        = string
  default     = "rancher-cluster"
}

variable "node_image" {
  description = "kind node image, pinned by tag and digest."
  type        = string
  default     = "kindest/node:v1.35.8@sha256:07b2536e30b803ed61d1677a79df6115f798ce64c80f9e22f6ed45afd09323c0"
}

variable "rancher_version" {
  description = "Rancher chart version."
  type        = string
  default     = "2.16.0"
}

variable "cert_manager_version" {
  description = "cert-manager chart version."
  type        = string
  default     = "v1.21.3"
}

variable "traefik_version" {
  description = "Traefik chart version."
  type        = string
  default     = "43.0.0"
}

variable "register_dev_cluster" {
  description = "Register dev-cluster in Rancher and install the Rancher agent into it."
  type        = bool
  default     = true
}

variable "dev_cluster_name" {
  description = "Name dev-cluster gets in Rancher."
  type        = string
  default     = "dev-cluster"
}

variable "dev_kubeconfig_path" {
  description = "Kubeconfig of dev-cluster, written by the parent stack."
  type        = string
  default     = "../dev-cluster-config"
}
