# Enable the Cloud Resource Manager API
resource "google_project_service" "cloudresourcemanager" {
  project = var.project_id
  service = "cloudresourcemanager.googleapis.com"

  disable_on_destroy = false # Keep the API enabled even after destroying the resources
}

# https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_network

# Create VPC
resource "google_compute_network" "vpc_network" {
  project                 = var.project_id
  name                    = var.vpc_name
  auto_create_subnetworks = false
}

# Create Subnet
resource "google_compute_subnetwork" "gke_subnet" {
  name          = var.subnet_name
  region        = var.region
  network       = google_compute_network.vpc_network.id
  ip_cidr_range = var.subnet_cidr

  secondary_ip_range {
    range_name    = "pods"
    ip_cidr_range = "10.1.0.0/16"
  }

  secondary_ip_range {
    range_name    = "services"
    ip_cidr_range = "10.2.0.0/20"
  }

  # Prevent modifications to secondary ranges once created
  lifecycle {
    ignore_changes = [
      secondary_ip_range,
    ]
  }
}

# Create firewall
resource "google_compute_firewall" "internal_firewall" {
  name    = var.internal_firewall_name
  network = google_compute_network.vpc_network.id

  allow {
    protocol = "all"
  }

  source_ranges = ["10.0.0.0/8"]
}

# Fairewall for SSH / ICMP/ RDP
resource "google_compute_firewall" "ssh-icmp-rdp-firewall" {
  name    = "ssh-icmp-rdp-firewall"
  network = google_compute_network.vpc_network.id

  allow {
    protocol = "icmp"
  }

  allow {
    protocol = "tcp"
    ports    = ["22", "3389", "1000-2000"]
  }

  source_ranges = ["10.0.0.0/8"]
}


# firewall for HTTP/HTTPS
resource "google_compute_firewall" "http-https-firewall" {
  name    = "http-https-firewall"
  network = google_compute_network.vpc_network.id

  allow {
    protocol = "tcp"
    ports    = ["80", "443", "10250-15500"]
  }

  source_ranges = ["10.0.0.0/8"]
}

# Firewall rule for NodePort nginx access
resource "google_compute_firewall" "allow-nodeport-nginx" {
  name        = "allow-nodeport-nginx"
  network     = google_compute_network.vpc_network.id
  description = "Allow NodePort access for nginx test"

  allow {
    protocol = "tcp"
    ports    = ["32118"]
  }

  source_ranges = ["0.0.0.0/0"]
}

# Router
resource "google_compute_router" "router" {
  name    = var.router_name
  network = google_compute_network.vpc_network.id
  region  = var.region
}

# NAT
resource "google_compute_router_nat" "nat" {
  name   = var.nat_name
  router = google_compute_router.router.name
  region = google_compute_router.router.region

  nat_ip_allocate_option             = "AUTO_ONLY"
  source_subnetwork_ip_ranges_to_nat = "ALL_SUBNETWORKS_ALL_IP_RANGES"

  log_config {
    enable = true
    filter = "ERRORS_ONLY"
  }

}

# Create GKE cluster
resource "google_container_cluster" "gke_cluster" {
  project = var.project_id
  name    = var.cluster_name
  # Use a specific zone instead of region to reduce resource requirements
  location = "${var.region}-a"

  network    = google_compute_network.vpc_network.id
  subnetwork = google_compute_subnetwork.gke_subnet.id

  deletion_protection      = false
  remove_default_node_pool = true
  initial_node_count       = 1

  ip_allocation_policy {
    cluster_secondary_range_name  = "pods"
    services_secondary_range_name = "services"
  }

  # Reduce resource usage
  default_max_pods_per_node = 32

  # Use standard storage class
  addons_config {
    gce_persistent_disk_csi_driver_config {
      enabled = true
    }
  }

  # Disable cluster autoscaling
  cluster_autoscaling {
    enabled = false
  }

  # Explicitly set disk type for system disk
  node_config {
    disk_type = "pd-standard"
  }
}

// Node pool
resource "google_container_node_pool" "gke_node_pool" {
  name     = var.node_pool_name
  project  = google_container_cluster.gke_cluster.project
  cluster  = google_container_cluster.gke_cluster.name
  location = google_container_cluster.gke_cluster.location
  version  = google_container_cluster.gke_cluster.min_master_version
  # Remove node_locations since we're using a zonal cluster

  # Minimal node count
  node_count = 1

  node_config {
    image_type   = "COS_CONTAINERD"
    disk_size_gb = 20            # Increased from 10GB to 20GB to meet minimum image size requirements
    disk_type    = "pd-standard" # Explicitly use standard persistent disks
    machine_type = "e2-small"    # Use smaller machine type to reduce resource usage

    # Minimal OAuth scopes
    oauth_scopes = [
      "https://www.googleapis.com/auth/logging.write",
      "https://www.googleapis.com/auth/monitoring",
      "https://www.googleapis.com/auth/devstorage.read_only"
    ]
  }

  # Disable autoscaling to reduce resource requirements
  # autoscaling {
  #   min_node_count = 1
  #   max_node_count = 2
  # }

  management {
    auto_upgrade = true
    auto_repair  = true
  }

}


// Argo CD
resource "helm_release" "argocd" {
  name             = "argocd"
  repository       = "oci://ghcr.io/argoproj/argo-helm"
  chart            = "argo-cd"
  namespace        = "argocd"
  create_namespace = true
  version          = "9.0.3"

  values = [
    <<-EOT
    global:
      securityContext:
        runAsNonRoot: true
    server:
      serviceAccount:
        create: true
        annotations:
          iam.gke.io/gcp-service-account: terraform-sa@${var.project_id}.iam.gserviceaccount.com
    EOT
  ]

  depends_on = [
    google_container_node_pool.gke_node_pool,
    kubernetes_cluster_role_binding_v1.gke_admin
  ]
}




