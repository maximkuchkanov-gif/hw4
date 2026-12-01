variable "my_ip" {
  type = string
}

resource "yandex_vpc_security_group" "vm" {
  name       = "vm-sec"
  network_id = yandex_vpc_network.hw4.id

  ingress {
    protocol       = "TCP"
    port           = 22
    v4_cidr_blocks = [var.my_ip]
  }

  egress {
    protocol       = "ANY"
    v4_cidr_blocks = ["0.0.0.0/0"]
  }
}