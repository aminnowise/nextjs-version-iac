terraform {
  required_version = ">= 1.9.0"

  required_providers {
    kind = {
      source  = "tehcyx/kind"
      version = "0.13.0"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "3.3.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "3.9.1"
    }
    external = {
      source  = "hashicorp/external"
      version = "2.4.2"
    }
    rancher2 = {
      source  = "rancher/rancher2"
      version = "15.3.0"
    }
  }
}
