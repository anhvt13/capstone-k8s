output "driver_certs_key_name" {
  description = "Driver service's certificate key name"
  value       = kubernetes_secret.driver_certs.metadata[0].name
}

output "capstone_credentials_key_name" {
  description = "Capstone project credentials secret key"
  value       = kubernetes_secret.capstone_credentials.metadata[0].name
}

output "bff_certs_key_name" {
  description = "BFF service's certificate key name"
  value       = kubernetes_secret.bff_certs.metadata[0].name
}

output "bff_ingress_certs_key_name" {
  description = "BFF ingress's certificate key name"
  value       = kubernetes_secret.bff_ingress_certs.metadata[0].name
}