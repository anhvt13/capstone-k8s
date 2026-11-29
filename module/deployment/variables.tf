variable "driver_certs_key_name" {
  description = "Driver service's certificate key name"
  type        = string
}

variable "capstone_credentials_key_name" {
  description = "Capstone project credentials secret key"
  type        = string
}

variable "bff_certs_key_name" {
  description = "BFF service's certificate key name"
  type        = string
}

variable "db_url" {
  description = "Database URL"
  type        = string
}