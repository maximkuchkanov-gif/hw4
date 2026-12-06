# ДЗ №4 «Облака»
**ФИО:** Кучканов Максим Артемович  
**Группа:** БПМИ2614  
**Ожидаемые баллы:** 8 основных + 2 бонусных за Terraform (за уровни 6 и 8)

## Уровень 4

Создал аккаунт Yandex Cloud и вошёл в консоль управления.

![Консоль Yandex Cloud](screen/lvl%204/console.png)

## Уровень 6

Terraform создал сеть `hw4`, подсеть `hw4-subnet` с диапазоном `10.10.0.0/24`, ВМ `myvm` на Ubuntu 24.04 и группу безопасности `vm-sec`. На скриншотах уровня 6 внутренний IP ВМ — `10.10.0.30`, внешний — `51.250.4.171`. Позднее ВМ была пересоздана для уровня 8 и получила адреса `10.10.0.22` и `84.201.131.130`. Подключился по SSH с ключом, выполнил `hostname` и `ip -brief address`.

Скриншоты сети, ВМ и подключения:

![Ресурсы Terraform](screen/lvl%206/terraform.png)

![Сеть hw4](screen/lvl%206/network.png)

![Подсеть hw4-subnet](screen/lvl%206/subnet.png)

![Виртуальная машина myvm](screen/lvl%206/vm.png)

![Правила группы vm-sec](screen/lvl%206/vm-sec.png)

![Подключение по SSH и выполненные команды](screen/lvl%206/ssh.png)

## Уровень 8

Terraform создал `web-1` (`10.10.0.21`) и `web-2` (`10.10.0.17`) без публичных IP, Application Load Balancer `alb`, target group, backend group, HTTP router, virtual host и группы безопасности. ALB слушал публичный адрес `84.252.128.104:80` и передавал запросы на порт `8080`. Балансировка — Round Robin. Health checks обращались к `/health` каждые 5 секунд с таймаутом 2 секунды; для изменения статуса требовалось 2 результата подряд. Panic threshold — 0.

На каждой ВМ через cloud-init устанавливался Python-сервер и запускался systemd-сервис `web.service`. Использован без изменений [пример `server.py` преподавателя](https://github.com/Nikfilk2030/missing_semester_hse_cs/blob/main/2026/amcs/year_1/hw_4/code/simple_web/server.py).

![Backend-ВМ без публичных IP](screen/lvl%208/VM.png)

## Схема инфраструктуры

![Схема сети, балансировщика и двух backend-ВМ](architecture.png)

*Сгенерирована в ИИ по просьбе

## Сетевая безопасность

- `alb-sec`: входящий HTTP 80 из интернета и служебные проверки на 30080.
- `web-sec`: HTTP 8080 только от `alb-sec`, SSH 22 только от `vm-sec`.
- `vm-sec`: входящий SSH 22 только с указанного публичного IP.
- У `web-1` и `web-2` не было публичных IP.

Настройки доступа:

![Группа безопасности балансировщика](screen/lvl%208/alb-security.png)

![Группа безопасности backend-ВМ](screen/lvl%208/security.png)

## Три проверки уровня 8

1. **Балансировка.** С `myvm` запросы к публичному IP ALB вернули ответы и от `web-1`, и от `web-2`.

   ![Ответы от обоих backend-серверов](screen/lvl%208/requests.png)

2. **Отказоустойчивость.** Остановил `web.service` на `web-1`. Health check сменил его статус с HEALTHY на UNHEALTHY; запросы обслуживал только `web-2`.

   ![Остановка сервиса на web-1](screen/lvl%208/stop-web.png)

   ![Оба backend-сервера здоровы до остановки](screen/lvl%208/healthy.png)

   ![web-1 стал UNHEALTHY](screen/lvl%208/unhealthy.png)

   ![Ответы только от web-2 после остановки web-1](screen/lvl%208/failover.png)

3. **Запрет обхода ALB.** С `myvm` запросы напрямую к `10.10.0.21:8080` и `10.10.0.17:8080` завершились таймаутом.

   ![Таймаут прямых HTTP-запросов к backend-ВМ](screen/lvl%208/access-denied.png)

Публичный адрес ALB успешно проверен **из `myvm`**. Повторный запрос с моего локального ПК завершился таймаутом. Перед удалением `web-1` оставался `UNHEALTHY`: восстановить сервис по SSH не удалось из-за таймаута подключения через `myvm`. Для демонстрации отказоустойчивости это состояние подтверждено проверкой ALB; обе ВМ после этого удалены.

## Как воспроизвести

Нужны аккаунт Yandex Cloud с настроенной оплатой, `yc` CLI, Terraform и доступ к сети. Настроить `yc init`, выбрать облако и каталог. Создать SSH-ключ `~/.ssh/hw4_ed25519` и публичный `~/.ssh/hw4_ed25519.pub`. Конфигурация читает публичный ключ по этому пути. Команды для PowerShell:

```powershell
ssh-keygen -t ed25519 -f "$HOME/.ssh/hw4_ed25519"
$env:YC_TOKEN = (yc iam create-token)
$env:YC_CLOUD_ID = (yc config get cloud-id)
$env:YC_FOLDER_ID = (yc config get folder-id)
$env:TF_VAR_my_ip = "$(Invoke-RestMethod 'https://api.ipify.org')/32"
terraform init
terraform plan
terraform apply
terraform output
```

После развёртывания проверить `yc compute instance list`, `yc alb load-balancer target-states alb --backend-group-name web-backend --target-group-name web-targets`, запросы к `http://<alb_ip>/` с `myvm`, прямые запросы к `http://<web_ip>:8080/` с `myvm` и работу после `sudo systemctl stop web` на одном backend. SSH к backend проходит через `myvm`. По окончании:

```powershell
terraform plan -destroy
terraform destroy
```

При повторном запуске нужно заново задать переменные окружения, особенно актуальный внешний IP для SSH. В конфигурации заданы зона `ru-central1-a` и образы Ubuntu 24.04.
