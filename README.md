# AWS homelab infrastructure

[![Homelab CI](https://github.com/ppepin/homelab-infrastructure/actions/workflows/ci.yml/badge.svg)](https://github.com/ppepin/homelab-infrastructure/actions/workflows/ci.yml)

This lab runs Nginx on one ARM64 EC2 instance. Terragrunt coordinates three OpenTofu units. Ansible discovers the running host by tag and manages Docker through AWS Systems Manager (SSM). The browser reaches Nginx over a temporary tunnel. The instance security group has no inbound rules.

```mermaid
flowchart LR
  Browser["localhost:18080"] --> Session["SSM port forwarding"]
  Ansible --> SSM["SSM and S3 file transfer"]
  Session --> Host["Amazon Linux 2023 · t4g.nano"]
  SSM --> Host
  Host --> Docker["127.0.0.1:8080"]
  Docker --> Nginx["Nginx Alpine :80"]
```

| Unit | What it manages |
| --- | --- |
| [vpc](live/dev/vpc) | VPC, public and private subnets in one availability zone, internet gateway and public route |
| [ec2](live/dev/ec2) | Public IPv4 for outbound access, HTTPS egress, SSM role, IMDSv2 and encrypted root disk |
| [ansible-access](live/dev/ansible-access) | Private encrypted S3 transfer bucket and scoped permissions on the instance role |

The lab uses `us-east-1`. EC2, storage, public IPv4 and data transfer can incur charges. The single host and its local Docker data are disposable. Review replacement plans before changing the AMI.

## Check a checkout without AWS access

Use OpenTofu 1.13.11, Terragrunt 1.2.4 and Python 3.13. Run from the repository root.

```sh
python3.13 -m venv ansible/.venv
ansible/.venv/bin/python -m pip install -r ansible/requirements.txt
./scripts/check
```

The checks download locked providers, disable the backend, validate each module, check formatting and parse the playbooks with a local inventory. GitHub Actions also lints the workflow on pull requests, pushes to main and manual dispatch. CI has read-only repository access and no AWS credentials. Live drift checks run separately.

## Configure a development account

1. Install AWS CLI v2 and the Session Manager plugin. Configure an SSO profile named `homelab-dev` with access to your lab account.
2. Copy [homelab.example.json](homelab.example.json) to `homelab.local.json` in the repository root. This file is ignored by Git. Keep credentials in your AWS profile.
3. Fill in the 12-digit account ID, an existing private versioned S3 state bucket in `us-east-1`, a distinct globally unique name for the Ansible transfer bucket, and an Amazon Linux 2023 ARM64 AMI ID for this region. The state bucket needs object and lockfile access. The Ansible unit creates the transfer bucket.
4. For an existing lab, use its original bucket names and pinned AMI. Changing the state location can make existing resources appear absent.

```sh
export AWS_PROFILE=homelab-dev TG_TF_PATH=tofu
aws sso login --profile "$AWS_PROFILE"
aws sts get-caller-identity
(cd live/dev && terragrunt run --all -- plan)
```

On a fresh account, downstream plans need outputs from deployed dependencies. In order, enter `live/dev/vpc`, `live/dev/ec2`, then `live/dev/ansible-access`. Run `terragrunt plan` and review before running `terragrunt apply` in each directory. State keys follow the unit paths under `dev/`.

## Deploy and test Nginx

Inspect the inventory and substitute the intended instance ID. The launcher uses the local virtual environment and scopes macOS proxy and logging workarounds to Ansible.

```sh
cd ansible
./run ansible-inventory --graph
INSTANCE_ID='replace-with-inventory-id'
./run ansible-playbook --limit "$INSTANCE_ID" playbooks/hello.yml
./run ansible-playbook --limit "$INSTANCE_ID" playbooks/nginx.yml
./verify-tunnel "$INSTANCE_ID"
./run ansible-playbook --limit "$INSTANCE_ID" playbooks/nginx.yml
```

The verifier checks HTTP 200 and the welcome page, then closes the tunnel. Expect `changed=0` on the second run. The container has a 64 MiB memory limit, bounded logs and an `unless-stopped` restart policy.

For an interactive browser session, keep this command running and visit [localhost:18080](http://localhost:18080). Press Ctrl+C to close it.

```sh
aws ssm start-session --profile homelab-dev --region us-east-1 \
  --target "$INSTANCE_ID" --document-name AWS-StartPortForwardingSession \
  --parameters '{"portNumber":["8080"],"localPortNumber":["18080"]}'
```

The Docker role checks RPMs before invoking DNF. When packages are missing, it uses 1 GiB of temporary disk swap and cleans up in an Ansible always block. If the connection drops, inspect `swapon --show` and `/var/tmp/homelab-swap.*` before retrying. Deactivate leftover installation swap before removing its file.

## Release after CI

From the repository root, authenticate GitHub CLI and refresh AWS SSO. Run `./scripts/deploy-nginx` from a clean checkout. It checks the current GitHub main commit, its latest push CI result, the AWS account and a single inventory target before deploying and verifying the tunnel. This is a manual local check. Direct Ansible commands bypass it. GitHub Actions never applies infrastructure changes.

## Contributing

Use a [branch and pull request](CONTRIBUTING.md). GitHub requires the branch to be up to date and the `validate` check to pass before merging into `main`.
