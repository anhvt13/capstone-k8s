resource "kubernetes_secret" "driver_certs" {
  metadata {
    name = "driver-certs"
  }
  type = "Opaque"
  binary_data = {
    "driver-service-keystore.p12"   = filebase64("${path.module}/../../certs/driver/driver-service-keystore.p12")
    "driver-service-truststore.p12" = filebase64("${path.module}/../../certs/driver/driver-service-truststore.p12")
  }
}

resource "kubernetes_secret" "bff_certs" {
  metadata {
    name = "bff-certs"
  }
  type = "Opaque"
  binary_data = {
    "bff-client-keystore.p12" = filebase64("${path.module}/../../certs/bff/bff-client-keystore.p12")
    "bff-server-keystore.p12" = filebase64("${path.module}/../../certs/bff/bff-server-keystore.p12")
    "bff-truststore.p12"      = filebase64("${path.module}/../../certs/bff/bff-truststore.p12")
  }
}

resource "kubernetes_secret" "bff_ingress_certs" {
  metadata {
    name = "bff-ingress-certs"
  }
  type = "kubernetes.io/tls"
  data = {
    "tls.crt" = file("${path.module}/../../certs/ingress/bff-ingress.crt")
    "tls.key" = file("${path.module}/../../certs/ingress/bff-ingress.key")
  }
}

resource "kubernetes_secret" "capstone_credentials" {
  metadata {
    name = "capstone-credentials"
  }
  type = "Opaque"
  data = {
    BFF_SERVER_KEYSTORE_PASSWORD    = var.bff_server_keystore_password
    BFF_CLIENT_KEYSTORE_PASSWORD    = var.bff_client_keystore_password
    BFF_TRUSTSTORE_PASSWORD         = var.bff_truststore_password
    DRIVER_M2M_CLIENT_ID            = var.driver_m2m_client_id
    DRIVER_M2M_CLIENT_SECRET        = var.driver_m2m_client_secret
    DB_USERNAME                     = var.db_username
    DB_PASSWORD                     = var.db_password
    DRIVER_SERVER_KEYSTORE_PASSWORD = var.driver_server_keystore_password
    DRIVER_TRUSTSTORE_PASSWORD      = var.driver_truststore_password
  }
}