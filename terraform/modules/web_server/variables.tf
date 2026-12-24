variable "name" {
  description = "Prefix for the names of the resources."
  type        = string
}

variable "vpc_id" {
  description = "VPC of the security group."
  type        = string
}

variable "subnet_id" {
  description = "Subnet of the instance. It needs a way out to the internet, or VPC endpoints, for the Systems Manager agent."
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type."
  type        = string
}

variable "allowed_http_cidrs" {
  description = "IPv4 networks that can reach port 80."
  type        = list(string)

  validation {
    condition     = length(var.allowed_http_cidrs) > 0 && alltrue([for cidr in var.allowed_http_cidrs : can(cidrnetmask(cidr))])
    error_message = "Write at least one IPv4 network, such as 203.0.113.10/32."
  }
}

variable "ssh_public_key" {
  description = "Public key that Ansible logs in with."
  type        = string
}
