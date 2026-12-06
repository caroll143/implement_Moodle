output "vpc_id" {
  description = "ID da VPC"
  value       = aws_vpc.main.id
}

output "public_subnet_ids" {
  description = "IDs das subnets publicas"
  value       = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  description = "IDs das subnets privadas"
  value       = aws_subnet.private[*].id
}

output "app_security_group_id" {
  description = "ID do security group da aplicacao"
  value       = aws_security_group.app.id
}

output "db_security_group_id" {
  description = "ID do security group do banco"
  value       = aws_security_group.db.id
}
# TODO: Conferir os identificadores da rede apos o deploy.
