-- ============================================================
-- 06_analytics_seed.sql - Analytics & Logs seed data
-- ============================================================
-- Depends on: users, products, orders

-- -----------------------------------------------------------
-- Page views (100,000)
-- -----------------------------------------------------------
INSERT INTO page_views (user_id, session_id, url, referrer, utm_source, utm_medium, utm_campaign, ip_address, user_agent, device_type, country_code, duration_ms, created_at)
SELECT
    CASE WHEN random() < 0.7 THEN (SELECT id FROM users ORDER BY random() LIMIT 1) ELSE NULL END,
    'sess_' || encode(gen_random_bytes(8), 'hex'),
    (ARRAY['/','/products','/products/detail','/cart','/checkout','/account','/orders','/blog','/about','/contact',
           '/categories','/deals','/reviews','/search','/faq','/help','/terms','/privacy','/returns','/shipping'])[1 + floor(random() * 20)::int],
    CASE WHEN random() < 0.6 THEN
        (ARRAY['https://www.google.com','https://www.bing.com','https://www.facebook.com','https://twitter.com',
               'https://www.reddit.com','https://www.youtube.com',NULL,'https://www.instagram.com'])[1 + floor(random() * 8)::int]
    ELSE NULL END,
    CASE WHEN random() < 0.3 THEN
        (ARRAY['google','facebook','twitter','email','direct','referral','organic','paid'])[1 + floor(random() * 8)::int]
    ELSE NULL END,
    CASE WHEN random() < 0.3 THEN
        (ARRAY['cpc','organic','social','email','display','referral','affiliate'])[1 + floor(random() * 7)::int]
    ELSE NULL END,
    CASE WHEN random() < 0.2 THEN
        (ARRAY['summer_sale','black_friday','holiday_2024','new_year','spring_promo','back_to_school','flash_deal'])[1 + floor(random() * 7)::int]
    ELSE NULL END,
    ('10.' || floor(random() * 255)::int || '.' || floor(random() * 255)::int || '.' || floor(random() * 255)::int)::inet,
    (ARRAY[
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/120.0',
        'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 Safari/537.36',
        'Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 Mobile',
        'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 Chrome/120.0 Mobile',
        'Mozilla/5.0 (iPad; CPU OS 17_0 like Mac OS X) AppleWebKit/605.1.15'
    ])[1 + floor(random() * 5)::int],
    (ARRAY['desktop','mobile','tablet'])[1 + floor(random() * 3)::int],
    (ARRAY['US','US','US','GB','CA','DE','FR','JP','AU','BR','IN','KR','MX','ES','IT'])[1 + floor(random() * 15)::int],
    floor(random() * 300000)::int,
    timestamp '2023-01-01' + random() * (timestamp '2025-12-31' - timestamp '2023-01-01')
FROM generate_series(1, 100000);

-- -----------------------------------------------------------
-- Search logs (30,000)
-- -----------------------------------------------------------
INSERT INTO search_logs (user_id, session_id, query, filters, result_count, clicked_product_id, clicked_position, created_at)
SELECT
    CASE WHEN random() < 0.6 THEN (SELECT id FROM users ORDER BY random() LIMIT 1) ELSE NULL END,
    'sess_' || encode(gen_random_bytes(8), 'hex'),
    (ARRAY['laptop','headphones','wireless speaker','gaming mouse','usb cable','phone case','monitor','keyboard',
           'webcam','microphone','desk lamp','chair','backpack','water bottle','charger','tablet','smart watch',
           'earbuds','camera','printer','router','hard drive','ssd','gpu','ram',
           'desk','office chair','mouse pad','cable organizer','screen protector'])[1 + floor(random() * 30)::int],
    CASE WHEN random() < 0.4 THEN ('{"category": "electronics", "price_max": ' || floor(random() * 1000 + 50)::text || '}')::jsonb ELSE '{}'::jsonb END,
    floor(random() * 500)::int,
    CASE WHEN random() < 0.4 THEN (SELECT id FROM products ORDER BY random() LIMIT 1) ELSE NULL END,
    CASE WHEN random() < 0.4 THEN floor(random() * 20 + 1)::int ELSE NULL END,
    timestamp '2023-01-01' + random() * (timestamp '2025-12-31' - timestamp '2023-01-01')
