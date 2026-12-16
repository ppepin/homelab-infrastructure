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

## Deploy and verify Nginx

From `ansible/`, select the instance ID shown by `./run ansible-inventory --graph`.

```sh
./run ansible-playbook --limit "$INSTANCE_ID" playbooks/nginx.yml
./verify-tunnel "$INSTANCE_ID"
./run ansible-playbook --limit "$INSTANCE_ID" playbooks/nginx.yml
```

Set `INSTANCE_ID` before running these commands. The second deployment should report `changed=0`. The tunnel check temporarily forwards local port 18080 to the instance's loopback port 8080 and checks the welcome page. No inbound security group rule is required. The container uses a 64 MiB memory limit, bounded logs and the unless-stopped restart policy.

The Docker role checks RPMs first. If packages are missing, the temporary_swap role uses 1 GiB of free space on the encrypted root disk for DNF and cleans up in an Ansible always block. It leaves zram and fstab alone. If connectivity is lost mid-install, inspect `swapon --show` and `/var/tmp/homelab-swap.*` before retrying. Deactivate any leftover installation swap before deleting its file.
