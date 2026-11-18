-- ============================================================================
-- Вспомогательные PL/pgSQL функции
-- ============================================================================

-- 1. Агрегация успешных платежей по тикерам для проекта (для админки)
CREATE OR REPLACE FUNCTION get_project_ticker_volume(
    p_project_id BIGINT
) RETURNS TABLE (
    ticker_short_name VARCHAR,
    total_volume NUMERIC,
    paid_orders_count BIGINT
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        t.short_name,
        COALESCE(SUM(tx.amount_in_ticker), 0),
        COUNT(DISTINCT l.order_id)
    FROM ledger l
    JOIN orders o ON o.id = l.order_id
    JOIN transactions tx ON tx.id = l.tx_id
    JOIN addresses a ON a.id = o.addr_id
    JOIN crypto_keys ck ON ck.id = a.key_id
    JOIN tickers t ON t.id = ck.ticker_id
    WHERE o.project_id = p_project_id
      AND l.event_type = 'order_paid'
    GROUP BY t.short_name;
END;
$$ LANGUAGE plpgsql STABLE;

-- 2. Получение списка активных вебхуков для отправки уведомлений
CREATE OR REPLACE FUNCTION get_active_webhooks(
    p_project_id BIGINT, 
    p_event ledger_event_type
) RETURNS TABLE (
    webhook_url VARCHAR
) AS $$
BEGIN
    RETURN QUERY
    SELECT ws.url
    FROM webhooks_settings ws
    WHERE ws.project_id = p_project_id 
      AND ws.event = p_event 
      AND ws.enabled = TRUE;
END;
$$ LANGUAGE plpgsql STABLE;