FROM generate_series(1, 30000);

-- -----------------------------------------------------------
-- Product view logs (80,000)
-- -----------------------------------------------------------
INSERT INTO product_view_logs (user_id, product_id, session_id, source, duration_ms, created_at)
SELECT
    CASE WHEN random() < 0.65 THEN (SELECT id FROM users ORDER BY random() LIMIT 1) ELSE NULL END,
    (SELECT id FROM products ORDER BY random() LIMIT 1),
    'sess_' || encode(gen_random_bytes(8), 'hex'),
    (ARRAY['search','category','recommendation','direct','email','social','ad'])[1 + floor(random() * 7)::int],
    floor(random() * 180000)::int,
    timestamp '2023-01-01' + random() * (timestamp '2025-12-31' - timestamp '2023-01-01')
FROM generate_series(1, 80000);

-- -----------------------------------------------------------
-- Audit logs (30,000)
-- -----------------------------------------------------------
INSERT INTO audit_logs (user_id, action, entity_type, entity_id, old_values, new_values, ip_address, created_at)
SELECT
    (SELECT id FROM users ORDER BY random() LIMIT 1),
    (ARRAY['create','update','delete','login','logout','export','import','approve','reject','archive'])[1 + floor(random() * 10)::int],
    (ARRAY['user','product','order','review','coupon','campaign','inventory','setting','role','permission'])[1 + floor(random() * 10)::int],
    uuid_generate_v4(),
    CASE WHEN random() < 0.5 THEN '{"status": "draft"}'::jsonb ELSE NULL END,
    CASE WHEN random() < 0.5 THEN '{"status": "active"}'::jsonb ELSE NULL END,
    ('172.16.' || floor(random() * 255)::int || '.' || floor(random() * 255)::int)::inet,
    timestamp '2023-01-01' + random() * (timestamp '2025-12-31' - timestamp '2023-01-01')
FROM generate_series(1, 30000);

-- -----------------------------------------------------------
-- API request logs (100,000)
-- -----------------------------------------------------------
INSERT INTO api_request_logs (method, path, status_code, response_time_ms, user_id, ip_address, request_body_size, response_body_size, error_message, created_at)
SELECT
    (ARRAY['GET','GET','GET','GET','POST','POST','PUT','PATCH','DELETE'])[1 + floor(random() * 9)::int],
    (ARRAY['/api/v1/products','/api/v1/orders','/api/v1/users','/api/v1/cart','/api/v1/search',
           '/api/v1/reviews','/api/v1/auth/login','/api/v1/auth/register','/api/v1/checkout','/api/v1/payments',
           '/api/v1/shipping','/api/v1/inventory','/api/v1/categories','/api/v1/brands','/api/v1/coupons',
           '/api/v1/notifications','/api/v1/analytics','/api/v1/reports','/api/v1/upload','/api/v1/webhooks'])[1 + floor(random() * 20)::int],
    (ARRAY[200,200,200,200,200,201,204,301,400,401,403,404,404,500,502,503])[1 + floor(random() * 16)::int]::smallint,
    floor(random() * 5000 + 5)::int,
    CASE WHEN random() < 0.7 THEN (SELECT id FROM users ORDER BY random() LIMIT 1) ELSE NULL END,
    ('10.' || floor(random() * 255)::int || '.' || floor(random() * 255)::int || '.' || floor(random() * 255)::int)::inet,
    CASE WHEN random() < 0.5 THEN floor(random() * 10000)::int ELSE NULL END,
    floor(random() * 50000 + 100)::int,
    CASE WHEN random() < 0.05 THEN
        (ARRAY['Internal Server Error','Service Unavailable','Bad Gateway','Request Timeout','Rate Limit Exceeded'])[1 + floor(random() * 5)::int]
    ELSE NULL END,
    timestamp '2023-01-01' + random() * (timestamp '2025-12-31' - timestamp '2023-01-01')
FROM generate_series(1, 100000);

