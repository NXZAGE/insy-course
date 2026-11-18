CREATE TYPE threshold_type AS ENUM ('min', 'max');

-- Events used by both the immutable ledger and webhook subscriptions.
CREATE TYPE ledger_event_type AS ENUM (
    'order_created',
    'payment_detected',
    'payment_confirmed',
    'order_expired',
    'order_underpaid',
    'order_paid',
    'order_overpaid'
);

CREATE TABLE corporate_clients (
    id            BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    login         VARCHAR(30)  UNIQUE NOT NULL,
    email         VARCHAR(50)  UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL
);

-- TOTP secrets must be encrypted by the application/KMS before storage.
-- Keeping them separate allows tighter access controls than the main account row.
CREATE TABLE corporate_client_totp (
    corporate_client_id BIGINT PRIMARY KEY
        REFERENCES corporate_clients(id) ON DELETE CASCADE,
    secret_ciphertext   BYTEA NOT NULL,
    created_at           TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    verified_at          TIMESTAMPTZ
);

CREATE TABLE clients (
    id            BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    email         VARCHAR(50) UNIQUE NOT NULL,
    password_hash VARCHAR(255)
);

CREATE TABLE tickers (
    id         BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    full_name  VARCHAR(30) UNIQUE NOT NULL,
    short_name VARCHAR(10) UNIQUE NOT NULL,
    accuracy   INTEGER NOT NULL,
    CONSTRAINT ticker_accuracy_range CHECK (accuracy BETWEEN 0 AND 255)
);

CREATE TABLE projects (
    id             BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name           VARCHAR(30) NOT NULL,
    corp_client_id BIGINT NOT NULL
        REFERENCES corporate_clients(id) ON DELETE RESTRICT,
    site_address   TEXT NOT NULL,
    UNIQUE (name, corp_client_id)
);

CREATE TABLE projects_tickers (
    id            BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    project_id    BIGINT NOT NULL REFERENCES projects(id) ON DELETE RESTRICT,
    ticker_id     BIGINT NOT NULL REFERENCES tickers(id) ON DELETE RESTRICT,
    is_suspended  BOOLEAN NOT NULL DEFAULT FALSE,
    UNIQUE (project_id, ticker_id)
);

CREATE TABLE api_certs (
    id         BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name       VARCHAR(30) NOT NULL,
    project_id BIGINT NOT NULL REFERENCES projects(id) ON DELETE RESTRICT,
    cert       TEXT NOT NULL,
    UNIQUE (name, project_id)
);

CREATE TABLE webhooks_settings (
    id         BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    project_id BIGINT NOT NULL REFERENCES projects(id) ON DELETE RESTRICT,
    event      ledger_event_type NOT NULL,
    url        VARCHAR(255) NOT NULL,
    enabled    BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE crypto_keys (
    id           BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name         VARCHAR(30) NOT NULL,
    project_id   BIGINT NOT NULL REFERENCES projects(id) ON DELETE RESTRICT,
    xpub_key     VARCHAR(255) UNIQUE NOT NULL,
    ticker_id    BIGINT NOT NULL REFERENCES tickers(id) ON DELETE RESTRICT,
    is_suspended BOOLEAN NOT NULL DEFAULT FALSE,
    UNIQUE (name, project_id)
);

CREATE TABLE addresses (
    id            BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    address       VARCHAR(255) UNIQUE NOT NULL,
    key_id        BIGINT NOT NULL REFERENCES crypto_keys(id) ON DELETE RESTRICT,
    path_position INTEGER NOT NULL,
    UNIQUE (key_id, path_position),
    CONSTRAINT address_path_position_nonnegative CHECK (path_position >= 0)
);

CREATE TABLE currency_rate_thresholds (
    id          BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    project_id  BIGINT NOT NULL REFERENCES projects(id) ON DELETE RESTRICT,
    ticker_id   BIGINT NOT NULL REFERENCES tickers(id) ON DELETE RESTRICT,
    type        threshold_type NOT NULL,
    rate_dollar NUMERIC(38, 18) NOT NULL,
    set_at      TIMESTAMPTZ NOT NULL
);

CREATE TABLE currency_rates (
    id          BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    ticker_id   BIGINT NOT NULL REFERENCES tickers(id) ON DELETE RESTRICT,
    rate_dollar NUMERIC(38, 18) NOT NULL,
    pull_time   TIMESTAMPTZ NOT NULL,
    UNIQUE (ticker_id, pull_time),
    CONSTRAINT rate_positive CHECK (rate_dollar > 0)
);

CREATE TABLE orders (
    id               BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    project_id       BIGINT NOT NULL REFERENCES projects(id) ON DELETE RESTRICT,
    addr_id          BIGINT UNIQUE NOT NULL REFERENCES addresses(id) ON DELETE RESTRICT,
    client_id        BIGINT NOT NULL REFERENCES clients(id) ON DELETE RESTRICT,
    currency_rate_id BIGINT NOT NULL REFERENCES currency_rates(id) ON DELETE RESTRICT,
    amount           NUMERIC(38, 18) NOT NULL,
    expires_at       TIMESTAMPTZ NOT NULL,
    CONSTRAINT order_amount_positive CHECK (amount > 0)
);

CREATE TABLE transactions (
    id               BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    addr_id          BIGINT NOT NULL REFERENCES addresses(id) ON DELETE RESTRICT,
    hash             VARCHAR(255) NOT NULL,
    amount_in_ticker NUMERIC(38, 18) NOT NULL,
    confirmations    INTEGER NOT NULL DEFAULT 0,
    CONSTRAINT transaction_amount_positive CHECK (amount_in_ticker > 0),
    CONSTRAINT transaction_confirmations_nonnegative CHECK (confirmations >= 0),
    -- One on-chain transaction may pay several deposit addresses (multiple outputs).
    UNIQUE (addr_id, hash)
);

CREATE TABLE ledger (
    id         BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    order_id   BIGINT NOT NULL REFERENCES orders(id) ON DELETE RESTRICT,
    event_type ledger_event_type NOT NULL,
    occurred_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    tx_id      BIGINT REFERENCES transactions(id) ON DELETE RESTRICT,
    details    VARCHAR(255) NOT NULL
);