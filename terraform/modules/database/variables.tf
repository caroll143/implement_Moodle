variable "project_name" {
  description = "Nome do projeto"
  type        = string
  default     = "moodle"
}

variable "private_subnet_ids" {
  description = "IDs das subnets privadas"
  type        = list(string)
}

variable "db_security_group_id" {
  description = "ID do security group do banco"
  type        = string
}

variable "db_name" {
  description = "Nome do banco de dados"
  type        = string
  default     = "moodle"
}

variable "db_username" {
  description = "Usuario do banco de dados"
  type        = string
  default     = "moodle"
}

variable "db_password" {
  description = "Senha do banco de dados"
  type        = string
  sensitive   = true
}
# TODO: Fornecer uma senha segura sem registra-la no Git.
