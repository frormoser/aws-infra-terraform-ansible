# AWS provisioning lab — Terraform + Ansible over SSM

[![CI](https://github.com/frormoser/aws-infra-terraform-ansible/actions/workflows/ci.yml/badge.svg)](https://github.com/frormoser/aws-infra-terraform-ansible/actions/workflows/ci.yml)

> **Personal lab.** Built to practice and to document decisions, not to run in
> production. Scope, trade-offs and what I would change are described below.

Terraform provisions an EC2 web server with **no SSH port open**. Ansible
configures it through **AWS Systems Manager**, and the security group only
allows HTTP.

**Live demo:** https://aws-infra-terraform-ansible.netlify.app — the same page
Nginx serves on the instance ([`site/index.html`](site/index.html)).

## Architecture

```mermaid
flowchart LR
    dev[Laptop<br/>Terraform · Ansible · AWS CLI]
    subgraph aws[AWS account · default VPC]
        sg[Security group<br/>80/tcp in · no 22]
        ec2[EC2 · Amazon Linux 2023<br/>Nginx · IMDSv2]
        ssm[Systems Manager]
        s3[(S3<br/>Terraform state)]
    end
    user[Visitor] -->|HTTP| sg --> ec2
    dev -->|terraform apply| s3
    dev -->|SSH inside an SSM session| ssm --> ec2
    ec2 -. outbound SSM agent .-> ssm
```

## Layout

```
terraform/
  versions.tf              Terraform and provider versions, S3 backend
  main.tf                  Provider with default tags, default VPC lookup, module call
  variables.tf / outputs.tf
  backend.hcl.example      Bucket settings for the remote state
  modules/web_server/      Security group, IAM role for SSM, key pair, instance
ansible/
  ansible.cfg              SSH tunnelled through SSM (ProxyCommand)
  inventory.example.ini    Hosts are instance IDs, not IPs
  playbook.yml             Installs Nginx and publishes site/index.html
site/index.html            The page, served by Nginx and by Netlify
.github/workflows/ci.yml   terraform fmt + validate, Ansible syntax check
```

## Decisions

| Decision | Why |
|---|---|
| No inbound port 22 | Administration goes through Session Manager. Nothing to brute-force, no bastion to maintain. |
| SSH over SSM for Ansible | Ansible keeps its normal SSH transport; SSM only carries it. The instance ID is the host. |
| IMDSv2 required | Blocks the SSRF-style credential theft that IMDSv1 allows. |
| AMI from an SSM public parameter | Always the latest Amazon Linux 2023, no hardcoded ID per region. |
| Remote state in S3 with native locking | Same setup a team would use; `use_lockfile` needs Terraform 1.10+. |
| `default_tags` on the provider | Every resource carries project and owner, so cost is traceable. |
| Module for the web server | The root only wires inputs; the module can be reused per environment. |

## Run it

Prerequisites: Terraform 1.10+, AWS CLI v2 with the
[Session Manager plugin](https://docs.aws.amazon.com/systems-manager/latest/userguide/session-manager-working-with-install-plugin.html),
Ansible, and an S3 bucket for the state.

```bash
# 1. Key pair for Ansible (only the public key goes to AWS)
ssh-keygen -t ed25519 -f ~/.ssh/aws-infra-lab -N ""

# 2. Infrastructure
cd terraform
cp backend.hcl.example backend.hcl        # set your bucket
terraform init -backend-config=backend.hcl
terraform apply -var='allowed_http_cidrs=["<your-ip>/32"]'

# 3. Configuration
cd ../ansible
cp inventory.example.ini inventory.ini    # set the instance_id output
ansible-playbook playbook.yml

# 4. Shell access without SSH
aws ssm start-session --target <instance_id>
```

Clean up with `terraform destroy`. A `t3.micro` running for a short test costs
cents; the S3 state bucket is kept.

## What would change in production

- A dedicated VPC with private subnets and VPC endpoints for SSM, instead of
  the default VPC and a public IP.
- An Application Load Balancer with a TLS certificate from ACM.
- An Auto Scaling group across availability zones instead of one instance.
- The Ansible step replaced by a baked AMI or by SSM State Manager.

## History

The first version (Sept. 2025) used a hardcoded AMI, a public IP and SSH on
port 22. This version keeps the same goal with the access model I now use at
work.
