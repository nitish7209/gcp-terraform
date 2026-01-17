project_id             = "terraform-test-483707"
region                 = "us-central1"
credentials_file       = "./terraform-sa-key.json"
vpc_name               = "gke-vpc"
subnet_name            = "gke-subnet"
cluster_name           = "terraform-gke-test"
vpc_cidr               = "10.0.0.0/16"
subnet_cidr            = "10.0.0.0/20"
internal_firewall_name = "test-firewall"
router_name            = "gke-router"
nat_name               = "gke-nat"
node_pool_name         = "gke-node-pool"
node_pool_min_count    = 1
node_pool_max_count    = 2


