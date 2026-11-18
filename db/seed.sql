-- Начинаем транзакцию для атомарности (все вставится или ничего)
BEGIN;

-- ============================================================================
-- 1. Корпоративные клиенты и их TOTP
-- ============================================================================
INSERT INTO corporate_clients (login, email, password_hash) VALUES
('corp_alpha', 'admin@alpha-shop.com', 'argon2id_hash_alpha_123'),
('corp_beta',  'admin@beta-services.com', 'argon2id_hash_beta_456');

INSERT INTO corporate_client_totp (corporate_client_id, secret_ciphertext, created_at, verified_at) VALUES
(1, '\x0102030405060708090a0b0c0d0e0f10', NOW() - INTERVAL '10 days', NOW() - INTERVAL '9 days'),
(2, '\x100f0e0d0c0b0a090807060504030201', NOW() - INTERVAL '5 days', NULL); -- Еще не подтвержден

-- ============================================================================
-- 2. Обычные клиенты
-- ============================================================================
INSERT INTO clients (email, password_hash) VALUES
('user1@example.com', 'bcrypt_hash_user1'),
('user2@example.com', 'bcrypt_hash_user2'),
('user3@example.com', 'bcrypt_hash_user3');

-- ============================================================================
-- 3. Тикеры
-- ============================================================================
INSERT INTO tickers (full_name, short_name, accuracy) VALUES
('Bitcoin', 'BTC', 8),
('Ethereum', 'ETH', 18);

-- ============================================================================
-- 4. Проекты
-- ============================================================================
INSERT INTO projects (name, corp_client_id, site_address) VALUES
('Alpha Shop', 1, 'https://shop.alpha.com'),
('Beta Services', 2, 'https://services.beta.com');

-- ============================================================================
-- 5. Связь проектов и тикеров
-- ============================================================================
INSERT INTO projects_tickers (project_id, ticker_id, is_suspended) VALUES
(1, 1, FALSE), -- Alpha Shop принимает BTC
(1, 2, FALSE), -- Alpha Shop принимает ETH
(2, 1, FALSE); -- Beta Services принимает BTC

-- ============================================================================
-- 6. Криптографические ключи (XPUB)
-- ============================================================================
INSERT INTO crypto_keys (name, project_id, xpub_key, ticker_id, is_suspended) VALUES
('Alpha BTC Main Key', 1, 'xpub661MyMwAqRbcFtXgS5sYJABqqG9YLmC4Q1Rdap9gSE8NqtwybGhePY2gZ29ESFjqJoCu1Rupje8YtGqsefD265TMg7usUDFdp6W1EGMcet8', 1, FALSE),
('Alpha ETH Main Key', 1, 'xpub661MyMwAqRbcFW31DE6x...ETH_EXAMPLE...', 2, FALSE),
('Beta BTC Main Key',  2, 'xpub661MyMwAqRbcG9YLmC4Q1R...BETA_EXAMPLE...', 1, FALSE);

-- ============================================================================
-- 7. Адреса для депозитов (сгенерированные из ключей)
-- ============================================================================
INSERT INTO addresses (address, key_id, path_position) VALUES
('bc1qalpha000000000000000000000000000000000', 1, 0),
('bc1qalpha111111111111111111111111111111111', 1, 1),
('0xAlphaEthAddress000000000000000000000000', 2, 0),
('bc1qbeta0000000000000000000000000000000000',  3, 0);

-- ============================================================================
-- 8. Курсы валют
-- ============================================================================
INSERT INTO currency_rates (ticker_id, rate_dollar, pull_time) VALUES
(1, 60000.00, NOW() - INTERVAL '10 minutes'), -- BTC курс для Alpha
(2, 3000.00,  NOW() - INTERVAL '10 minutes'), -- ETH курс для Alpha
(1, 60100.00, NOW() - INTERVAL '5 minutes');  -- BTC курс для Beta (чуть позже)

-- ============================================================================
-- 9. Заказы (Orders)
-- Внимание: Триггер check_order_integrity проверит, что addr_id и currency_rate_id 
-- принадлежат одному project_id и имеют одинаковый ticker_id.
-- ============================================================================
INSERT INTO orders (project_id, addr_id, client_id, currency_rate_id, amount, expires_at) VALUES
-- Заказ 1: Alpha Shop, BTC, клиент 1, адрес 1, курс 1
(1, 1, 1, 1, 0.05, NOW() + INTERVAL '1 hour'),
-- Заказ 2: Alpha Shop, ETH, клиент 2, адрес 3, курс 2
(1, 3, 2, 2, 1.50, NOW() + INTERVAL '1 hour'),
-- Заказ 3: Beta Services, BTC, клиент 3, адрес 4, курс 3
(2, 4, 3, 3, 0.10, NOW() + INTERVAL '1 hour');

