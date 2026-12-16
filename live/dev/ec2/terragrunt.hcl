include "root" {
  expose = true
  path   = find_in_parent_folders("root.hcl")
}

terraform {
  source = "../../../modules/compute"
}

dependency "vpc" {
  config_path = "../vpc"
}

inputs = {
  vpc_id        = dependency.vpc.outputs.vpc_id
  subnet_id     = dependency.vpc.outputs.public_subnet_id
  ami_id        = include.root.locals.settings.ami_id
  instance_type = "t4g.nano"
}
