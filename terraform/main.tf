provider "aws" {
  region = var.region

  # Every resource gets these tags, so cost and ownership are always traceable.
  default_tags {
    tags = {
      Project   = var.project
      ManagedBy = "terraform"
      Repo      = "frormoser/aws-infra-terraform-ansible"
    }
  }
}

# The lab runs in the account's default VPC to keep it cheap and short-lived.
# A production setup would use its own VPC with private subnets.
data "aws_vpc" "default" {
  default = true
}

data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
}

module "web_server" {
  source = "./modules/web_server"

  name               = var.project
  vpc_id             = data.aws_vpc.default.id
  subnet_id          = data.aws_subnets.default.ids[0]
  instance_type      = var.instance_type
  allowed_http_cidrs = var.allowed_http_cidrs
  ssh_public_key     = file(pathexpand(var.ssh_public_key_path))
}
