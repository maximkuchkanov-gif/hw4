
resource "yandex_alb_target_group" "web" {
  name = "web-targets"

  dynamic "target" {
    for_each = yandex_compute_instance.web

    content {
      subnet_id  = yandex_vpc_subnet.hw4.id
      ip_address = target.value.network_interface[0].ip_address
    }
  }
}

resource "yandex_alb_backend_group" "web" {
  name = "web-backend"

  http_backend {
    name             = "web"
    weight           = 1
    port             = 8080
    target_group_ids = [yandex_alb_target_group.web.id]

    load_balancing_config {
      mode            = "ROUND_ROBIN"
      panic_threshold = 0
    }

    healthcheck {
      timeout             = "2s"
      interval            = "5s"
      healthcheck_port    = 8080
      healthy_threshold   = 2
      unhealthy_threshold = 2

      http_healthcheck {
        path = "/health"
      }
    }
  }
}

resource "yandex_alb_http_router" "web" {
  name = "web-router"
}

resource "yandex_alb_virtual_host" "web" {
  name           = "web-host"
  http_router_id = yandex_alb_http_router.web.id

  route {
    name = "web-route"

    http_route {
      http_route_action {
        backend_group_id = yandex_alb_backend_group.web.id
        timeout          = "10s"
      }
    }
  }
}

resource "yandex_alb_load_balancer" "web" {
  name               = "alb"
  network_id         = yandex_vpc_network.hw4.id
  security_group_ids = [yandex_vpc_security_group.alb.id]

  allocation_policy {
    location {
      zone_id   = "ru-central1-a"
      subnet_id = yandex_vpc_subnet.hw4.id
    }
  }

  auto_scale_policy {
    min_zone_size = 2
    max_size      = 2
  }

  listener {
    name = "http"

    endpoint {
      address {
        external_ipv4_address {}
      }

      ports = [80]
    }

    http {
      handler {
        http_router_id = yandex_alb_http_router.web.id
      }
    }
  }

  log_options {
    disable = true
  }

  depends_on = [yandex_alb_virtual_host.web]
}

output "alb_ip" {
  value = yandex_alb_load_balancer.web.listener[0].endpoint[0].address[0].external_ipv4_address[0].address
}
