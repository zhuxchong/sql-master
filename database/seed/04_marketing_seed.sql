-- ============================================================
-- 04_marketing_seed.sql - Marketing & Campaigns seed data
-- ============================================================

-- -----------------------------------------------------------
-- Coupons (200)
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
        WHEN random() < 0.6 THEN ROUND((5 + random() * 30)::numeric, 0)  -- percentage
        ELSE ROUND((10 + random() * 50)::numeric, 2)                      -- fixed
    END,
    ROUND((0 + random() * 100)::numeric, 2),
    CASE WHEN random() < 0.5 THEN ROUND((50 + random() * 200)::numeric, 2) ELSE NULL END,
    CASE WHEN random() < 0.7 THEN floor(random() * 1000 + 50)::int ELSE NULL END,
    CASE WHEN random() < 0.5 THEN 1 ELSE floor(random() * 5 + 1)::int END,
    floor(random() * 200)::int,
    random() < 0.7,
    NOW() - (random() * INTERVAL '180 days'),
    CASE WHEN random() < 0.8 THEN NOW() + (random() * INTERVAL '90 days') ELSE NULL END
FROM generate_series(1, 200) AS n;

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
-- Promotions (80)
-- -----------------------------------------------------------
INSERT INTO promotions (name, slug, description, promotion_type, discount_value, is_active, priority, stackable, starts_at, ends_at, rules)
SELECT
    promo_name || ' ' || n,
    LOWER(REPLACE(promo_name, ' ', '-')) || '-' || n,
    promo_name || ' - Limited time offer!',
    (ARRAY['buy_x_get_y','percentage_off','fixed_off','bundle_deal','tiered_discount'])[1 + floor(random() * 5)::int],
    ROUND((5 + random() * 40)::numeric, 2),
    random() < 0.6,
    floor(random() * 10)::int,
    random() < 0.3,
    NOW() - (random() * INTERVAL '60 days'),
    NOW() + (random() * INTERVAL '90 days'),
    ('{"min_items": ' || floor(random() * 5 + 1)::text || '}')::jsonb
FROM generate_series(1, 80) n
CROSS JOIN LATERAL (
    SELECT (ARRAY['Summer Sale','Winter Clearance','Black Friday','Flash Deal','Holiday Special',
                   'Weekend Offer','Monthly Deal','New Year Sale'])[1 + floor(random() * 8)::int] AS promo_name
) pn;

-- -----------------------------------------------------------
-- Promotion products (~800)
-- -----------------------------------------------------------
INSERT INTO promotion_products (promotion_id, product_id, override_discount)
SELECT
    pr.id,
    p.id,
    CASE WHEN random() < 0.3 THEN ROUND((5 + random() * 20)::numeric, 2) ELSE NULL END
FROM (SELECT id FROM promotions ORDER BY random() LIMIT 40) pr
CROSS JOIN LATERAL (SELECT id FROM products WHERE status = 'active' ORDER BY random() LIMIT 20) p
ON CONFLICT (promotion_id, product_id, variant_id) DO NOTHING;

-- -----------------------------------------------------------
-- Flash sales (30)
-- -----------------------------------------------------------
INSERT INTO flash_sales (name, description, starts_at, ends_at, is_active, banner_url)
SELECT
    (ARRAY['Lightning','Thunder','Mega','Super','Ultimate'])[1 + floor(random() * 5)::int] || ' Flash Sale ' || n,
    'Limited time deals - up to 70% off!',
    NOW() - (random() * INTERVAL '30 days'),
    NOW() + (random() * INTERVAL '7 days'),
    random() < 0.5,
    'https://cdn.example.com/banners/flash-sale-' || n || '.jpg'
FROM generate_series(1, 30) AS n;

-- -----------------------------------------------------------
-- Flash sale items (~300)
-- -----------------------------------------------------------
INSERT INTO flash_sale_items (flash_sale_id, product_id, sale_price, max_quantity, sold_quantity)
SELECT
    fs.id,
    p.id,
    ROUND((p.base_price * (0.3 + random() * 0.4))::numeric, 2),
    floor(random() * 100 + 10)::int,
    floor(random() * 50)::int
FROM flash_sales fs
CROSS JOIN LATERAL (SELECT id, base_price FROM products WHERE status = 'active' ORDER BY random() LIMIT 10) p
ON CONFLICT (flash_sale_id, product_id, variant_id) DO NOTHING;

-- -----------------------------------------------------------
-- Membership levels (5)
-- -----------------------------------------------------------
INSERT INTO membership_levels (name, slug, tier, min_points, color, description) VALUES
('Bronze',   'bronze',   0, 0,     '#CD7F32', 'Entry level membership'),
('Silver',   'silver',   1, 1000,  '#C0C0C0', 'Intermediate level with basic perks'),
('Gold',     'gold',     2, 5000,  '#FFD700', 'Premium membership with great benefits'),
('Platinum', 'platinum', 3, 15000, '#E5E4E2', 'Elite membership with exclusive perks'),
('Diamond',  'diamond',  4, 50000, '#B9F2FF', 'Top-tier membership with all benefits');

-- -----------------------------------------------------------
-- Membership benefits (15)
-- -----------------------------------------------------------
INSERT INTO membership_benefits (level_id, benefit_type, value, description)
SELECT ml.id, benefit_type, val, descr
FROM membership_levels ml
CROSS JOIN (VALUES
    ('discount',        5.00,  'Percentage discount on all orders'),
    ('points_multiplier', 1.0, 'Points earning multiplier'),
    ('priority_support', NULL, 'Priority customer support')
) AS b(benefit_type, val, descr);

