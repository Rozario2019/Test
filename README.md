# Установка OpenVPN и PPTP на Ubuntu 20.04

Ниже — практичный, минимальный гайд, чтобы на Ubuntu 20.04 поднять два VPN-сервиса:
OpenVPN и PPTP. PPTP считается небезопасным (MS-CHAPv2 давно взломан),
поэтому используйте его только если это жестко требуется и только для доверенных клиентов.

## 1) Подготовка

Обновите систему и установите нужные пакеты:

- OpenVPN: `openvpn` и `easy-rsa`
- PPTP: `pptpd`
- (опционально) сохранение правил: `iptables-persistent`

В примере ниже используются подсети:

- OpenVPN: `10.8.0.0/24`
- PPTP: `10.9.0.0/24`

Замените внешний интерфейс `eth0` на ваш реальный (например, `ens3`).

В облаке также откройте входящие порты/протоколы в Security Group:

- OpenVPN: `1194/udp`
- PPTP: `1723/tcp` и `GRE (protocol 47)`

Включите IP-forwarding:

- В `/etc/sysctl.conf` установите: `net.ipv4.ip_forward=1`
- Примените: `sysctl -p`

## 2) OpenVPN

### 2.1 Генерация PKI

Пример пути для easy-rsa:

- Рабочая директория: `/etc/openvpn/easy-rsa`
- Итоговые файлы сервера: `/etc/openvpn/server/`

Типичный порядок (коротко):

- `make-cadir /etc/openvpn/easy-rsa`
- `cd /etc/openvpn/easy-rsa`
- `./easyrsa init-pki`
- `./easyrsa build-ca`
- `./easyrsa gen-req server nopass`
- `./easyrsa sign-req server server`
- `./easyrsa gen-dh`
- `openvpn --genkey --secret ta.key`

Скопируйте в `/etc/openvpn/server/`:

- `pki/ca.crt`
- `pki/issued/server.crt`
- `pki/private/server.key`
- `pki/dh.pem`
- `ta.key`

### 2.2 Конфиг сервера

Создайте `/etc/openvpn/server/server.conf`:

```
port 1194
proto udp
dev tun

ca /etc/openvpn/server/ca.crt
cert /etc/openvpn/server/server.crt
key /etc/openvpn/server/server.key
dh /etc/openvpn/server/dh.pem
tls-crypt /etc/openvpn/server/ta.key

topology subnet
server 10.8.0.0 255.255.255.0

push "redirect-gateway def1 bypass-dhcp"
push "dhcp-option DNS 1.1.1.1"
push "dhcp-option DNS 8.8.8.8"

user nobody
group nogroup
persist-key
persist-tun
keepalive 10 120
cipher AES-256-GCM
auth SHA256
explicit-exit-notify 1
```

Запуск:

- `systemctl enable --now openvpn-server@server`

### 2.3 Клиентский профиль

Для клиента нужны:

- `ca.crt`
- `ta.key`
- клиентский `client.crt` и `client.key`

Соберите `client.ovpn` и перенесите на клиент. Пример минимального фрагмента:

```
client
dev tun
proto udp
remote YOUR_PUBLIC_IP 1194
resolv-retry infinite
nobind
persist-key
persist-tun
remote-cert-tls server
cipher AES-256-GCM
auth SHA256
key-direction 1
```

## 3) PPTP (pptpd)

### 3.1 Настройка pptpd

`/etc/pptpd.conf`:

```
localip 10.9.0.1
remoteip 10.9.0.100-10.9.0.200
```

`/etc/ppp/chap-secrets`:

```
username  pptpd  STRONG_PASSWORD  *
```

`/etc/ppp/pptpd-options` (минимально):

```
require-mschap-v2
mppe required,stateless
ms-dns 1.1.1.1
ms-dns 8.8.8.8
```

Запуск:

- `systemctl enable --now pptpd`

## 4) NAT и фаервол

Пример правил iptables (замените `eth0`):

- `iptables -t nat -A POSTROUTING -s 10.8.0.0/24 -o eth0 -j MASQUERADE`
- `iptables -t nat -A POSTROUTING -s 10.9.0.0/24 -o eth0 -j MASQUERADE`
- `iptables -A FORWARD -s 10.8.0.0/24 -j ACCEPT`
- `iptables -A FORWARD -s 10.9.0.0/24 -j ACCEPT`

Если хотите сохранить правила:

- `apt install iptables-persistent`
- `netfilter-persistent save`

Для UFW дополнительно нужно разрешить:

- `1194/udp`
- `1723/tcp`
- `proto gre`

## 5) Проверка

- `systemctl status openvpn-server@server`
- `systemctl status pptpd`
- `journalctl -u openvpn-server@server -b`
- `journalctl -u pptpd -b`

## 6) Замечания по безопасности

- PPTP уязвим. Если возможно, используйте только OpenVPN или WireGuard.
- Используйте длинные пароли для PPTP и ограничьте доступ фаерволом.