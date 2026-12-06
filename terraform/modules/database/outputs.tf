output "db_host" {
  description = "Endereco do banco RDS"
  value       = aws_db_instance.main.address
}

output "db_port" {
  description = "Porta do banco"
  value       = aws_db_instance.main.port
}

output "db_name" {
  description = "Nome do banco"
  value       = var.db_name
}

output "db_username" {
  description = "Usuario do banco"
  value       = var.db_username
}

output "db_password" {
  description = "Senha do banco"
  value       = var.db_password
  sensitive   = true
}
# TODO: Conferir o endpoint do RDS apos o provisionamento.