-- -----------------------------------------------------------
-- Error logs (5,000)
-- -----------------------------------------------------------
INSERT INTO error_logs (severity, source, message, stack_trace, context, user_id, resolved, created_at)
SELECT
    (ARRAY['debug','info','warning','error','error','critical'])[1 + floor(random() * 6)::int],
    (ARRAY['api-gateway','payment-service','order-service','user-service','inventory-service',
           'notification-service','search-service','email-service','cache-service','cdn-worker'])[1 + floor(random() * 10)::int],
    (ARRAY['Connection timeout to database','Failed to process payment','Invalid request parameters',
           'Rate limit exceeded for API key','Cache miss on hot key','Email delivery failed',
           'Search index out of sync','File upload exceeded size limit','Authentication token expired',
           'Inventory sync mismatch','Third party API unavailable','Memory threshold exceeded',
           'Disk space warning','SSL certificate expiring soon','Queue backlog detected'])[1 + floor(random() * 15)::int],
    CASE WHEN random() < 0.6 THEN
        E'Error: Something went wrong\n' ||
        '    at processRequest (/app/src/handlers/' || (ARRAY['orders','payments','users','inventory','search'])[1 + floor(random() * 5)::int] || '.js:' || floor(random() * 500 + 1)::text || E')\n' ||
        '    at Router.handle (/app/node_modules/express/router.js:' || floor(random() * 300 + 1)::text || ')'
    ELSE NULL END,
    ('{"request_id": "' || uuid_generate_v4()::text || '", "environment": "production"}')::jsonb,
    CASE WHEN random() < 0.5 THEN (SELECT id FROM users ORDER BY random() LIMIT 1) ELSE NULL END,
    random() < 0.4,
    timestamp '2023-01-01' + random() * (timestamp '2025-12-31' - timestamp '2023-01-01')
FROM generate_series(1, 5000);

-- -----------------------------------------------------------
-- Report: daily sales (1096 days: 2023-01-01 to 2025-12-31)
-- -----------------------------------------------------------
INSERT INTO report_daily_sales (report_date, total_orders, total_revenue, total_items_sold, avg_order_value, new_customers, returning_customers, refund_count, refund_amount, currency)
SELECT
    d::date,
    floor(30 + random() * 100)::int,
    ROUND((5000 + random() * 50000)::numeric, 2),
    floor(100 + random() * 500)::int,
    ROUND((50 + random() * 200)::numeric, 2),
    floor(5 + random() * 30)::int,
    floor(20 + random() * 80)::int,
    floor(random() * 10)::int,
    ROUND((random() * 2000)::numeric, 2),
    'USD'
FROM generate_series('2023-01-01'::date, '2025-12-31'::date, '1 day'::interval) d;

-- -----------------------------------------------------------
-- Report: monthly sales (36 months)
-- -----------------------------------------------------------
INSERT INTO report_monthly_sales (report_year, report_month, total_orders, total_revenue, total_items_sold, avg_order_value, new_customers, growth_rate, currency)
SELECT
    y, m,
    floor(800 + random() * 3000)::int,
    ROUND((150000 + random() * 1500000)::numeric, 2),
    floor(3000 + random() * 15000)::int,
    ROUND((50 + random() * 200)::numeric, 2),
    floor(200 + random() * 800)::int,
    ROUND((-10 + random() * 30)::numeric, 4),
    'USD'
FROM generate_series(2023, 2025) y
CROSS JOIN generate_series(1, 12) m;

-- -----------------------------------------------------------
-- Report: product performance (10,000)
-- -----------------------------------------------------------
INSERT INTO report_product_performance (product_id, report_date, units_sold, revenue, views, cart_adds, conversion_rate, avg_rating, return_rate, currency)
SELECT
    p.id,
    d::date,
    floor(random() * 50)::int,
    ROUND((random() * 5000)::numeric, 2),
    floor(random() * 500)::int,
    floor(random() * 100)::int,
    ROUND((random() * 0.15)::numeric, 4),
    ROUND((2.5 + random() * 2.5)::numeric, 2),
    ROUND((random() * 0.1)::numeric, 4),
    'USD'
FROM (SELECT id FROM products ORDER BY random() LIMIT 500) p
CROSS JOIN generate_series('2024-01-01'::date, '2024-12-31'::date, '18 days'::interval) d
ON CONFLICT (product_id, report_date) DO NOTHING;

