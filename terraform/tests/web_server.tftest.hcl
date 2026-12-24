# Tests of the web_server module. AWS is mocked, so they need no account and no
# credentials, and they create nothing.

mock_provider "aws" {}

variables {
  name               = "test"
  vpc_id             = "vpc-0123456789abcdef0"
  subnet_id          = "subnet-0123456789abcdef0"
  instance_type      = "t3.micro"
  allowed_http_cidrs = ["203.0.113.10/32", "198.51.100.0/24"]
  ssh_public_key     = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIxKRu9+hGHeuBacgOmgDpPdSXEh61kdmQEyQXKgGQiZ test"
}

run "only_http_comes_in" {
  command = plan

  module {
    source = "./modules/web_server"
  }

  assert {
    condition = alltrue([
      for rule in aws_vpc_security_group_ingress_rule.http :
      rule.ip_protocol == "tcp" && rule.from_port == 80 && rule.to_port == 80
    ])
    error_message = "Port 80 has to be the only one that is open."
  }

  assert {
    condition     = toset([for rule in aws_vpc_security_group_ingress_rule.http : rule.cidr_ipv4]) == toset(var.allowed_http_cidrs)
    error_message = "Only the chosen networks can reach the page."
  }
}

run "disk_and_credentials_are_protected" {
  command = plan

  module {
    source = "./modules/web_server"
  }

  assert {
    condition     = aws_instance.web.root_block_device[0].encrypted == true
    error_message = "The disk has to be encrypted."
  }

  assert {
    condition     = aws_instance.web.metadata_options[0].http_tokens == "required"
    error_message = "The metadata service has to ask for a token."
  }

  assert {
    condition     = aws_iam_role_policy_attachment.ssm.policy_arn == "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
    error_message = "The role of the instance is only for Systems Manager."
  }
}

run "rejects_an_address_without_its_network" {
  command = plan

  module {
    source = "./modules/web_server"
  }

  variables {
    allowed_http_cidrs = ["203.0.113.10"]
  }

  expect_failures = [var.allowed_http_cidrs]
}

run "rejects_an_empty_list" {
  command = plan

  module {
    source = "./modules/web_server"
  }

  variables {
    allowed_http_cidrs = []
  }

  expect_failures = [var.allowed_http_cidrs]
}
