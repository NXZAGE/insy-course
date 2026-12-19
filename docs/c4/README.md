# CryptoPaymentGateway · C4

Покупатель переводит криптовалюту напрямую продавцу. CryptoPaymentGateway показывает реквизиты заказа, отслеживает платёж и сообщает приложению продавца о смене статуса.

## 1. System Context

[![Покупатель, продавец и внешние системы](./context.svg)](./context.svg)

## 2. Container

[![Два Angular-приложения, Spring Boot, PostgreSQL и Redis](./container.svg)](./container.svg)

## Как открыть схему с сохранённой раскладкой

В [Structurizr Playground](https://playground.structurizr.com/) нажмите значок загрузки файла над редактором, выберите [workspace.json](./workspace.json) и нажмите ▶. В списке справа выберите `PaymentContext` или `PaymentContainers`. Файл JSON содержит исходный DSL и координаты. При использовании публичной песочницы модель отправляется на её сервер.

Для локальной работы выполните из корня репозитория в Bash или WSL.

```bash
docker run --rm -p 127.0.0.1:8080:8080 \
  -v "$PWD/docs/architecture:/usr/local/structurizr" \
  structurizr/structurizr local
```

Откройте [Structurizr Local](http://localhost:8080) и перейдите в **Diagrams**.

## Как обновить схемы

1. Правьте архитектуру в [workspace.dsl](./workspace.dsl), затем обновите страницу Structurizr Local. Сохраните ключи представлений `PaymentContext` и `PaymentContainers`.
2. В Context действует автоматическая раскладка. Для Container откройте редактор кнопкой с карандашом, при необходимости переместите блоки и сохраните схему. Structurizr Local записывает модель и раскладку в [workspace.json](./workspace.json). Оставляйте оба файла в одной папке.
3. Экспортируйте изменённые представления в SVG и замените `context.svg` или `container.svg`. Проверьте превью и включите обновлённые исходники и изображения в один коммит.

[Документация Structurizr Local](https://docs.structurizr.com/local/workflow)
