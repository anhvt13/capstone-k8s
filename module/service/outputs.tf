output "bff_client_svc_name" {
  description = "BFF-client service name registered"
  value       = kubernetes_service.bff-client.metadata[0].name
}
