output "instance_id" {
  description = "Ansible and Session Manager use this ID instead of an address."
  value       = module.web_server.instance_id
}

output "url" {
  description = "The page that Nginx serves."
  value       = "http://${module.web_server.public_dns}"
}

output "shell" {
  description = "Opens a shell on the instance, without SSH."
  value       = "aws ssm start-session --region ${var.region} --target ${module.web_server.instance_id}"
}
