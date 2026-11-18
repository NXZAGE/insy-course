-- PostgreSQL does not automatically index the referencing side of foreign keys.
CREATE INDEX idx_projects_corp_client_id ON projects(corp_client_id);
CREATE INDEX idx_projects_tickers_ticker_id ON projects_tickers(ticker_id);
CREATE INDEX idx_api_certs_project_id ON api_certs(project_id);
CREATE INDEX idx_webhooks_settings_project_id ON webhooks_settings(project_id);
CREATE INDEX idx_crypto_keys_project_id ON crypto_keys(project_id);
CREATE INDEX idx_crypto_keys_ticker_id ON crypto_keys(ticker_id);
CREATE INDEX idx_orders_project_id ON orders(project_id);
CREATE INDEX idx_orders_client_id ON orders(client_id);
CREATE INDEX idx_orders_currency_rate_id ON orders(currency_rate_id);
CREATE INDEX idx_transactions_addr_id ON transactions(addr_id);
CREATE INDEX idx_ledger_tx_id ON ledger(tx_id);
CREATE INDEX idx_addresses_key_id ON addresses(key_id);

CREATE INDEX idx_ledger_order_timeline 
    ON ledger (order_id, occurred_at);

CREATE INDEX idx_currency_rates_latest
    ON currency_rates(ticker_id, pull_time DESC);

CREATE INDEX idx_transactions_hash 
    ON transactions USING HASH (hash);
