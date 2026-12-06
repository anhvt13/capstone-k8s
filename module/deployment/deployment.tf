resource "kubernetes_deployment" "redis-deployment" {
  metadata {
    name = "redis-deployment"
  }
  spec {
    replicas = 2
    selector {
      match_labels = {
        app = "redis-cache"
      }
    }
    template {
      metadata {
        labels = {
          app = "redis-cache"
        }
      }
      spec {
        # Node eligibility
        node_selector = {
          "node-role.kubernetes.io/worker" = ""
        }

        # Pod distribution
        topology_spread_constraint {
          max_skew           = 1
          topology_key       = "kubernetes.io/hostname" # built-in Kubernetes node label
          when_unsatisfiable = "ScheduleAnyway"
          label_selector {
            match_labels = {
              app = "redis-cache"
            }
          }
        }
        container {
          name  = "redis-cache"
          image = "redis:8.10.3"
          resources {
            requests = {
              memory : "256Mi"
              cpu : "250m"
            }
            limits = {
              memory : "512Mi"
              # cpu: "250m"
            }
          }
          port {
            container_port = 6379
          }
        }
      }
    }
  }
  lifecycle {
    ignore_changes = [
      spec[0].replicas
    ]
  }
}

resource "kubernetes_deployment" "bff-deployment" {
  metadata {
    name = "bff-deployment"
  }
  spec {
    replicas = 2
    selector {
      match_labels = {
        app = "bff-client"
      }
    }
    template {
      metadata {
        labels = {
          app = "bff-client"
        }
      }
      spec {
        # Node eligibility
        node_selector = {
          "node-role.kubernetes.io/worker" = ""
        }

        # Pod distribution policy
        topology_spread_constraint {
          max_skew           = 1
          topology_key       = "kubernetes.io/hostname" # built-in Kubernetes node label
          when_unsatisfiable = "ScheduleAnyway"
          label_selector {
            match_labels = {
              app = "bff-client"
            }
          }
        }
        container {
          name              = "bff-client"
          image             = "anhvt13/bff-client:1.0.0"
          image_pull_policy = "IfNotPresent"
          resources {
            requests = {
              memory : "256Mi"
              cpu : "250m"
            }
            limits = {
              memory : "512Mi"
              # cpu: "250m"
            }
          }
          port {
            container_port = 8080
          }

          # Spring profile
          env {
            name  = "SPRING_PROFILES_ACTIVE"
            value = "ecs"
          }

          # BFF server keystore password
          env {
            name = "BFF_SERVER_KEYSTORE_PASSWORD"
            value_from {
              secret_key_ref {
                name = var.capstone_credentials_key_name
                key  = "BFF_SERVER_KEYSTORE_PASSWORD"
              }
            }
          }

          # BFF client keystore password
          env {
            name = "BFF_CLIENT_KEYSTORE_PASSWORD"
            value_from {
              secret_key_ref {
                name = var.capstone_credentials_key_name
                key  = "BFF_CLIENT_KEYSTORE_PASSWORD"
              }
            }
          }

          # BFF truststore password
          env {
            name = "BFF_TRUSTSTORE_PASSWORD"
            value_from {
              secret_key_ref {
                name = var.capstone_credentials_key_name
                key  = "BFF_TRUSTSTORE_PASSWORD"
              }
            }
          }

          # Driver M2M client ID
          env {
            name = "DRIVER_M2M_CLIENT_ID"
            value_from {
              secret_key_ref {
                name = var.capstone_credentials_key_name
                key  = "DRIVER_M2M_CLIENT_ID"
              }
            }
          }

          # Driver M2M client secret
          env {
            name = "DRIVER_M2M_CLIENT_SECRET"
            value_from {
              secret_key_ref {
                name = var.capstone_credentials_key_name
                key  = "DRIVER_M2M_CLIENT_SECRET"
              }
            }
          }

          # Mount BFF certificates in the pod
          volume_mount {
            name       = "bff-certs"
            mount_path = "/certs/bff"
            read_only  = true
          }
        }

        # Reference Kubernetes Secret containing BFF certificates
        volume {
          name = "bff-certs"
          secret {
            secret_name = var.bff_certs_key_name
          }
        }
      }
    }
  }
  lifecycle {
    ignore_changes = [
      spec[0].replicas
    ]
  }
}

resource "kubernetes_deployment" "driver-deployment" {
  metadata {
    name = "driver-deployment"
  }
  spec {
    replicas = 2
    selector {
      match_labels = {
        app = "driver-service"
      }
    }
    template {
      metadata {
        labels = {
          app = "driver-service"
        }
      }
      spec {
        # Node eligibility
        node_selector = {
          "node-role.kubernetes.io/worker" = ""
        }

        # Pod distribution policy
        topology_spread_constraint {
          max_skew           = 1
          topology_key       = "kubernetes.io/hostname" # built-in Kubernetes node label
          when_unsatisfiable = "ScheduleAnyway"
          label_selector {
            match_labels = {
              app = "driver-service"
            }
          }
        }
        container {
          name              = "driver-service"
          image             = "anhvt13/driver-service:3.0.0"
          image_pull_policy = "IfNotPresent"

          resources {
            requests = {
              memory : "256Mi"
              cpu : "250m"
            }
            limits = {
              memory : "512Mi"
              # cpu: "250m"
            }
          }
          port {
            container_port = 8082
          }

          # Spring profile
          env {
            name  = "SPRING_PROFILES_ACTIVE"
            value = "k8s"
          }

          # Database URL
          env {
            name  = "DB_URL"
            value = var.db_url
          }

          # Database username
          env {
            name = "DB_USERNAME"
            value_from {
              secret_key_ref {
                name = var.capstone_credentials_key_name
                key  = "DB_USERNAME"
              }
            }
          }

          # Database password
          env {
            name = "DB_PASSWORD"
            value_from {
              secret_key_ref {
                name = var.capstone_credentials_key_name
                key  = "DB_PASSWORD"
              }
            }
          }

          # Driver server keystore password
          env {
            name = "DRIVER_SERVER_KEYSTORE_PASSWORD"
            value_from {
              secret_key_ref {
                name = var.capstone_credentials_key_name
                key  = "DRIVER_SERVER_KEYSTORE_PASSWORD"
              }
            }
          }

          # Driver truststore password
          env {
            name = "DRIVER_TRUSTSTORE_PASSWORD"
            value_from {
              secret_key_ref {
                name = var.capstone_credentials_key_name
                key  = "DRIVER_TRUSTSTORE_PASSWORD"
              }
            }
          }

          # Mount Driver certificates in the pod
          volume_mount {
            name       = "driver-certs"
            mount_path = "/certs/driver"
            read_only  = true
          }
        }

        # Reference the Terraform-managed Driver certificate Secret
        volume {
          name = "driver-certs"
          secret {
            secret_name = var.driver_certs_key_name
          }
        }
      }
    }
  }
  lifecycle {
    ignore_changes = [
      spec[0].replicas
    ]
  }
}




