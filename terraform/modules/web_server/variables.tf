variable "name" {
  description = "Prefix for resource names."
  type        = string
}

variable "vpc_id" {
  description = "VPC where the security group is created."
  type        = string
}

variable "subnet_id" {
  description = "Subnet for the instance. It needs a route to the internet (or VPC endpoints) for the SSM agent."
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type."
  type        = string
}

variable "allowed_http_cidrs" {
  description = "CIDR blocks allowed on port 80."
  type        = list(string)
}

variable "ssh_public_key" {
  description = "Public key content for the Ansible user."
  type        = string
}
