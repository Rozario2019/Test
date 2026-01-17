# OpenVPN Pentester

Комплексный инструментарий для тестирования безопасности OpenVPN.

⚠️ **ВНИМАНИЕ**: Этот инструмент предназначен ТОЛЬКО для авторизованного тестирования на проникновение. Несанкционированное использование является незаконным.

## Возможности

### 🔍 Сканирование портов (Scanner)
- Обнаружение OpenVPN сервисов на целевых хостах
- Поддержка UDP и TCP протоколов
- Многопоточное сканирование
- Определение версии OpenVPN

### 📋 Анализ конфигурации (Config Analyzer)
- Проверка безопасности .ovpn файлов
- Обнаружение слабых шифров и алгоритмов
- Проверка TLS настроек
- Анализ сертификатов и ключей
- Рекомендации по устранению проблем

### 🔓 Проверка уязвимостей (Vulnerability Checker)
- Проверка известных CVE
- Тестирование на DoS уязвимости
- Проверка защиты от брутфорса
- Анализ TLS конфигурации

### 🔐 Брутфорс (Brute Force)
- Тестирование паролей для авторизации
- Встроенные и пользовательские словари
- Многопоточная проверка
- Генерация вариаций паролей

## Установка

```bash
# Клонирование репозитория
git clone https://github.com/example/ovpn-pentester.git
cd ovpn-pentester

# Установка
pip install -e .

# Или запуск напрямую
python -m ovpn_pentester.cli
```

## Использование

### Сканирование хоста

```bash
# Базовое сканирование
ovpn-pentester scan -t 192.168.1.1

# Сканирование определенных портов
ovpn-pentester scan -t 192.168.1.1 -p 1194,443,8080

# Только UDP
ovpn-pentester scan -t 192.168.1.1 --udp

# Только TCP
ovpn-pentester scan -t 192.168.1.1 --tcp
```

### Анализ конфигурации

```bash
# Анализ клиентского конфига
ovpn-pentester analyze -c client.ovpn

# Сохранить отчет в файл
ovpn-pentester analyze -c server.conf -o report.txt
```

### Проверка уязвимостей

```bash
# Проверка UDP сервера
ovpn-pentester vulncheck -t 192.168.1.1 -p 1194 --protocol UDP

# Проверка TCP сервера
ovpn-pentester vulncheck -t 192.168.1.1 -p 443 --protocol TCP
```

### Полный аудит

```bash
# Полный аудит хоста
ovpn-pentester audit -t 192.168.1.1

# С анализом конфигурации
ovpn-pentester audit -t 192.168.1.1 -c server.conf
```

### Брутфорс (только с авторизацией!)

```bash
# С встроенным словарем
ovpn-pentester bruteforce -c client.ovpn --wordlist-level basic

# С пользовательскими файлами
ovpn-pentester bruteforce -c client.ovpn \
    --users-file users.txt \
    --pass-file passwords.txt

# Пропустить подтверждение (для автоматизации)
ovpn-pentester bruteforce -c client.ovpn -y --wordlist-level medium
```

## Использование как библиотеки

```python
from ovpn_pentester import (
    OpenVPNScanner,
    ConfigAnalyzer, 
    VulnerabilityChecker,
    OpenVPNBruteforcer
)

# Сканирование
scanner = OpenVPNScanner(timeout=3.0)
results = scanner.scan_host("192.168.1.1", ports=[1194, 443])
for r in results:
    if r.is_openvpn:
        print(f"Found OpenVPN at {r.host}:{r.port}/{r.protocol}")

# Анализ конфигурации
analyzer = ConfigAnalyzer()
result = analyzer.analyze_file("client.ovpn")
print(f"Critical issues: {result.critical_count}")
print(f"High issues: {result.high_count}")

# Проверка уязвимостей
checker = VulnerabilityChecker()
result = checker.run_all_checks("192.168.1.1", 1194, "UDP")
for vuln in result.vulnerabilities:
    print(f"[{vuln.severity.value}] {vuln.name}")
```

## Проверяемые уязвимости

| CVE | Название | Критичность |
|-----|----------|-------------|
| CVE-2022-0547 | Authentication Bypass via deferred auth | CRITICAL |
| CVE-2020-15078 | Authentication Bypass | CRITICAL |
| CVE-2017-12166 | Buffer Overflow in key-method | CRITICAL |
| CVE-2020-11810 | DoS via Packet Flood | HIGH |
| CVE-2018-9336 | Buffer Overflow | HIGH |
| CVE-2017-7520 | Memory Exhaustion | HIGH |
| CVE-2014-8104 | Denial of Service | HIGH |
| CVE-2017-7521 | Post-authentication DoS | MEDIUM |

## Анализируемые параметры конфигурации

- **Шифрование**: cipher, ncp-ciphers, auth
- **TLS**: tls-version-min, tls-cipher, tls-auth, tls-crypt
- **Сертификаты**: ca, cert, key, remote-cert-tls, verify-x509-name
- **Безопасность**: script-security, auth-nocache, persist-key
- **Сервер**: duplicate-cn, client-to-client, max-clients

## Требования

- Python 3.8+
- OpenVPN (для брутфорс-модуля)
- Сетевой доступ к целевым хостам

## Опциональные зависимости

```bash
pip install cryptography pyOpenSSL  # Для расширенного анализа сертификатов
```

## Структура проекта

```
ovpn_pentester/
├── __init__.py         # Инициализация пакета
├── cli.py              # Командный интерфейс
├── scanner.py          # Сканер портов
├── config_analyzer.py  # Анализатор конфигурации
├── vuln_checker.py     # Проверка уязвимостей
├── bruteforce.py       # Модуль брутфорса
└── requirements.txt    # Зависимости
```

## Лицензия

MIT License

## Отказ от ответственности

Этот инструмент предоставляется "как есть" для образовательных целей и авторизованного тестирования безопасности. Авторы не несут ответственности за неправомерное использование данного программного обеспечения. Всегда получайте письменное разрешение перед тестированием систем, которые вам не принадлежат.