-- Update specific benefits per tier
UPDATE membership_benefits SET value = 10.00 WHERE level_id = (SELECT id FROM membership_levels WHERE slug = 'gold') AND benefit_type = 'discount';
UPDATE membership_benefits SET value = 15.00 WHERE level_id = (SELECT id FROM membership_levels WHERE slug = 'platinum') AND benefit_type = 'discount';
UPDATE membership_benefits SET value = 20.00 WHERE level_id = (SELECT id FROM membership_levels WHERE slug = 'diamond') AND benefit_type = 'discount';

UPDATE membership_benefits SET value = 1.5 WHERE level_id = (SELECT id FROM membership_levels WHERE slug = 'silver') AND benefit_type = 'points_multiplier';
UPDATE membership_benefits SET value = 2.0 WHERE level_id = (SELECT id FROM membership_levels WHERE slug = 'gold') AND benefit_type = 'points_multiplier';
UPDATE membership_benefits SET value = 3.0 WHERE level_id = (SELECT id FROM membership_levels WHERE slug = 'platinum') AND benefit_type = 'points_multiplier';
UPDATE membership_benefits SET value = 5.0 WHERE level_id = (SELECT id FROM membership_levels WHERE slug = 'diamond') AND benefit_type = 'points_multiplier';

-- -----------------------------------------------------------
-- User memberships (8,000)
-- -----------------------------------------------------------
INSERT INTO user_memberships (user_id, level_id, joined_at, is_active)
SELECT
    u.id,
    (SELECT id FROM membership_levels ORDER BY random() LIMIT 1),
    u.created_at + (random() * INTERVAL '30 days'),
    TRUE
FROM (SELECT id, created_at FROM users ORDER BY random() LIMIT 8000) u
ON CONFLICT DO NOTHING;

-- -----------------------------------------------------------
-- User points (8,000)
-- -----------------------------------------------------------
INSERT INTO user_points (user_id, total_earned, total_spent, current_balance)
SELECT
    um.user_id,
    earned,
    spent,
    earned - spent
FROM user_memberships um
CROSS JOIN LATERAL (
    SELECT
        floor(random() * 60000)::int AS earned,
        floor(random() * 20000)::int AS spent
) pts
WHERE pts.earned >= pts.spent
ON CONFLICT DO NOTHING;

-- -----------------------------------------------------------
-- Points transactions (~40,000)
-- -----------------------------------------------------------
INSERT INTO points_transactions (user_id, transaction_type, points, balance_after, reference_type, description, created_at)
SELECT
    up.user_id,
    (ARRAY['earn','earn','earn','redeem','bonus'])[1 + floor(random() * 5)::int],
    CASE
        WHEN random() < 0.7 THEN floor(random() * 500 + 10)::int
        ELSE -floor(random() * 200 + 10)::int
    END,
    up.current_balance,
    CASE WHEN random() < 0.6 THEN 'order' ELSE 'promotion' END,
    (ARRAY['Purchase reward','Bonus points','Referral bonus','Points redeemed','Welcome bonus','Birthday bonus'])[1 + floor(random() * 6)::int],
    NOW() - (random() * INTERVAL '365 days')
FROM user_points up
CROSS JOIN generate_series(1, 5);

-- -----------------------------------------------------------
-- Email campaigns (50)
-- -----------------------------------------------------------
INSERT INTO email_campaigns (name, subject, from_name, from_email, html_content, status, scheduled_at, sent_at, created_at)
SELECT
    campaign_name || ' - Campaign ' || n,
    campaign_name || ': Special offers inside!',
    'Marketing Team',
    'marketing@example.com',
    '<html><body><h1>' || campaign_name || '</h1><p>Check out our latest deals!</p></body></html>',
    (ARRAY['draft','scheduled','sent','sent','sent','cancelled'])[1 + floor(random() * 6)::int],
    NOW() - (random() * INTERVAL '30 days'),
    CASE WHEN random() < 0.7 THEN NOW() - (random() * INTERVAL '30 days') ELSE NULL END,
    NOW() - (random() * INTERVAL '90 days')
FROM generate_series(1, 50) n
CROSS JOIN LATERAL (
    SELECT (ARRAY['Summer Sale','Holiday Deals','New Arrivals','Weekly Newsletter','Flash Sale Alert',
                   'Member Exclusive','Clearance Event','Product Launch'])[1 + floor(random() * 8)::int] AS campaign_name
) cn;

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
-- Campaign analytics (one per sent campaign)
-- -----------------------------------------------------------
INSERT INTO campaign_analytics (campaign_id, total_sent, total_delivered, total_opened, total_clicked, total_bounced, total_unsubscribed, open_rate, click_rate, bounce_rate, revenue_attributed)
SELECT
    ec.id,
    sent_count,
    ROUND(sent_count * (0.9 + random() * 0.09)),
    ROUND(sent_count * (0.15 + random() * 0.35)),
    ROUND(sent_count * (0.02 + random() * 0.1)),
    ROUND(sent_count * random() * 0.05),
    ROUND(sent_count * random() * 0.01),
    ROUND((0.15 + random() * 0.35)::numeric, 4),
    ROUND((0.02 + random() * 0.1)::numeric, 4),
    ROUND((random() * 0.05)::numeric, 4),
    ROUND((random() * 50000)::numeric, 2)
FROM email_campaigns ec
CROSS JOIN LATERAL (SELECT floor(random() * 5000 + 500)::int AS sent_count) sc
WHERE ec.status = 'sent';
