# Homelab dev

Terragrunt runs OpenTofu in us-east-1 in dependency order from VPC to EC2 to Ansible access. The existing S3 backend stores separate state for each unit. Update the ARM64 AMI deliberately in live/dev/ec2/terragrunt.hcl. Review instance replacement and back up local data before applying an image change.

## Review infrastructure

Run from the repository root with AWS CLI, Terragrunt and OpenTofu installed.

```sh
aws sso login --profile homelab-dev
(cd live/dev && AWS_PROFILE=homelab-dev TG_TF_PATH=tofu terragrunt run --all -- plan)
```

## Verify the host

Install the AWS Session Manager plugin and configure the homelab-dev profile. For a fresh checkout, create the local environment with Python 3.13.

```sh
cd ansible
python3.13 -m venv .venv
.venv/bin/python -m pip install ansible==15.0.0 boto3==1.44.15
./run ansible-inventory --graph
./run ansible-playbook playbooks/hello.yml playbooks/verify-docker.yml
```

Confirm that the homelab group contains the expected running instance. Inventory selects by tags and connects by instance ID over SSM. On macOS the launcher sets no_proxy and OS_ACTIVITY_MODE for its process tree to avoid crashes during proxy discovery and system logging. Configure explicit proxy variables if needed. It leaves shell settings unchanged.

To install, enable and start Docker, run `./run ansible-playbook playbooks/docker.yml` from the ansible directory.
