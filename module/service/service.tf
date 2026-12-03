resource "kubernetes_service" "bff-client" {
  metadata {
    name = "bff-client"
  }
  spec {
    # type = "NodePort"
    selector = {
      app = "bff-client"
    }
    port {
      name        = "bff-forwarding"
      protocol    = "TCP"
      port        = 8080
      target_port = 8080
      # node_port   = 30080
    }
  }
}

resource "kubernetes_service" "driver-service" {
  metadata {
    name = "driver-service"
  }
  spec {
    type = "ClusterIP"
    selector = {
      app = "driver-service"
    }
    port {
      name        = "driver-forwarding"
      protocol    = "TCP"
      port        = 8082
      target_port = 8082
    }
  }
}

resource "kubernetes_service" "redis-cache" {
  metadata {
    name = "redis-cache"
  }
  spec {
    type = "ClusterIP"
    selector = {
      app = "redis-cache"
    }
    port {
      name        = "redis"
      protocol    = "TCP"
      port        = 6379
      target_port = 6379
    }
  }
}

