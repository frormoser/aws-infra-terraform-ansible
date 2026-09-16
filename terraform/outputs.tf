output "instance_id" {
  description = "Instance ID. Ansible and Session Manager use it instead of an IP address."
  value       = module.web_server.instance_id
}

output "public_url" {
  description = "URL of the web page served by Nginx."
  value       = "http://${module.web_server.public_dns}"
}

output "ssm_session_command" {
  description = "Open a shell on the instance without SSH keys or open ports."
  value       = "aws ssm start-session --target ${module.web_server.instance_id} --region ${var.region}"
}
