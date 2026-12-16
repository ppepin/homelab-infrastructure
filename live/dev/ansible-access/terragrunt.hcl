include "root" {
  expose = true
  path   = find_in_parent_folders("root.hcl")
}

terraform {
  source = "../../../modules/ansible-access"
}

dependency "ec2" {
  config_path = "../ec2"
}

inputs = {
  transfer_bucket = include.root.locals.settings.transfer_bucket
  ec2_role_name   = dependency.ec2.outputs.iam_role_name
}