-- -----------------------------------------------------------
-- Report: user activity (1096 days)
-- -----------------------------------------------------------
INSERT INTO report_user_activity (report_date, total_active_users, new_signups, total_logins, total_page_views, total_searches, total_orders, avg_session_duration_ms, bounce_rate)
SELECT
    d::date,
    floor(500 + random() * 3000)::int,
    floor(10 + random() * 50)::int,
    floor(1000 + random() * 5000)::int,
    floor(5000 + random() * 30000)::int,
    floor(500 + random() * 3000)::int,
    floor(30 + random() * 100)::int,
    floor(60000 + random() * 600000)::int,
    ROUND((0.2 + random() * 0.5)::numeric, 4)
FROM generate_series('2023-01-01'::date, '2025-12-31'::date, '1 day'::interval) d;

-- -----------------------------------------------------------
-- A/B tests (20)
-- -----------------------------------------------------------
INSERT INTO ab_tests (name, description, hypothesis, metric, status, traffic_percentage, starts_at, ends_at, created_by, created_at)
SELECT
    test_name || ' Test ' || n,
    'Testing ' || test_name || ' variations for improved conversion',
    'We hypothesize that variant B will increase ' || metric || ' by at least 5%',
    metric,
    (ARRAY['draft','running','running','completed','completed','cancelled'])[1 + floor(random() * 6)::int],
    ROUND((20 + random() * 80)::numeric, 2),
    NOW() - (random() * INTERVAL '90 days'),
    NOW() + (random() * INTERVAL '30 days'),
    (SELECT id FROM users ORDER BY random() LIMIT 1),
    NOW() - (random() * INTERVAL '120 days')
FROM generate_series(1, 20) n
CROSS JOIN LATERAL (
    SELECT
        (ARRAY['Checkout Flow','Product Page','Pricing Display','CTA Button','Navigation','Search Results',
               'Email Subject','Landing Page','Onboarding','Cart Layout'])[1 + floor(random() * 10)::int] AS test_name,
        (ARRAY['conversion_rate','click_through_rate','revenue_per_session','cart_abandonment_rate',
               'signup_rate','bounce_rate','average_order_value'])[1 + floor(random() * 7)::int] AS metric
) params;

-- -----------------------------------------------------------
-- A/B test variants (40 - 2 per test)
-- -----------------------------------------------------------
INSERT INTO ab_test_variants (test_id, name, description, is_control, traffic_weight, configuration)
SELECT
    t.id,
    CASE WHEN v = 1 THEN 'Control' ELSE 'Variant B' END,
    CASE WHEN v = 1 THEN 'Original version' ELSE 'Modified version with changes' END,
    v = 1,
    50.00,
    CASE WHEN v = 1 THEN '{"version": "original"}'::jsonb ELSE '{"version": "modified", "changes": ["layout","color","text"]}'::jsonb END
FROM ab_tests t
CROSS JOIN generate_series(1, 2) v;

-- -----------------------------------------------------------
-- A/B test results (20,000)
-- -----------------------------------------------------------
INSERT INTO ab_test_results (test_id, variant_id, user_id, session_id, converted, conversion_value, created_at)
SELECT
    t.id,
    v.id,
    (SELECT id FROM users ORDER BY random() LIMIT 1),
    'sess_' || encode(gen_random_bytes(8), 'hex'),
    random() < 0.12,
    CASE WHEN random() < 0.12 THEN ROUND((10 + random() * 200)::numeric, 2) ELSE NULL END,
    t.starts_at + random() * COALESCE(t.ends_at - t.starts_at, INTERVAL '30 days')
FROM ab_tests t
JOIN LATERAL (SELECT id FROM ab_test_variants WHERE test_id = t.id ORDER BY random() LIMIT 1) v ON TRUE
CROSS JOIN generate_series(1, 1000)
WHERE t.status IN ('running','completed')
LIMIT 20000;

