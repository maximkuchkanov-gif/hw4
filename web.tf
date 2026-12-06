resource "yandex_compute_instance" "web" {
  count = 2

  name        = "web-${count.index + 1}"
  hostname    = "web-${count.index + 1}"
  platform_id = "standard-v3"
  zone        = "ru-central1-a"

  resources {
    cores         = 2
    memory        = 2
    core_fraction = 20
  }

  boot_disk {
    initialize_params {
      image_id = data.yandex_compute_image.ubuntu.id
      type     = count.index == 0 ? "network-hdd" : "network-ssd"
      size     = 10
    }
  }

  network_interface {
    subnet_id          = yandex_vpc_subnet.hw4.id
    nat                = false
    security_group_ids = [yandex_vpc_security_group.web.id]
  }

  metadata = {
    user-data = templatefile("${path.module}/cloud-init.yaml", {
      ssh_key     = trimspace(file(pathexpand("~/.ssh/hw4_ed25519.pub")))
      server_code = filebase64("${path.module}/server.py")
      name        = "web-${count.index + 1}"
    })
  }
}

output "web_ips" {
  value = yandex_compute_instance.web[*].network_interface[0].ip_address
}
