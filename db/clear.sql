BEGIN;

-- Отключаем все триггеры на всех таблицах (включая те, что блокируют DELETE)
ALTER TABLE ledger DISABLE TRIGGER ALL;
ALTER TABLE currency_rates DISABLE TRIGGER ALL;
ALTER TABLE orders DISABLE TRIGGER ALL;
ALTER TABLE transactions DISABLE TRIGGER ALL;
ALTER TABLE addresses DISABLE TRIGGER ALL;
ALTER TABLE crypto_keys DISABLE TRIGGER ALL;
ALTER TABLE webhooks_settings DISABLE TRIGGER ALL;
ALTER TABLE api_certs DISABLE TRIGGER ALL;
ALTER TABLE projects_tickers DISABLE TRIGGER ALL;
ALTER TABLE projects DISABLE TRIGGER ALL;
ALTER TABLE tickers DISABLE TRIGGER ALL;
ALTER TABLE clients DISABLE TRIGGER ALL;
ALTER TABLE corporate_client_totp DISABLE TRIGGER ALL;
ALTER TABLE corporate_clients DISABLE TRIGGER ALL;
ALTER TABLE currency_rate_thresholds DISABLE TRIGGER ALL;

-- Очищаем все таблицы с каскадным удалением и сбросом счетчиков IDENTITY
TRUNCATE TABLE
    ledger,
    transactions,
    orders,
    addresses,
    crypto_keys,
    webhooks_settings,
    api_certs,
    projects_tickers,
    projects,
    tickers,
    clients,
    corporate_client_totp,
    corporate_clients,
    currency_rate_thresholds,
    currency_rates
RESTART IDENTITY
CASCADE;

-- Включаем все триггеры обратно
ALTER TABLE ledger ENABLE TRIGGER ALL;
ALTER TABLE currency_rates ENABLE TRIGGER ALL;
ALTER TABLE orders ENABLE TRIGGER ALL;
ALTER TABLE transactions ENABLE TRIGGER ALL;
ALTER TABLE addresses ENABLE TRIGGER ALL;
ALTER TABLE crypto_keys ENABLE TRIGGER ALL;
ALTER TABLE webhooks_settings ENABLE TRIGGER ALL;
ALTER TABLE api_certs ENABLE TRIGGER ALL;
ALTER TABLE projects_tickers ENABLE TRIGGER ALL;
ALTER TABLE projects ENABLE TRIGGER ALL;
ALTER TABLE tickers ENABLE TRIGGER ALL;
ALTER TABLE clients ENABLE TRIGGER ALL;
ALTER TABLE corporate_client_totp ENABLE TRIGGER ALL;
ALTER TABLE corporate_clients ENABLE TRIGGER ALL;
ALTER TABLE currency_rate_thresholds ENABLE TRIGGER ALL;

COMMIT;