variable "project_name" {
  type    = string
  default = "moodle"
}

variable "public_subnet_id" {
  type = string
}

variable "app_security_group_id" {
  type = string
}

variable "db_host" {
  type = string
}

variable "db_port" {
  type    = number
  default = 5432
}

variable "db_name" {
  type = string
}

variable "db_username" {
  type = string
}

variable "db_password" {
  type      = string
  sensitive = true
}

variable "moodle_password" {
  type      = string
  sensitive = true
}
# TODO: Fornecer as credenciais por variaveis sensiveis.
