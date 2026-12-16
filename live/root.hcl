locals {
  settings = jsondecode(file("${get_repo_root()}/homelab.local.json"))
}

inputs = {
  account_id = local.settings.account_id
}

remote_state {
  backend = "s3"

  config = {
    bucket       = local.settings.state_bucket
    key          = "${path_relative_to_include()}/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}
