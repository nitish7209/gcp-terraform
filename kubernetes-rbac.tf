# Grant the necessary IAM permissions to the service account
resource "google_project_iam_member" "kubernetes_admin" {
  project = var.project_id
  role    = "roles/container.admin"
  member  = "serviceAccount:terraform-sa@${var.project_id}.iam.gserviceaccount.com"

  depends_on = [
    google_project_service.cloudresourcemanager
  ]
}

# Add Kubernetes manifests to create the necessary RBAC roles
resource "kubernetes_cluster_role_binding_v1" "gke_admin" {
  metadata {
    name = "terraform-gke-admin"
  }

  role_ref {
    api_group = "rbac.authorization.k8s.io"
    kind      = "ClusterRole"
    name      = "cluster-admin"
  }

  subject {
    kind      = "ServiceAccount"
    name      = "terraform-sa"
    namespace = "kube-system"
  }

  depends_on = [
    google_container_cluster.gke_cluster,
    google_project_iam_member.kubernetes_admin
  ]
}