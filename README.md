# OpenVPN + PPTP Server для Ubuntu 20.04

Этот проект содержит скрипты для автоматической установки и настройки OpenVPN сервера с PPTP сервером внутри VPN туннеля.

## Архитектура

```
                    Интернет
                        │
                        ▼
              ┌─────────────────┐
              │   Ubuntu Server │
              │   (Public IP)   │
              │                 │
              │  ┌───────────┐  │
              │  │  OpenVPN  │  │
              │  │  Server   │  │
              │  │ (Port 1194)│  │
              │  └─────┬─────┘  │
              │        │        │
              │   tun0: 10.8.0.1│
              │        │        │
              │  ┌─────┴─────┐  │
              │  │   PPTP    │  │
              │  │  Server   │  │
              │  │ (10.8.0.1)│  │
              │  └───────────┘  │
              │                 │
              │  PPTP Network:  │
              │  10.99.99.0/24  │
              └─────────────────┘
```

## Быстрый старт

### 1. Установка OpenVPN сервера

```bash
# Загрузите скрипты на сервер
chmod +x *.sh

# Установите OpenVPN
sudo ./install-openvpn.sh
```

### 2. Установка PPTP сервера

```bash
# Установите PPTP (доступен только через OpenVPN)
sudo ./install-pptp.sh
```

### 3. Создание клиента OpenVPN

```bash
# Создайте конфигурацию для клиента
sudo ./create-client.sh client1
```

Файл конфигурации будет создан в `/root/openvpn-clients/client1.ovpn`

## Файлы проекта

| Файл | Описание |
|------|----------|
| `install-openvpn.sh` | Установка OpenVPN сервера |
| `install-pptp.sh` | Установка PPTP сервера |
| `create-client.sh` | Создание клиентских сертификатов |
| `add-pptp-user.sh` | Добавление пользователя PPTP |
| `remove-pptp-user.sh` | Удаление пользователя PPTP |
| `list-pptp-users.sh` | Список пользователей PPTP |
| `status.sh` | Статус VPN серверов |
| `uninstall.sh` | Удаление VPN серверов |

## Управление пользователями PPTP

### Добавление пользователя

```bash
# С динамическим IP
sudo ./add-pptp-user.sh username password

# Со статическим IP
sudo ./add-pptp-user.sh username password 10.99.99.100
```

### Удаление пользователя

```bash
sudo ./remove-pptp-user.sh username
```

### Список пользователей

```bash
sudo ./list-pptp-users.sh
```

## Подключение клиента

### Шаг 1: Подключение к OpenVPN

1. Скопируйте файл `.ovpn` на устройство клиента
2. Импортируйте конфигурацию в OpenVPN клиент:
   - **Windows**: OpenVPN GUI или OpenVPN Connect
   - **macOS**: Tunnelblick или OpenVPN Connect
   - **Linux**: `sudo openvpn --config client1.ovpn`
   - **Android/iOS**: OpenVPN Connect

### Шаг 2: Подключение к PPTP

После подключения к OpenVPN, настройте PPTP подключение:

- **Сервер PPTP**: `10.8.0.1`
- **Логин**: `vpnuser` (или созданный вами)
- **Пароль**: (установленный пароль)
- **Шифрование**: MPPE 128-bit

#### Windows
1. Панель управления → Сеть и Интернет → Центр управления сетями
2. Создать новое подключение → VPN → PPTP
3. Адрес сервера: `10.8.0.1`

#### Linux
```bash
# Установка клиента
sudo apt-get install pptp-linux

# Создание подключения
sudo pptpsetup --create vpn-pptp --server 10.8.0.1 --username vpnuser --password YOUR_PASSWORD --encrypt

# Подключение
sudo pon vpn-pptp
```

#### macOS
1. Системные настройки → Сеть → +
2. Интерфейс: VPN, Тип VPN: PPTP
3. Адрес сервера: `10.8.0.1`

## Сетевые настройки

| Параметр | Значение |
|----------|----------|
| OpenVPN порт | 1194/UDP |
| OpenVPN сеть | 10.8.0.0/24 |
| OpenVPN сервер | 10.8.0.1 |
| PPTP сервер | 10.8.0.1 (внутри VPN) |
| PPTP порт | 1723/TCP |
| PPTP сеть | 10.99.99.0/24 |
| PPTP клиенты | 10.99.99.10 - 10.99.99.254 |

## Проверка статуса

```bash
# Общий статус
sudo ./status.sh

# Статус OpenVPN
sudo systemctl status openvpn@server

# Статус PPTP
sudo systemctl status pptpd

# Логи OpenVPN
sudo tail -f /var/log/openvpn/openvpn.log

# Логи PPTP
sudo tail -f /var/log/syslog | grep pptp
```

## Устранение неполадок

### OpenVPN не запускается

```bash
# Проверьте логи
sudo journalctl -u openvpn@server -e

# Проверьте конфигурацию
sudo openvpn --config /etc/openvpn/server.conf --verb 4
```

### PPTP не работает

```bash
# Проверьте, что OpenVPN работает
ip addr show tun0

# Проверьте, что PPTP слушает
sudo netstat -tlnp | grep 1723

# Проверьте firewall
sudo iptables -L -n | grep -E "gre|1723"
```

### Клиент не может подключиться к PPTP

1. Убедитесь, что сначала подключились к OpenVPN
2. Проверьте маршрут: `ping 10.8.0.1`
3. Проверьте credentials в `/etc/ppp/chap-secrets`

## Безопасность

### Важные рекомендации

1. **Измените пароли по умолчанию** в `/etc/ppp/chap-secrets`
2. **Используйте сложные пароли** для PPTP пользователей
3. **Регулярно обновляйте** систему: `apt update && apt upgrade`
4. **Настройте fail2ban** для защиты от брутфорса
5. **Храните .ovpn файлы** в безопасном месте

### Firewall

Скрипты автоматически настраивают iptables. Открытые порты:
- 1194/UDP - OpenVPN
- 1723/TCP - PPTP (только внутри VPN)
- GRE протокол - для PPTP

## Удаление

```bash
sudo ./uninstall.sh
```

## Требования

- Ubuntu 20.04 LTS
- Root доступ
- Публичный IP адрес
- Минимум 512 MB RAM
- Открытый порт 1194/UDP на firewall/роутере

## Лицензия

MIT License

## Поддержка

При возникновении проблем:
1. Проверьте логи: `/var/log/openvpn/openvpn.log`
2. Проверьте статус: `sudo ./status.sh`
3. Убедитесь, что все порты открыты
