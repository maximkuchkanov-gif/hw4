terraform {
  required_version = ">= 1.0"

  required_providers {
    yandex = {
      source = "yandex-cloud/yandex"
    }
  }
}

provider "yandex" {
  zone = "ru-central1-a"
}

resource "yandex_vpc_network" "hw4" {
  name = "hw4"
}

resource "yandex_vpc_subnet" "hw4" {
  name           = "hw4-subnet"
  zone           = "ru-central1-a"
  network_id     = yandex_vpc_network.hw4.id
  v4_cidr_blocks = ["10.10.0.0/24"]
}

output "network_id" {
  value = yandex_vpc_network.hw4.id
}

output "subnet_id" {
  value = yandex_vpc_subnet.hw4.id
}