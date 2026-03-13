-- ============================================================
-- 03_orders_seed.sql - Orders & Payments seed data
-- ============================================================

-- -----------------------------------------------------------
-- Shopping carts (2,000)
-- -----------------------------------------------------------
INSERT INTO shopping_cart (user_id, session_id, currency, status, expires_at, created_at, updated_at)
SELECT
    (SELECT id FROM users ORDER BY random() LIMIT 1),
    'sess_' || encode(gen_random_bytes(16), 'hex'),
    'USD',
    (ARRAY['active','active','merged','converted','abandoned'])[1 + floor(random() * 5)::int],
    NOW() + INTERVAL '7 days',
    NOW() - (random() * INTERVAL '90 days'),
    NOW() - (random() * INTERVAL '30 days')
FROM generate_series(1, 2000);

-- -----------------------------------------------------------
-- Cart items (~6,000)
-- -----------------------------------------------------------
INSERT INTO cart_items (cart_id, product_id, quantity, unit_price, added_at)
SELECT
    c.id,
    p.id,
    floor(random() * 5 + 1)::int,
    p.base_price,
    c.created_at + (random() * INTERVAL '1 hour')
FROM (SELECT id, created_at FROM shopping_cart WHERE status = 'active' ORDER BY random() LIMIT 1500) c
CROSS JOIN LATERAL (SELECT id, base_price FROM products WHERE status = 'active' ORDER BY random() LIMIT 4) p
ON CONFLICT (cart_id, product_id, variant_id) DO NOTHING;

-- -----------------------------------------------------------
-- Payment methods (8,000)
-- -----------------------------------------------------------
INSERT INTO payment_methods (user_id, method_type, provider, last_four, expiry_month, expiry_year, cardholder_name, is_default, created_at)
SELECT
    u.id,
    (ARRAY['credit_card','credit_card','debit_card','paypal','apple_pay','google_pay'])[1 + floor(random() * 6)::int],
    (ARRAY['Stripe','PayPal','Square','Braintree','Adyen'])[1 + floor(random() * 5)::int],
    LPAD(floor(random() * 9999 + 1)::text, 4, '0'),
    floor(random() * 12 + 1)::int,
    2025 + floor(random() * 5)::int,
    'Cardholder ' || row_number() OVER (),
    pm_n = 1,
    u.created_at + (random() * INTERVAL '30 days')
FROM (SELECT id, created_at FROM users ORDER BY random() LIMIT 6000) u
CROSS JOIN generate_series(1, 1 + floor(random())::int) AS pm_n;

-- -----------------------------------------------------------
-- Delivery addresses (10,000)
-- -----------------------------------------------------------
INSERT INTO delivery_addresses (user_id, recipient_name, phone, address_line1, address_line2, city, state, postal_code, country_code, instructions)
SELECT
    (SELECT id FROM users ORDER BY random() LIMIT 1),
    (ARRAY['James','Mary','John','Patricia','Robert','Jennifer','Michael','Linda'])[1 + floor(random() * 8)::int] || ' ' ||
    (ARRAY['Smith','Johnson','Williams','Brown','Jones','Garcia','Miller','Davis'])[1 + floor(random() * 8)::int],
    '+1' || (2000000000 + floor(random() * 8000000000)::bigint)::text,
    floor(random() * 9999 + 1)::text || ' ' ||
    (ARRAY['Main St','Oak Ave','Elm Blvd','Cedar Ln','Pine Dr','Park Ave','Broadway','5th Ave'])[1 + floor(random() * 8)::int],
    CASE WHEN random() < 0.3 THEN 'Suite ' || floor(random() * 200 + 1)::text ELSE NULL END,
    (ARRAY['New York','Los Angeles','Chicago','Houston','Phoenix','Philadelphia','San Antonio','San Diego','Dallas','Denver'])[1 + floor(random() * 10)::int],
    (ARRAY['NY','CA','IL','TX','AZ','PA','TX','CA','TX','CO'])[1 + floor(random() * 10)::int],
    LPAD(floor(random() * 99999 + 10000)::text, 5, '0'),
    'US',
    CASE WHEN random() < 0.2 THEN 'Leave at door' WHEN random() < 0.3 THEN 'Ring doorbell' ELSE NULL END
FROM generate_series(1, 10000);

