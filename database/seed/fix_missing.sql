-- Fix script for tables that had issues during initial seed

-- -----------------------------------------------------------
-- Coupons (200 - with deterministic codes to avoid collisions)
-- -----------------------------------------------------------
INSERT INTO coupons (code, name, description, discount_type, discount_value, min_order_amount, max_discount_amount, usage_limit, usage_per_user, times_used, is_active, starts_at, expires_at)
SELECT
    UPPER(
        (ARRAY['SAVE','DEAL','PROMO','FLASH','WELCOME','VIP','LUCKY','HOT','MEGA','SUPER'])[1 + (n % 10)]
        || LPAD(n::text, 3, '0')
        || (ARRAY['A','B','C','X','Z'])[1 + (n % 5)]
    ),
    'Coupon ' || n,
    'Save on your purchase!',
    (ARRAY['percentage','percentage','fixed_amount','free_shipping'])[1 + floor(random() * 4)::int],
    CASE
        WHEN random() < 0.6 THEN ROUND((5 + random() * 30)::numeric, 0)
        ELSE ROUND((10 + random() * 50)::numeric, 2)
    END,
    ROUND((random() * 100)::numeric, 2),
    CASE WHEN random() < 0.5 THEN ROUND((50 + random() * 200)::numeric, 2) ELSE NULL END,
    CASE WHEN random() < 0.7 THEN floor(random() * 1000 + 50)::int ELSE NULL END,
    CASE WHEN random() < 0.5 THEN 1 ELSE floor(random() * 5 + 1)::int END,
    floor(random() * 200)::int,
    random() < 0.7,
    NOW() - (random() * INTERVAL '180 days'),
    CASE WHEN random() < 0.8 THEN NOW() + (random() * INTERVAL '90 days') ELSE NULL END
FROM generate_series(1, 200) AS n
ON CONFLICT (code) DO NOTHING;

-- -----------------------------------------------------------
-- Coupon rules (~300)
-- -----------------------------------------------------------
INSERT INTO coupon_rules (coupon_id, rule_type, rule_operator, rule_value)
SELECT
    c.id,
    (ARRAY['category','product','brand','min_quantity','first_order'])[1 + floor(random() * 5)::int],
    (ARRAY['in','not_in','eq','gte'])[1 + floor(random() * 4)::int],
    ('{"value": "' || floor(random() * 100 + 1)::text || '"}')::jsonb
FROM (SELECT id FROM coupons ORDER BY random() LIMIT 150) c
CROSS JOIN generate_series(1, 2);

-- -----------------------------------------------------------
-- Coupon usage (~5,000)
-- -----------------------------------------------------------
INSERT INTO coupon_usage (coupon_id, user_id, order_id, discount_applied, used_at)
SELECT
    c.id,
    o.user_id,
    o.id,
    LEAST(c.discount_value, o.discount_total),
    o.placed_at
FROM (SELECT id, discount_value FROM coupons WHERE times_used > 0 ORDER BY random() LIMIT 100) c
CROSS JOIN LATERAL (
    SELECT id, user_id, discount_total, placed_at
    FROM orders
    WHERE discount_total > 0
    ORDER BY random()
    LIMIT 50
) o
LIMIT 5000;

-- -----------------------------------------------------------
-- Refunds (3,000) - ensure amount > 0
-- -----------------------------------------------------------
INSERT INTO refunds (order_id, payment_id, amount, currency, reason, status, processed_at, created_at)
SELECT
    o.id,
    (SELECT id FROM payments WHERE order_id = o.id LIMIT 1),
    GREATEST(ROUND((o.grand_total * (0.5 + random() * 0.5))::numeric, 2), 0.01),
    'USD',
    (ARRAY['Product defective','Wrong item received','Changed mind','Item not as described','Late delivery','Other'])[1 + floor(random() * 6)::int],
    (ARRAY['pending','approved','processed','processed','processed'])[1 + floor(random() * 5)::int],
    o.placed_at + INTERVAL '14 days',
    o.placed_at + INTERVAL '7 days'
FROM orders o
WHERE o.status IN ('refunded','cancelled')
  AND o.grand_total > 0
LIMIT 3000;

-- -----------------------------------------------------------
-- Refund items
-- -----------------------------------------------------------
INSERT INTO refund_items (refund_id, order_item_id, quantity, amount, reason)
SELECT
    r.id,
    oi.id,
    LEAST(oi.quantity, floor(random() * 3 + 1)::int),
    ROUND((oi.unit_price * LEAST(oi.quantity, floor(random() * 3 + 1)::int))::numeric, 2),
    'Returned item'
FROM refunds r
JOIN orders o ON o.id = r.order_id
JOIN LATERAL (SELECT id, quantity, unit_price FROM order_items WHERE order_id = o.id LIMIT 1) oi ON TRUE;

-- -----------------------------------------------------------
-- Campaign recipients (~25,000)
-- -----------------------------------------------------------
INSERT INTO campaign_recipients (campaign_id, user_id, email, status, sent_at, opened_at, clicked_at)
SELECT
    sub.campaign_id,
    sub.user_id,
    sub.email,
    (ARRAY['sent','delivered','delivered','opened','opened','clicked','bounced'])[1 + floor(random() * 7)::int],
    sub.sent_at,
    CASE WHEN random() < 0.4 THEN sub.sent_at + (random() * INTERVAL '48 hours') ELSE NULL END,
    CASE WHEN random() < 0.15 THEN sub.sent_at + (random() * INTERVAL '72 hours') ELSE NULL END
FROM (
    SELECT ec.id AS campaign_id, u.id AS user_id, u.email, ec.sent_at
    FROM (SELECT id, sent_at FROM email_campaigns WHERE status = 'sent' AND sent_at IS NOT NULL) ec
    CROSS JOIN LATERAL (SELECT id, email FROM users ORDER BY random() LIMIT 500) u
    LIMIT 25000
) sub
ON CONFLICT (campaign_id, user_id) DO NOTHING;

-- -----------------------------------------------------------
-- Run ANALYZE to update pg_stat_user_tables
-- -----------------------------------------------------------
ANALYZE;

\echo '--- Updated row counts ---'
SELECT
    schemaname || '.' || relname AS table_name,
    n_live_tup AS row_count
FROM pg_stat_user_tables
WHERE schemaname = 'public'
ORDER BY n_live_tup DESC;