-- ============================================================================
-- Transactions
-- ============================================================================
INSERT INTO transactions (addr_id, hash, amount_in_ticker, confirmations) VALUES
(1, 'a1b2c3d4e5f6g7h8i9j0k1l2m3n4o5p6q7r8s9t0u1v2w3x4y5z6', 0.05, 3), -- Полная оплата Заказа 1
(3, '0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef', 1.50, 12), -- Полная оплата Заказа 2
(4, 'f9e8d7c6b5a4938271605f4e3d2c1b0a9f8e7d6c5b4a39281706f5e4d3c2b1a0', 0.02, 1);  -- Частичная оплата Заказа 3

-- ============================================================================
-- Ledger
-- ============================================================================
INSERT INTO ledger (order_id, event_type, occurred_at, tx_id, details) VALUES
-- События по Заказу 1 (Успешно оплачен)
(1, 'order_created',    NOW() - INTERVAL '50 minutes', NULL, 'Order created for 0.05 BTC'),
(1, 'payment_detected', NOW() - INTERVAL '40 minutes', 1,    'Payment of 0.05 BTC detected on-chain'),
(1, 'payment_confirmed',NOW() - INTERVAL '30 minutes', 1,    'Payment confirmed (3 confirmations)'),
(1, 'order_paid',       NOW() - INTERVAL '30 minutes', 1,    'Order fully paid and completed'),

-- События по Заказу 2 (Успешно оплачен)
(2, 'order_created',    NOW() - INTERVAL '20 minutes', NULL, 'Order created for 1.50 ETH'),
(2, 'payment_detected', NOW() - INTERVAL '15 minutes', 2,    'Payment of 1.50 ETH detected on-chain'),
(2, 'order_paid',       NOW() - INTERVAL '15 minutes', 2,    'Order fully paid and completed'),

-- События по Заказу 3 (Частичная оплата, ожидание)
(3, 'order_created',    NOW() - INTERVAL '10 minutes', NULL, 'Order created for 0.10 BTC'),
(3, 'payment_detected', NOW() - INTERVAL '5 minutes',  3,    'Partial payment of 0.02 BTC detected'),
(3, 'order_underpaid',  NOW() - INTERVAL '5 minutes',  3,    'Order underpaid, awaiting remaining 0.08 BTC');

-- ============================================================================
-- 12. Дополнительные настройки (Webhooks, API Certs, Thresholds)
-- ============================================================================
INSERT INTO webhooks_settings (project_id, event, url, enabled) VALUES
(1, 'order_created', 'https://shop.alpha.com/api/webhooks/order_created', TRUE),
(1, 'order_paid', 'https://shop.alpha.com/api/webhooks/order_paid', TRUE),
(2, 'payment_detected', 'https://services.beta.com/api/webhooks/payment', TRUE);

INSERT INTO api_certs (name, project_id, cert) VALUES
('Alpha Shop Main Cert', 1, '-----BEGIN CERTIFICATE-----\nMIIBkTCB+wIJAKHBfpegPjMCMA0GCSqGSIb3DQEBCwUAMBExDzANBgNVBAMMBnRl\nc3RjYTAeFw0yMzAxMDEwMDAwMDBaFw0yNDAxMDEwMDAwMDBaMBExDzANBgNVBAMM\nBnRlc3RjYTBcMA0GCSqGSIb3DQEBAQUAA0sAMEgCQQC5lOqK... (truncated)\n-----END CERTIFICATE-----'),
('Beta Services Main Cert', 2, '-----BEGIN CERTIFICATE-----\nMIIBkTCB+wIJAKHBfpegPjMCMA0GCSqGSIb3DQEBCwUAMBExDzANBgNVBAMMBnRl\nc3RjYTAeFw0yMzAxMDEwMDAwMDBaFw0yNDAxMDEwMDAwMDBaMBExDzANBgNVBAMM\nBnRlc3RjYTBcMA0GCSqGSIb3DQEBAQUAA0sAMEgCQQC5lOqK... (truncated)\n-----END CERTIFICATE-----');

INSERT INTO currency_rate_thresholds (project_id, ticker_id, type, rate_dollar, set_at) VALUES
(1, 1, 'min', 55000.00, NOW() - INTERVAL '1 day'),
(1, 1, 'max', 65000.00, NOW() - INTERVAL '1 day'),
(2, 1, 'min', 58000.00, NOW() - INTERVAL '12 hours');

COMMIT;