-- -----------------------------------------------------------
-- Orders (50,000)
-- -----------------------------------------------------------
INSERT INTO orders (order_number, user_id, delivery_address_id, status, subtotal, discount_total, tax_total, shipping_total, grand_total, currency, payment_status, placed_at, created_at)
SELECT
    'ORD-' || TO_CHAR(NOW() - (random() * INTERVAL '730 days'), 'YYYYMMDD') || '-' || LPAD(n::text, 6, '0'),
    user_id,
    (SELECT id FROM delivery_addresses ORDER BY random() LIMIT 1),
    order_status,
    subtotal,
    discount,
    tax,
    shipping,
    GREATEST(subtotal - discount + tax + shipping, 0),
    'USD',
    CASE order_status
        WHEN 'delivered' THEN 'paid'
        WHEN 'cancelled' THEN 'refunded'
        WHEN 'refunded' THEN 'refunded'
        WHEN 'shipped' THEN 'paid'
        WHEN 'processing' THEN 'paid'
        WHEN 'confirmed' THEN 'paid'
        ELSE 'unpaid'
    END,
    placed,
    placed
FROM (
    SELECT
        n,
        (SELECT id FROM users ORDER BY random() LIMIT 1) AS user_id,
        (ARRAY['pending','confirmed','processing','shipped','delivered','delivered','delivered','delivered','cancelled','refunded'])[1 + floor(random() * 10)::int] AS order_status,
        ROUND((20 + random() * 800)::numeric, 2) AS subtotal,
        ROUND((random() * 50)::numeric, 2) AS discount,
        ROUND((random() * 80)::numeric, 2) AS tax,
        ROUND((random() * 25)::numeric, 2) AS shipping,
        NOW() - (random() * INTERVAL '730 days') AS placed
    FROM generate_series(1, 50000) AS n
) sub;

-- -----------------------------------------------------------
-- Order items (150,000 - ~3 per order)
-- -----------------------------------------------------------
INSERT INTO order_items (order_id, product_id, product_name, sku, quantity, unit_price, discount_amount, tax_amount, line_total, created_at)
SELECT
    o.id,
    p.id,
    p.name,
    p.sku,
    qty,
    p.base_price,
    ROUND((random() * 10)::numeric, 2),
    ROUND((p.base_price * qty * 0.08)::numeric, 2),
    ROUND((p.base_price * qty)::numeric, 2),
    o.placed_at
FROM (SELECT id, placed_at FROM orders ORDER BY random()) o
CROSS JOIN LATERAL (
    SELECT id, name, sku, base_price
    FROM products
    WHERE status = 'active'
    ORDER BY random()
    LIMIT (1 + floor(random() * 4)::int)
) p
CROSS JOIN LATERAL (SELECT floor(random() * 3 + 1)::int AS qty) q
LIMIT 150000;

-- -----------------------------------------------------------
-- Order status history (~100,000)
-- -----------------------------------------------------------
INSERT INTO order_status_history (order_id, old_status, new_status, reason, created_at)
SELECT
    o.id,
    'pending',
    o.status,
    CASE WHEN o.status = 'cancelled' THEN 'Customer requested cancellation'
         WHEN o.status = 'refunded' THEN 'Product returned'
         ELSE NULL END,
    o.placed_at + INTERVAL '1 hour'
FROM orders o;

-- Add second transition for delivered orders
INSERT INTO order_status_history (order_id, old_status, new_status, created_at)
SELECT o.id, 'confirmed', 'shipped', o.placed_at + INTERVAL '2 days'
FROM orders o WHERE o.status IN ('shipped','delivered');

INSERT INTO order_status_history (order_id, old_status, new_status, created_at)
SELECT o.id, 'shipped', 'delivered', o.placed_at + INTERVAL '5 days'
FROM orders o WHERE o.status = 'delivered';

-- -----------------------------------------------------------
-- Order discounts (~10,000)
-- -----------------------------------------------------------
INSERT INTO order_discounts (order_id, discount_type, description, discount_amount, created_at)
SELECT
    o.id,
    (ARRAY['coupon','promotion','manual','loyalty','bundle'])[1 + floor(random() * 5)::int],
    'Discount applied',
    o.discount_total,
    o.placed_at
FROM orders o
WHERE o.discount_total > 5
LIMIT 10000;

-- -----------------------------------------------------------
-- Order notes (~5,000)
-- -----------------------------------------------------------
INSERT INTO order_notes (order_id, note_type, content, created_at)
SELECT
    o.id,
    (ARRAY['internal','customer','system'])[1 + floor(random() * 3)::int],
    (ARRAY['Order processed normally','Customer requested expedited shipping','Gift wrapping requested',
           'Address verified','Payment confirmed','Stock reserved','Special handling required'])[1 + floor(random() * 7)::int],
    o.placed_at + (random() * INTERVAL '2 hours')
