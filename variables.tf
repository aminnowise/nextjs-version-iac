variable "cluster_name" {
  description = "Name of the kind cluster."
  type        = string
  default     = "dev-cluster"
}

variable "node_image" {
  description = "kind node image, pinned by tag and digest."
  type        = string
  default     = "kindest/node:v1.35.8@sha256:07b2536e30b803ed61d1677a79df6115f798ce64c80f9e22f6ed45afd09323c0"
}

variable "namespace" {
  description = "Namespace the release is installed into."
  type        = string
  default     = "dev"
}

variable "release_name" {
  description = "Helm release name."
  type        = string
  default     = "nextjs-version"
}

variable "chart_name" {
  description = "Chart name in the Helm repository."
  type        = string
  default     = "nextjs-version"
}

variable "chart_version" {
  description = "Exact chart version to install."
  type        = string
  default     = "0.0.1"
}

variable "chart_repository" {
  description = "Helm repository URL. Use http://localhost:8879 with make chart-repo for an unpublished chart."
  type        = string
  default     = "https://aminnowise.github.io/nextjs-version-chart"
}

variable "image_repository" {
  description = "Image repository used by the chart."
  type        = string
  default     = "nextjs-version-app"
}

variable "image_tag" {
  description = "Image tag used by the chart."
  type        = string
  default     = "0.1.0"
}

variable "host_port" {
  description = "Host port mapped to the service NodePort."
  type        = number
  default     = 8080
}

variable "node_port" {
  description = "Service NodePort. Must be in the 30000-32767 range."
  type        = number
  default     = 30080
}

variable "enable_metrics_server" {
  description = "Install metrics-server so kubectl top and cluster UIs can show CPU and memory."
  type        = bool
  default     = true
}

variable "metrics_server_version" {
  description = "metrics-server chart version."
  type        = string
  default     = "3.14.0"
}
