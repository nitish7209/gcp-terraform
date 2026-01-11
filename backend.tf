terraform {
  backend "gcs" {
    bucket = "terraform-state-bucket-test01"
    prefix = "terraform/aks-state"
  }
}