FROM (SELECT id, placed_at FROM orders ORDER BY random() LIMIT 5000) o;

-- -----------------------------------------------------------
-- Order splits (~5,000)
-- -----------------------------------------------------------
INSERT INTO order_splits (order_id, warehouse_id, status, tracking_number, shipped_at, created_at)
SELECT
    o.id,
    (SELECT id FROM warehouses ORDER BY random() LIMIT 1),
    CASE WHEN o.status IN ('shipped','delivered') THEN 'shipped'
         WHEN o.status = 'delivered' THEN 'delivered'
         ELSE 'pending' END,
    CASE WHEN o.status IN ('shipped','delivered') THEN 'TRK' || floor(random() * 999999999 + 100000000)::bigint::text ELSE NULL END,
    CASE WHEN o.status IN ('shipped','delivered') THEN o.placed_at + INTERVAL '1 day' ELSE NULL END,
    o.placed_at
FROM (SELECT id, status, placed_at FROM orders ORDER BY random() LIMIT 5000) o;

-- -----------------------------------------------------------
-- Split items
-- -----------------------------------------------------------
INSERT INTO split_items (split_id, order_item_id, quantity, created_at)
SELECT
    os.id,
    oi.id,
    oi.quantity,
    os.created_at
FROM order_splits os
JOIN orders o ON o.id = os.order_id
JOIN LATERAL (SELECT id, quantity FROM order_items WHERE order_id = o.id LIMIT 2) oi ON TRUE;

-- -----------------------------------------------------------
-- Payments (45,000)
-- -----------------------------------------------------------
INSERT INTO payments (order_id, amount, currency, status, gateway, gateway_txn_id, paid_at, created_at)
SELECT
    o.id,
    o.grand_total,
    'USD',
    CASE WHEN o.payment_status = 'paid' THEN 'completed'
         WHEN o.payment_status = 'refunded' THEN 'completed'
         ELSE 'pending' END,
    (ARRAY['stripe','paypal','square','braintree'])[1 + floor(random() * 4)::int],
    'txn_' || encode(gen_random_bytes(12), 'hex'),
    CASE WHEN o.payment_status IN ('paid','refunded') THEN o.placed_at + INTERVAL '5 minutes' ELSE NULL END,
    o.placed_at
FROM orders o
WHERE o.payment_status IN ('paid','refunded')
  AND o.grand_total > 0
LIMIT 45000;

-- -----------------------------------------------------------
-- Refunds (3,000)
-- -----------------------------------------------------------
INSERT INTO refunds (order_id, payment_id, amount, currency, reason, status, processed_at, created_at)
SELECT
    o.id,
    (SELECT id FROM payments WHERE order_id = o.id LIMIT 1),
    ROUND((o.grand_total * (0.5 + random() * 0.5))::numeric, 2),
    'USD',
    (ARRAY['Product defective','Wrong item received','Changed mind','Item not as described','Late delivery','Other'])[1 + floor(random() * 6)::int],
    (ARRAY['pending','approved','processed','processed','processed'])[1 + floor(random() * 5)::int],
    o.placed_at + INTERVAL '14 days',
    o.placed_at + INTERVAL '7 days'
FROM orders o
WHERE o.status IN ('refunded','cancelled')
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
-- Order returns (2,000)
-- -----------------------------------------------------------
INSERT INTO order_returns (order_id, user_id, status, return_reason, description, tracking_number, requested_at, created_at)
SELECT
    o.id,
    o.user_id,
    (ARRAY['requested','approved','received','inspected','completed','rejected'])[1 + floor(random() * 6)::int],
    (ARRAY['defective','wrong_item','not_as_described','changed_mind','damaged_in_transit','other'])[1 + floor(random() * 6)::int],
    'Customer return request',
    'RET' || floor(random() * 999999 + 100000)::text,
    o.placed_at + INTERVAL '10 days',
    o.placed_at + INTERVAL '10 days'
FROM (SELECT id, user_id, placed_at FROM orders WHERE status IN ('delivered','refunded') ORDER BY random() LIMIT 2000) o;

