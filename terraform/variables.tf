variable "region" {
  description = "AWS region."
  type        = string
  default     = "us-east-1"
}

variable "project" {
  description = "Name for resources and tags."
  type        = string
  default     = "aws-infra-lab"
}

variable "instance_type" {
  description = "EC2 instance type."
  type        = string
  default     = "t3.micro"
}

# No default: opening the page to everyone has to be a decision.
variable "allowed_http_cidrs" {
  description = "IPv4 networks that can see the page, such as [\"203.0.113.10/32\"]."
  type        = list(string)
}

variable "ssh_public_key_path" {
  description = "Public key that Ansible logs in with."
  type        = string
  default     = "~/.ssh/aws-infra-lab.pub"
}
