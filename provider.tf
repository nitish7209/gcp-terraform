terraform {
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "7.15.0"
    }

    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "3.0.1"
    }

    helm = {
      source  = "hashicorp/helm"
      version = "3.1.1"
    }

  }
}

// GCP Provider
provider "google" {
  project     = var.project_id
  region      = var.region
  # credentials = var.credentials_file
}
// Google Client Config
data "google_client_config" "default" {}

// Kubernetes Provider
provider "kubernetes" {
  host                   = "https://${google_container_cluster.gke_cluster.endpoint}"
  token                  = data.google_client_config.default.access_token
  cluster_ca_certificate = base64decode(
    google_container_cluster.gke_cluster.master_auth[0].cluster_ca_certificate
  )
} 

// Helm Provider
provider "helm" {
  kubernetes = {
    host                   = "https://${google_container_cluster.gke_cluster.endpoint}"
    token                  = data.google_client_config.default.access_token
    cluster_ca_certificate = base64decode(
      google_container_cluster.gke_cluster.master_auth[0].cluster_ca_certificate
    )
  }
}
