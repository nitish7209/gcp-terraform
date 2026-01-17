variable "project_id" {
  description = "GCP project ID"
  type        = string
}

variable "region" {
  description = "GCP region"
  type        = string
  default     = "us-central1"
}

variable "credentials_file" {
  description = "Service account key file"
  type        = string
}

variable "vpc_name" {
  description = "VPC name"
  type        = string
}

variable "subnet_name" {
  description = "Subnet name"
  type        = string
}

variable "cluster_name" {
  description = "GKE cluster name"
  type        = string
}

variable "vpc_cidr" {
  description = "VPC CIDR range"
  type        = string
}

variable "subnet_cidr" {
  description = "Subnet CIDR range"
  type        = string
}

variable "internal_firewall_name" {
  description = "Internal firewall name"
  type        = string
}

variable "router_name" {
  description = "Router name"
  type        = string
}

variable "nat_name" {
  description = "NAT name"
  type        = string
}

variable "node_pool_name" {
  description = "Node pool name"
  type        = string
}

variable "node_pool_min_count" {
  description = "Node pool min count"
  type        = number
}

variable "node_pool_max_count" {
  description = "Node pool max count"
  type        = number
}

