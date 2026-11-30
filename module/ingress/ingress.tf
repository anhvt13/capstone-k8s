resource "kubernetes_ingress_v1" "bff-ingress" {
  metadata {
    name = "bff-ingress"
    annotations = {
      "nginx.ingress.kubernetes.io/backend-protocol" = "HTTPS"
    }
  }
  spec {
    ingress_class_name = "nginx"
    tls {
      hosts       = ["bff.com"]
      secret_name = var.bff_ingress_certs_key_name
    }
    rule {
      host = "bff.com"
      http {
        path {
          path      = "/"
          path_type = "Prefix"
          backend {
            service {
              name = var.bff_client_svc_name
              port {
                number = 8080
              }
            }
          }
        }
      }
    }
  }
}
