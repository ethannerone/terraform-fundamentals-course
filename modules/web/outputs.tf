output "instance_id" {
  description = "ID of the web server instance."
  value       = aws_instance.this.id
}

output "public_ip" {
  description = "Public IPv4 address of the web server."
  value       = aws_instance.this.public_ip
}

output "security_group_id" {
  description = "ID of the web server's security group."
  value       = aws_security_group.this.id
}
