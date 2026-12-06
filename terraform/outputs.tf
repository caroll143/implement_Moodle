output "vpc_id" {
  description = "ID da VPC"
  value       = module.networking.vpc_id
}

output "public_subnet_ids" {
  description = "Subnets publicas"
  value       = module.networking.public_subnet_ids
}

output "private_subnet_ids" {
  description = "Subnets privadas"
  value       = module.networking.private_subnet_ids
}

output "public_ip" {
  description = "IP publico da EC2"
  value       = module.compute.public_ip
}

output "public_dns" {
  description = "DNS publico da EC2"
  value       = module.compute.public_dns
}

output "moodle_url" {
  description = "URL de acesso ao Moodle"
  value       = "http://${module.compute.public_dns}"
}

output "db_host" {
  description = "Endereco do RDS"
  value       = module.database.db_host
}

output "db_port" {
  description = "Porta do RDS"
  value       = module.database.db_port
}
# TODO: Consultar os outputs apos o provisionamento.
