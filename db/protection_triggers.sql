CREATE TRIGGER trg_ledger_immutable
BEFORE UPDATE OR DELETE ON ledger
FOR EACH ROW
EXECUTE FUNCTION prevent_ledger_mutation();

CREATE OR REPLACE FUNCTION protect_transaction_fields()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.hash IS DISTINCT FROM OLD.hash THEN
        RAISE EXCEPTION 'Transaction hash cannot be changed';
    END IF;

    IF NEW.addr_id IS DISTINCT FROM OLD.addr_id THEN
        RAISE EXCEPTION 'Transaction address cannot be changed';
    END IF;

    IF NEW.amount_in_ticker IS DISTINCT FROM OLD.amount_in_ticker THEN
        RAISE EXCEPTION 'Transaction amount cannot be changed';
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;


CREATE TRIGGER trg_protect_transaction_fields
BEFORE UPDATE ON transactions
FOR EACH ROW
EXECUTE FUNCTION protect_transaction_fields();

CREATE OR REPLACE FUNCTION prevent_currency_rate_mutation()
RETURNS TRIGGER AS $$
BEGIN
    RAISE EXCEPTION
        'Currency rates are immutable: % operation is not allowed',
        TG_OP;

    RETURN NULL;
END;
$$ LANGUAGE plpgsql;


CREATE TRIGGER trg_currency_rates_immutable
BEFORE UPDATE OR DELETE ON currency_rates
FOR EACH ROW
EXECUTE FUNCTION prevent_currency_rate_mutation();

CREATE OR REPLACE FUNCTION protect_order_fields()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.addr_id IS DISTINCT FROM OLD.addr_id THEN
        RAISE EXCEPTION 'Order address cannot be changed';
    END IF;

    IF NEW.currency_rate_id IS DISTINCT FROM OLD.currency_rate_id THEN
        RAISE EXCEPTION 'Order currency rate cannot be changed';
    END IF;

    IF NEW.amount IS DISTINCT FROM OLD.amount THEN
        RAISE EXCEPTION 'Order amount cannot be changed';
    END IF;

    IF NEW.project_id IS DISTINCT FROM OLD.project_id THEN
        RAISE EXCEPTION 'Order project cannot be changed';
    END IF;

    IF NEW.client_id IS DISTINCT FROM OLD.client_id THEN
        RAISE EXCEPTION 'Order client cannot be changed';
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;


CREATE TRIGGER trg_protect_order_fields
BEFORE UPDATE ON orders
FOR EACH ROW
EXECUTE FUNCTION protect_order_fields();