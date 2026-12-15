include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "../../../modules/ansible-access"
}

dependency "ec2" {
  config_path = "../ec2"
}

inputs = {
  ec2_role_name = dependency.ec2.outputs.iam_role_name
}
