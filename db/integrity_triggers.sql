CREATE FUNCTION check_order_integrity()
RETURNS TRIGGER AS $$
DECLARE
    v_address_project_id INTEGER;
    v_address_ticker_id INTEGER;
    v_rate_ticker_id INTEGER;
BEGIN
    SELECT
        ck.project_id,
        ck.ticker_id
    INTO
        v_address_project_id,
        v_address_ticker_id
    FROM addresses a
    JOIN crypto_keys ck ON ck.id = a.key_id
    WHERE a.id = NEW.addr_id;

    SELECT ticker_id
    INTO v_rate_ticker_id
    FROM currency_rates
    WHERE id = NEW.currency_rate_id;

    IF v_address_project_id IS DISTINCT FROM NEW.project_id THEN
        RAISE EXCEPTION 'Address belongs to another project';
    END IF;

    IF v_address_ticker_id IS DISTINCT FROM v_rate_ticker_id THEN
        RAISE EXCEPTION 'Address ticker and currency rate ticker mismatch';
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_check_order_integrity
BEFORE INSERT OR UPDATE ON orders
FOR EACH ROW
EXECUTE FUNCTION check_order_integrity();

CREATE OR REPLACE FUNCTION check_ledger_address_integrity()
RETURNS TRIGGER AS $$
DECLARE
    v_order_addr_id INTEGER;
    v_tx_addr_id    INTEGER;
BEGIN
    -- Получаем адрес заказа
    SELECT addr_id
    INTO v_order_addr_id
    FROM orders
    WHERE id = NEW.order_id;

    -- Получаем адрес транзакции
    IF NEW.tx_id IS NOT NULL THEN
        SELECT addr_id
        INTO v_tx_addr_id
        FROM transactions
        WHERE id = NEW.tx_id;
    END IF;

    -- Проверяем соответствие адресов
    IF NEW.tx_id IS NOT NULL
       AND v_order_addr_id IS DISTINCT FROM v_tx_addr_id
    THEN
        RAISE EXCEPTION
            'Ledger integrity violation: order_id % has address %, but transaction_id % has address %',
            NEW.order_id,
            v_order_addr_id,
            NEW.tx_id,
            v_tx_addr_id;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;


CREATE TRIGGER trg_check_ledger_address_integrity
BEFORE INSERT OR UPDATE OF order_id, tx_id
ON ledger
FOR EACH ROW
EXECUTE FUNCTION check_ledger_address_integrity();

CREATE OR REPLACE FUNCTION check_order_suspension()
RETURNS TRIGGER AS $$
DECLARE
    v_key_suspended BOOLEAN;
    v_ticker_suspended BOOLEAN;
BEGIN
    SELECT
        ck.is_suspended,
        COALESCE(pt.is_suspended, true)
    INTO
        v_key_suspended,
        v_ticker_suspended
    FROM addresses a
    JOIN crypto_keys ck
        ON ck.id = a.key_id
    LEFT JOIN projects_tickers pt
        ON pt.project_id = NEW.project_id
       AND pt.ticker_id = ck.ticker_id
    WHERE a.id = NEW.addr_id;

    IF v_key_suspended THEN
        RAISE EXCEPTION
            'Cannot create order: crypto key is suspended (addr_id=%)',
            NEW.addr_id;
    END IF;

    IF v_ticker_suspended THEN
        RAISE EXCEPTION
            'Cannot create order: ticker is suspended or not allowed for project (project_id=%)',
            NEW.project_id;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;


CREATE TRIGGER trg_check_order_suspension
BEFORE INSERT ON orders
FOR EACH ROW
EXECUTE FUNCTION check_order_suspension();

CREATE OR REPLACE FUNCTION prevent_ledger_mutation()
RETURNS TRIGGER AS $$
BEGIN
    RAISE EXCEPTION
        'Ledger is immutable: % operation is not allowed',
        TG_OP;

    RETURN NULL;
END;
$$ LANGUAGE plpgsql;