-- -----------------------------------------------------------
-- Data exports (200)
-- -----------------------------------------------------------
INSERT INTO data_exports (requested_by, export_type, format, filters, status, file_url, file_size_bytes, row_count, started_at, completed_at, expires_at, created_at)
SELECT
    (SELECT id FROM users ORDER BY random() LIMIT 1),
    (ARRAY['orders','customers','products','analytics','financial','full_backup'])[1 + floor(random() * 6)::int],
    (ARRAY['csv','json','xlsx','parquet'])[1 + floor(random() * 4)::int],
    '{"date_range": "last_30_days"}'::jsonb,
    (ARRAY['pending','processing','completed','completed','completed','failed','expired'])[1 + floor(random() * 7)::int],
    CASE WHEN random() < 0.7 THEN 'https://exports.example.com/files/export-' || n || '.csv' ELSE NULL END,
    CASE WHEN random() < 0.7 THEN floor(random() * 100000000 + 1000)::bigint ELSE NULL END,
    CASE WHEN random() < 0.7 THEN floor(random() * 500000 + 100)::int ELSE NULL END,
    ts,
    CASE WHEN random() < 0.7 THEN ts + INTERVAL '1 minute' * floor(random() * 30) ELSE NULL END,
    ts + INTERVAL '7 days',
    ts
FROM (
    SELECT n, NOW() - (random() * INTERVAL '180 days') AS ts
    FROM generate_series(1, 200) n
) sub;

-- -----------------------------------------------------------
-- System configs (30)
-- -----------------------------------------------------------
INSERT INTO system_configs (config_key, config_value, value_type, description, is_public) VALUES
('site.name',              'SQL Master Store',   'string',  'Name of the site',                        TRUE),
('site.url',               'https://store.sqlmaster.com', 'string', 'Base URL of the site',            TRUE),
('site.maintenance_mode',  'false',              'boolean', 'Enable maintenance mode',                 FALSE),
('site.default_currency',  'USD',                'string',  'Default currency for pricing',            TRUE),
('site.default_language',  'en',                 'string',  'Default language',                        TRUE),
('order.min_amount',       '10.00',              'number',  'Minimum order amount',                    TRUE),
('order.max_items',        '100',                'number',  'Maximum items per order',                 TRUE),
('order.tax_rate',         '0.08',               'number',  'Default tax rate',                        FALSE),
('shipping.free_threshold','75.00',              'number',  'Free shipping threshold',                 TRUE),
('shipping.default_carrier','UPS',               'string',  'Default shipping carrier',                FALSE),
('shipping.express_surcharge','15.00',           'number',  'Express shipping surcharge',              TRUE),
('inventory.low_stock_threshold','10',           'number',  'Low stock alert threshold',               FALSE),
('inventory.auto_reorder',  'true',              'boolean', 'Enable automatic reordering',             FALSE),
('auth.session_timeout_hours','24',              'number',  'Session timeout in hours',                FALSE),
('auth.max_login_attempts',  '5',               'number',  'Max failed login attempts before lockout', FALSE),
('auth.mfa_required',       'false',             'boolean', 'Require MFA for all users',               FALSE),
('email.from_address',      'noreply@store.sqlmaster.com','string','Default from email address',       FALSE),
('email.smtp_host',         'smtp.example.com',  'string',  'SMTP server hostname',                    FALSE),
('notifications.push_enabled','true',            'boolean', 'Enable push notifications',               FALSE),
('notifications.email_enabled','true',           'boolean', 'Enable email notifications',              FALSE),
('points.earn_rate',        '1',                 'number',  'Points earned per dollar spent',          TRUE),
('points.redeem_rate',      '0.01',              'number',  'Dollar value per point when redeeming',   TRUE),
('points.expiry_months',    '12',                'number',  'Points expiry in months',                 TRUE),
('review.auto_approve',     'false',             'boolean', 'Auto-approve reviews',                    FALSE),
('review.min_purchase_days', '7',                'number',  'Min days after purchase to leave review', FALSE),
('cache.ttl_seconds',       '3600',              'number',  'Default cache TTL',                       FALSE),
('api.rate_limit_per_minute','60',               'number',  'API rate limit per minute per user',      FALSE),
('api.max_page_size',       '100',               'number',  'Maximum page size for API pagination',    TRUE),
('search.min_query_length',  '2',               'number',  'Minimum search query length',             TRUE),
('analytics.retention_days', '365',              'number',  'Analytics data retention period',          FALSE);
