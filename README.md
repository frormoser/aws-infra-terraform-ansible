# AWS EC2 without public SSH

[![Checks](https://github.com/frormoser/aws-infra-terraform-ansible/actions/workflows/ci.yml/badge.svg)](https://github.com/frormoser/aws-infra-terraform-ansible/actions/workflows/ci.yml)

![A laptop reaches EC2 through Systems Manager; the internet reaches it over HTTP and a wall stops SSH](docs/architecture.svg)

Terraform creates a web server on AWS and Ansible configures it, **with port 22
closed**. Administration goes through AWS Systems Manager, and every push checks
that nobody opens the port again.

It is a personal lab, built to practice and to write down why each decision was
made.

[Live demo](https://aws-infra-terraform-ansible.netlify.app) ·
[Checks](https://github.com/frormoser/aws-infra-terraform-ansible/actions/workflows/ci.yml)

## What every push proves

| Check | What it proves |
|---|---|
| [Terraform tests](terraform/tests/web_server.tftest.hcl) | Port 80 opens only to the chosen networks, the disk is encrypted, the credentials of the server are protected and its role only reaches Systems Manager. AWS is mocked, so no account is needed. |
| [Policies](policies), with Checkov | No rule reaches port 22, not even for one address. Checkov's own rules cover other known mistakes. |
| ansible-lint | The playbook follows the good practices of Ansible. |
| `terraform fmt` and `validate` | The code is tidy and consistent. |

To see it fail, install the tools with `pip install -r requirements.txt`, add a
rule for port 22 and run `checkov`:

```
Check: CKV2_LAB_1: "Ensure no rule lets anyone reach port 22"
	FAILED for resource: module.web_server.aws_vpc_security_group_ingress_rule.ssh
```

## Decisions

| Decision | Why |
|---|---|
| No port 22 and no bastion | There is nothing to attack from outside, and one server less to maintain. |
| Ansible over a Systems Manager session | Ansible still uses SSH, but inside a session that the server opened from its side and that IAM controls. |
| The metadata service asks for a token (IMDSv2) | A bug that makes the web server open any URL is not enough to steal the credentials of its role. |
| No default for who can see the page | Opening it to everyone has to be a decision. |
| Amazon Linux from the parameter that AWS publishes | It is always the latest image. When there is a new one, the next `apply` replaces the server and Ansible configures it again. |
| State in S3, locked by S3 itself | Two people cannot apply at the same time, and there is no DynamoDB table to maintain. |

## Run it

You need Terraform 1.10 or later, the AWS CLI with the
[Session Manager plugin](https://docs.aws.amazon.com/systems-manager/latest/userguide/session-manager-working-with-install-plugin.html),
Ansible, and an S3 bucket for the state.

```bash
# The key that Ansible logs in with. Only the public half goes to AWS.
ssh-keygen -t ed25519 -f ~/.ssh/aws-infra-lab -N ""

# The server
cd terraform
cp backend.hcl.example backend.hcl     # write your bucket
terraform init -backend-config=backend.hcl
terraform apply -var 'allowed_http_cidrs=["203.0.113.10/32"]'     # your address

# What runs on it. The comma turns the instance ID into an inventory.
cd ../ansible
ansible-playbook -i "$(terraform -chdir=../terraform output -raw instance_id)," playbook.yml
```

`terraform output` shows the address of the page and the command that opens a
shell. `terraform destroy` removes everything except the bucket.

## What I would change for production

- Its own VPC, with private subnets and endpoints for Systems Manager, instead of
  the default VPC and a public address.
- A load balancer with a TLS certificate.
- An Auto Scaling group across zones instead of one server.
- Nginx built into the image, instead of configuring a running server.

## Layout

```
terraform/                       Provider, remote state and the default network
terraform/modules/web_server/    Firewall, role, key and server
terraform/tests/                 Tests of the module, with AWS mocked
policies/                        Checkov policies of this lab
ansible/                         Installs Nginx and publishes the page
site/                            The page, also published on Netlify as the demo
.github/workflows/ci.yml         The checks
```

## Licenses

Code under [MIT](LICENSE). The page uses a subset of
[Mona Sans](https://github.com/github/mona-sans), under the
[SIL Open Font License](site/fonts/OFL.txt).
