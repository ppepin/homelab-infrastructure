include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "../../../modules/networking"
}

inputs = {
  name       = "homelab-dev-vpc"
  cidr_block = "10.42.0.0/16"
}
