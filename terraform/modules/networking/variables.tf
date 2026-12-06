variable "project_name" {
  description = "Nome do projeto"
  type        = string
  default     = "moodle"
}

variable "vpc_cidr" {
  description = "Bloco CIDR da VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "ssh_allowed_cidr" {
  description = "Endereco IP autorizado para acesso SSH"
  type        = string
}
# TODO: Informar o CIDR autorizado para acesso SSH.