-- -----------------------------------------------------------
-- Return items
-- -----------------------------------------------------------
INSERT INTO return_items (return_id, order_item_id, quantity, condition, inspection_notes)
SELECT
    ret.id,
    oi.id,
    1,
    (ARRAY['unopened','like_new','used','damaged'])[1 + floor(random() * 4)::int],
    CASE WHEN random() < 0.4 THEN 'Inspected - condition as reported' ELSE NULL END
FROM order_returns ret
JOIN LATERAL (SELECT id FROM order_items WHERE order_id = ret.order_id LIMIT 1) oi ON TRUE;

-- -----------------------------------------------------------
-- Shipping orders (30,000)
-- -----------------------------------------------------------
INSERT INTO shipping_orders (order_id, carrier, service_level, tracking_number, estimated_delivery, shipped_at, delivered_at, weight_kg, cost, status, created_at)
SELECT
    o.id,
    (ARRAY['UPS','FedEx','USPS','DHL','Amazon Logistics'])[1 + floor(random() * 5)::int],
    (ARRAY['Standard','Express','Next Day','Economy','Priority'])[1 + floor(random() * 5)::int],
    'TRK' || floor(random() * 9999999999 + 1000000000)::bigint::text,
    o.placed_at + INTERVAL '5 days',
    CASE WHEN o.status IN ('shipped','delivered') THEN o.placed_at + INTERVAL '1 day' ELSE NULL END,
    CASE WHEN o.status = 'delivered' THEN o.placed_at + INTERVAL '4 days' ELSE NULL END,
    ROUND((0.5 + random() * 15)::numeric, 3),
    ROUND((5 + random() * 25)::numeric, 2),
    CASE o.status
        WHEN 'delivered' THEN 'delivered'
        WHEN 'shipped' THEN 'in_transit'
        WHEN 'processing' THEN 'label_created'
        ELSE 'pending'
    END,
    o.placed_at
FROM (SELECT id, status, placed_at FROM orders WHERE status NOT IN ('pending','cancelled') ORDER BY random() LIMIT 30000) o;

-- -----------------------------------------------------------
-- Shipping tracking events (~60,000)
-- -----------------------------------------------------------
INSERT INTO shipping_tracking (shipping_order_id, status, location, description, event_at, created_at)
SELECT
    so.id,
    (ARRAY['Picked up','In transit','At sorting facility','Out for delivery','Delivered'])[event_n],
    (ARRAY['Origin Hub','Regional Center','Local Facility','Delivery Vehicle','Destination'])[event_n],
    (ARRAY['Package picked up from warehouse','In transit to destination','Processing at sort facility','Out for delivery','Package delivered'])[event_n],
    so.created_at + (event_n * INTERVAL '1 day'),
    so.created_at + (event_n * INTERVAL '1 day')
FROM shipping_orders so
CROSS JOIN generate_series(1, 2 + floor(random() * 3)::int) AS event_n
WHERE event_n <= 5;

-- -----------------------------------------------------------
-- Invoices (40,000)
-- -----------------------------------------------------------
INSERT INTO invoices (order_id, invoice_number, status, subtotal, tax_total, grand_total, currency, issued_at, due_at, paid_at, created_at)
SELECT
    o.id,
    'INV-' || TO_CHAR(o.placed_at, 'YYYYMM') || '-' || LPAD(row_number() OVER (ORDER BY o.placed_at)::text, 6, '0'),
    CASE WHEN o.payment_status = 'paid' THEN 'paid'
         WHEN o.status = 'cancelled' THEN 'cancelled'
         ELSE 'issued' END,
    o.subtotal,
    o.tax_total,
    o.grand_total,
    'USD',
    o.placed_at,
    o.placed_at + INTERVAL '30 days',
    CASE WHEN o.payment_status = 'paid' THEN o.placed_at + INTERVAL '5 minutes' ELSE NULL END,
    o.placed_at
FROM (SELECT id, subtotal, tax_total, grand_total, payment_status, status, placed_at FROM orders ORDER BY placed_at LIMIT 40000) o;

-- -----------------------------------------------------------
-- Invoice items
-- -----------------------------------------------------------
INSERT INTO invoice_items (invoice_id, description, quantity, unit_price, tax_rate, line_total)
SELECT
    inv.id,
    oi.product_name,
    oi.quantity,
    oi.unit_price,
    0.08,
    oi.line_total
FROM invoices inv
JOIN LATERAL (SELECT product_name, quantity, unit_price, line_total FROM order_items WHERE order_id = inv.order_id LIMIT 2) oi ON TRUE;
