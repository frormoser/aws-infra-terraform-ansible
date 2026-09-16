variable "region" {
  description = "AWS region to deploy into."
  type        = string
  default     = "us-east-1"
}

variable "project" {
  description = "Name used for resources and tags."
  type        = string
  default     = "aws-infra-lab"
}

variable "instance_type" {
  description = "EC2 instance type."
  type        = string
  default     = "t3.micro"
}

variable "allowed_http_cidrs" {
  description = "CIDR blocks allowed to reach the web server on port 80. Restrict it to your own IP when possible."
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "ssh_public_key_path" {
  description = "Public key Ansible uses to log in. SSH travels inside an SSM session, so port 22 is never opened."
  type        = string
  default     = "~/.ssh/aws-infra-lab.pub"
}
