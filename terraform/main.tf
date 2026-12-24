provider "aws" {
  region = var.region

  # Every resource gets these tags, so cost and ownership can be traced.
  default_tags {
    tags = {
      Project   = var.project
      ManagedBy = "terraform"
      Repo      = "frormoser/aws-infra-terraform-ansible"
    }
  }
}

# The account's default VPC keeps the lab cheap and short-lived.
data "aws_vpc" "default" {
  default = true
}

# Not every zone has every instance type, so the subnet comes from one that does.
data "aws_ec2_instance_type_offerings" "zones" {
  location_type = "availability-zone"

  filter {
    name   = "instance-type"
    values = [var.instance_type]
  }
}

data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }

  filter {
    name   = "availability-zone"
    values = data.aws_ec2_instance_type_offerings.zones.locations
  }
}

module "web_server" {
  source = "./modules/web_server"

  name               = var.project
  vpc_id             = data.aws_vpc.default.id
  subnet_id          = sort(data.aws_subnets.default.ids)[0]
  instance_type      = var.instance_type
  allowed_http_cidrs = var.allowed_http_cidrs
  ssh_public_key     = file(pathexpand(var.ssh_public_key_path))
}
