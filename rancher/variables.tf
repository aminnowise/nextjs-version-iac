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

variable "hostname" {
  description = "Hostname Rancher answers on. *.localhost resolves to the loopback address."
  type        = string
  default     = "rancher.localhost"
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

variable "host_http_port" {
  description = "Host port mapped to the node HTTP port 80. 8081 avoids a web server already using 80."
  type        = number
  default     = 8081
}

variable "host_https_port" {
  description = "Host port mapped to the node HTTPS port 443."
  type        = number
  default     = 8443
}
