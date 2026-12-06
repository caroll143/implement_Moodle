variable "project_name" {
  description = "Nome do projeto"
  type        = string
  default     = "moodle-3925000"
}

variable "vpc_cidr" {
  description = "CIDR da VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "ssh_allowed_cidr" {
  description = "IP autorizado para SSH"
  type        = string

  validation {
    condition = (
      can(cidrnetmask(var.ssh_allowed_cidr)) &&
      endswith(var.ssh_allowed_cidr, "/32")
    )
    error_message = "Informe seu IP publico com /32."
  }
}

variable "db_name" {
  description = "Nome do banco"
  type        = string
  default     = "moodle"
}

variable "db_username" {
  description = "Usuario do banco"
  type        = string
  default     = "moodle"
}

variable "db_password" {
  description = "Senha do RDS"
  type        = string
  sensitive   = true
}

variable "moodle_password" {
  description = "Senha do administrador Moodle"
  type        = string
  sensitive   = true
}
# TODO: Configurar as variaveis obrigatorias conforme o README.
