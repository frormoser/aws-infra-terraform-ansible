output "instance_id" {
  description = "ID of the instance."
  value       = aws_instance.web.id
}

output "public_dns" {
  description = "Public name of the instance."
  value       = aws_instance.web.public_dns
}
