-- ============================================================
-- 02_products_seed.sql - Products & Inventory seed data
-- ============================================================

-- -----------------------------------------------------------
-- Brands (50 brands)
-- -----------------------------------------------------------
INSERT INTO brands (name, slug, logo_url, website, description, is_active)
SELECT
    brand_name,
    LOWER(REPLACE(REPLACE(brand_name, ' ', '-'), '&', 'and')),
    'https://cdn.example.com/brands/' || LOWER(REPLACE(brand_name, ' ', '_')) || '.png',
    'https://www.' || LOWER(REPLACE(brand_name, ' ', '')) || '.com',
    brand_name || ' - Quality products since ' || (1950 + floor(random() * 70)::int),
    TRUE
FROM (VALUES
    ('Apple'),('Samsung'),('Sony'),('LG Electronics'),('Dell'),('HP Inc'),('Lenovo'),('Asus'),('Acer'),('MSI'),
    ('Nike'),('Adidas'),('Puma'),('Under Armour'),('New Balance'),
    ('Dyson'),('Bosch'),('Philips'),('Panasonic'),('Whirlpool'),
    ('IKEA'),('West Elm'),('Pottery Barn'),('Crate & Barrel'),('CB2'),
    ('Levi''s'),('Ralph Lauren'),('Tommy Hilfiger'),('Calvin Klein'),('GAP'),
    ('Logitech'),('Corsair'),('Razer'),('SteelSeries'),('HyperX'),
    ('Canon'),('Nikon'),('Fujifilm'),('GoPro'),('DJI'),
    ('Bose'),('JBL'),('Sennheiser'),('Audio-Technica'),('Bang & Olufsen'),
    ('KitchenAid'),('Cuisinart'),('Vitamix'),('Breville'),('Instant Pot')
) AS t(brand_name);

-- -----------------------------------------------------------
-- Product categories (30 categories)
-- -----------------------------------------------------------
INSERT INTO product_categories (name, slug, description, is_active, sort_order)
SELECT cat_name, LOWER(REPLACE(cat_name, ' ', '-')), cat_name || ' products', TRUE, n
FROM (VALUES
    (1, 'Laptops'), (2, 'Smartphones'), (3, 'Tablets'), (4, 'Monitors'), (5, 'Desktops'),
    (6, 'Headphones'), (7, 'Speakers'), (8, 'Cameras'), (9, 'Gaming'), (10, 'Wearables'),
    (11, 'Running Shoes'), (12, 'Athletic Wear'), (13, 'Casual Clothing'), (14, 'Formal Wear'), (15, 'Accessories'),
    (16, 'Kitchen Appliances'), (17, 'Home Decor'), (18, 'Furniture'), (19, 'Lighting'), (20, 'Bedding'),
    (21, 'Outdoor Gear'), (22, 'Fitness Equipment'), (23, 'Tools'), (24, 'Storage'), (25, 'Office Supplies'),
    (26, 'Books'), (27, 'Toys'), (28, 'Pet Supplies'), (29, 'Beauty'), (30, 'Health')
) AS t(n, cat_name);

-- -----------------------------------------------------------
-- Category tree (parent-child relationships)
-- -----------------------------------------------------------
-- Electronics parent categories
INSERT INTO category_tree (category_id, parent_id, depth, path)
SELECT pc.id, NULL, 0, '/' || pc.slug
FROM product_categories pc
WHERE pc.slug IN ('laptops','smartphones','tablets','monitors','desktops','headphones','speakers','cameras','gaming','wearables');

-- Fashion
INSERT INTO category_tree (category_id, parent_id, depth, path)
SELECT pc.id, NULL, 0, '/' || pc.slug
FROM product_categories pc
WHERE pc.slug IN ('running-shoes','athletic-wear','casual-clothing','formal-wear','accessories');

-- Home
INSERT INTO category_tree (category_id, parent_id, depth, path)
SELECT pc.id, NULL, 0, '/' || pc.slug
FROM product_categories pc
WHERE pc.slug IN ('kitchen-appliances','home-decor','furniture','lighting','bedding');

-- -----------------------------------------------------------
-- Products (5,000)
-- -----------------------------------------------------------
INSERT INTO products (name, slug, sku, brand_id, category_id, description, short_description, base_price, compare_at_price, cost_price, currency, weight_kg, is_active, is_featured, is_digital, status, published_at, created_at)
SELECT
    product_prefix || ' ' || product_suffix || ' ' || n,
    LOWER(REPLACE(product_prefix || '-' || product_suffix || '-' || n, ' ', '-')),
    'SKU-' || LPAD(n::text, 6, '0'),
    (SELECT id FROM brands ORDER BY random() LIMIT 1),
    (SELECT id FROM product_categories ORDER BY random() LIMIT 1),
    'High quality ' || product_prefix || ' ' || product_suffix || '. Model #' || n || '. Built with premium materials for lasting durability.',
    product_prefix || ' ' || product_suffix || ' - Premium quality',
    base_p,
    CASE WHEN random() < 0.4 THEN ROUND((base_p * (1.1 + random() * 0.4))::numeric, 2) ELSE NULL END,
    ROUND((base_p * (0.3 + random() * 0.3))::numeric, 2),
    'USD',
    CASE WHEN random() < 0.8 THEN ROUND((0.1 + random() * 20)::numeric, 3) ELSE NULL END,
    CASE WHEN random() < 0.92 THEN TRUE ELSE FALSE END,
    random() < 0.05,
    random() < 0.05,
    (ARRAY['active','active','active','active','draft','archived','discontinued'])[1 + floor(random() * 7)::int],
    CASE WHEN random() < 0.85 THEN NOW() - (random() * INTERVAL '365 days') ELSE NULL END,
    NOW() - (random() * INTERVAL '730 days')
FROM (
    SELECT
        n,
        (ARRAY['Pro','Ultra','Elite','Classic','Essential','Premium','Max','Air','Flex','Eco'])[1 + floor(random() * 10)::int] AS product_prefix,
        (ARRAY['Widget','Gadget','Device','System','Module','Unit','Pack','Set','Kit','Bundle',
               'Adapter','Cable','Case','Stand','Mount','Holder','Guard','Cover','Pad','Mat'])[1 + floor(random() * 20)::int] AS product_suffix,
        ROUND((5 + random() * 2000)::numeric, 2) AS base_p
    FROM generate_series(1, 5000) AS n
) sub;

-- -----------------------------------------------------------
-- Product images (~12,000 - 2-3 per product)
-- -----------------------------------------------------------
INSERT INTO product_images (product_id, url, alt_text, sort_order, is_primary)
SELECT
    p.id,
    'https://cdn.example.com/products/' || p.sku || '/img' || img_num || '.jpg',
    p.name || ' - Image ' || img_num,
    img_num,
    img_num = 1
FROM products p
CROSS JOIN generate_series(1, 2 + floor(random())::int) AS img_num;

-- -----------------------------------------------------------
-- Attribute definitions (10)
-- -----------------------------------------------------------
INSERT INTO attribute_definitions (name, data_type, unit, options) VALUES
('Color',    'color',  NULL,  '["Red","Blue","Green","Black","White","Gray","Navy","Pink","Yellow","Orange"]'),
('Size',     'select', NULL,  '["XS","S","M","L","XL","XXL"]'),
('Material', 'text',   NULL,  '[]'),
('Weight',   'number', 'kg',  '[]'),
('Voltage',  'number', 'V',   '[]'),
('Capacity', 'number', 'GB',  '["64","128","256","512","1024"]'),
('Length',   'number', 'cm',  '[]'),
('Width',    'number', 'cm',  '[]'),
('Height',   'number', 'cm',  '[]'),
('Wireless', 'boolean', NULL, '[]');

-- -----------------------------------------------------------
-- SKU variants (~10,000 - 2 per product)
-- -----------------------------------------------------------
INSERT INTO sku_variants (product_id, sku, name, price, cost_price, weight_kg, is_active, created_at)
SELECT
    p.id,
    p.sku || '-V' || v,
    p.name || ' - Variant ' || v,
    CASE WHEN random() < 0.5 THEN ROUND((p.base_price * (0.9 + random() * 0.3))::numeric, 2) ELSE NULL END,
    p.cost_price,
    p.weight_kg,
    TRUE,
    p.created_at
FROM products p
CROSS JOIN generate_series(1, 2) AS v
WHERE random() < 0.5;

-- -----------------------------------------------------------
-- Variant attributes
-- -----------------------------------------------------------
INSERT INTO variant_attributes (variant_id, attribute_id, value)
SELECT
    sv.id,
    (SELECT id FROM attribute_definitions WHERE name = 'Color'),
    (ARRAY['Red','Blue','Green','Black','White','Gray','Navy','Pink'])[1 + floor(random() * 8)::int]
FROM sku_variants sv
WHERE random() < 0.8;

INSERT INTO variant_attributes (variant_id, attribute_id, value)
SELECT
    sv.id,
    (SELECT id FROM attribute_definitions WHERE name = 'Size'),
    (ARRAY['S','M','L','XL'])[1 + floor(random() * 4)::int]
FROM sku_variants sv
WHERE random() < 0.5
ON CONFLICT (variant_id, attribute_id) DO NOTHING;

-- -----------------------------------------------------------
-- Product specifications (~15,000)
-- -----------------------------------------------------------
INSERT INTO product_specifications (product_id, spec_group, spec_name, spec_value, sort_order)
SELECT
    p.id,
    (ARRAY['Dimensions','Technical','Electrical','Materials','Compatibility'])[1 + floor(random() * 5)::int],
    (ARRAY['Weight','Height','Width','Depth','Power Consumption','Battery Life','Warranty','Connectivity','Processor','Memory'])[1 + floor(random() * 10)::int],
    CASE
        WHEN random() < 0.3 THEN ROUND((random() * 100)::numeric, 1)::text || ' cm'
        WHEN random() < 0.5 THEN ROUND((random() * 50)::numeric, 1)::text || ' kg'
        WHEN random() < 0.7 THEN floor(random() * 48 + 1)::text || ' hours'
        ELSE floor(random() * 999 + 1)::text || ' units'
    END,
    spec_num
FROM products p
CROSS JOIN generate_series(1, 3) AS spec_num;

-- -----------------------------------------------------------
-- Product tags (40 tags)
-- -----------------------------------------------------------
INSERT INTO product_tags (name, slug)
SELECT tag, LOWER(REPLACE(tag, ' ', '-'))
FROM (VALUES
    ('bestseller'),('new-arrival'),('on-sale'),('eco-friendly'),('limited-edition'),
    ('trending'),('premium'),('budget-friendly'),('staff-pick'),('award-winning'),
    ('handmade'),('organic'),('recyclable'),('waterproof'),('wireless'),
    ('bluetooth'),('usb-c'),('fast-charging'),('noise-cancelling'),('portable'),
    ('lightweight'),('heavy-duty'),('compact'),('ergonomic'),('adjustable'),
    ('smart'),('voice-control'),('touch-screen'),('foldable'),('expandable'),
    ('summer-collection'),('winter-collection'),('back-to-school'),('holiday-special'),('clearance'),
    ('bundle-deal'),('gift-idea'),('top-rated'),('most-viewed'),('recently-added')
) AS t(tag);

-- -----------------------------------------------------------
-- Product tag map (~10,000 associations)
-- -----------------------------------------------------------
INSERT INTO product_tag_map (product_id, tag_id)
SELECT p.id, t.id
FROM (SELECT id FROM products ORDER BY random() LIMIT 3000) p
CROSS JOIN (SELECT id FROM product_tags ORDER BY random() LIMIT 4) t
ON CONFLICT DO NOTHING;

-- -----------------------------------------------------------
-- Suppliers (30)
-- -----------------------------------------------------------
INSERT INTO suppliers (name, code, contact_name, contact_email, contact_phone, payment_terms, rating, is_active)
SELECT
    'Supplier ' || n || ' ' || (ARRAY['International','Global','Direct','Prime','Express','Pacific','Atlantic','Nordic','Alpine','Coastal'])[1 + floor(random() * 10)::int],
    'SUP' || LPAD(n::text, 3, '0'),
    (ARRAY['John','Jane','Bob','Alice','Charlie'])[1 + floor(random() * 5)::int] || ' ' ||
    (ARRAY['Smith','Johnson','Lee','Garcia','Chen'])[1 + floor(random() * 5)::int],
    'contact@supplier' || n || '.com',
    '+1' || (2000000000 + floor(random() * 8000000000)::bigint)::text,
    (ARRAY['Net 30','Net 45','Net 60','Net 90','COD'])[1 + floor(random() * 5)::int],
    ROUND((2.5 + random() * 2.5)::numeric, 2),
    TRUE
FROM generate_series(1, 30) AS n;

-- -----------------------------------------------------------
-- Supplier products (~5,000)
-- -----------------------------------------------------------
INSERT INTO supplier_products (supplier_id, product_id, supplier_sku, unit_cost, lead_time_days, min_order_qty, is_preferred)
SELECT
    s.id,
    p.id,
    'SP-' || row_number() OVER (),
    ROUND((p.base_price * (0.3 + random() * 0.3))::numeric, 2),
    floor(random() * 30 + 1)::int,
    (ARRAY[1,5,10,25,50,100])[1 + floor(random() * 6)::int],
    random() < 0.3
FROM (SELECT id FROM suppliers ORDER BY random() LIMIT 10) s
CROSS JOIN (SELECT id, base_price FROM products ORDER BY random() LIMIT 500) p
ON CONFLICT (supplier_id, product_id) DO NOTHING;

-- -----------------------------------------------------------
-- Warehouses (8)
-- -----------------------------------------------------------
INSERT INTO warehouses (name, code, address, latitude, longitude, is_active) VALUES
('East Coast Hub',     'WH-EC1', '{"city":"Newark","state":"NJ","country":"US"}',           40.7357, -74.1724, TRUE),
('West Coast Hub',     'WH-WC1', '{"city":"Los Angeles","state":"CA","country":"US"}',      34.0522, -118.2437, TRUE),
('Central Hub',        'WH-CT1', '{"city":"Dallas","state":"TX","country":"US"}',            32.7767, -96.7970, TRUE),
('Southeast Hub',      'WH-SE1', '{"city":"Atlanta","state":"GA","country":"US"}',           33.7490, -84.3880, TRUE),
('Midwest Hub',        'WH-MW1', '{"city":"Chicago","state":"IL","country":"US"}',           41.8781, -87.6298, TRUE),
('Northwest Hub',      'WH-NW1', '{"city":"Seattle","state":"WA","country":"US"}',           47.6062, -122.3321, TRUE),
('Southwest Hub',      'WH-SW1', '{"city":"Phoenix","state":"AZ","country":"US"}',           33.4484, -112.0740, TRUE),
('Northeast Hub',      'WH-NE1', '{"city":"Boston","state":"MA","country":"US"}',            42.3601, -71.0589, TRUE);

-- -----------------------------------------------------------
-- Warehouse zones (24 zones - 3 per warehouse)
-- -----------------------------------------------------------
INSERT INTO warehouse_zones (warehouse_id, name, code, zone_type, capacity)
SELECT
    w.id,
    w.name || ' - ' || zone_name,
    w.code || '-' || zone_code,
    zone_type,
    floor(random() * 50000 + 10000)::int
FROM warehouses w
CROSS JOIN (VALUES
    ('General Storage', 'GEN', 'general'),
    ('Cold Storage',    'CLD', 'cold'),
    ('Returns Area',    'RET', 'returns')
) AS zones(zone_name, zone_code, zone_type);

-- -----------------------------------------------------------
-- Inventory (~20,000 records)
-- -----------------------------------------------------------
INSERT INTO inventory (product_id, variant_id, warehouse_id, quantity, reserved_qty, reorder_point, reorder_qty, last_counted_at, updated_at)
SELECT
    p.id,
    NULL,
    w.id,
    floor(random() * 500)::int,
    floor(random() * 50)::int,
    floor(random() * 20 + 5)::int,
    floor(random() * 100 + 20)::int,
    CASE WHEN random() < 0.6 THEN NOW() - (random() * INTERVAL '90 days') ELSE NULL END,
    NOW() - (random() * INTERVAL '30 days')
FROM (SELECT id FROM products ORDER BY random() LIMIT 2500) p
CROSS JOIN (SELECT id FROM warehouses ORDER BY random() LIMIT 4) w
ON CONFLICT (product_id, variant_id, warehouse_id) DO NOTHING;

-- -----------------------------------------------------------
-- Inventory transactions (50,000)
-- -----------------------------------------------------------
INSERT INTO inventory_transactions (inventory_id, transaction_type, quantity_change, quantity_after, reference_type, notes, created_at)
SELECT
    inv.id,
    (ARRAY['receive','ship','adjust','return','transfer','count'])[1 + floor(random() * 6)::int],
    CASE WHEN random() < 0.5 THEN floor(random() * 100 + 1)::int ELSE -floor(random() * 50 + 1)::int END,
    floor(random() * 500)::int,
    CASE WHEN random() < 0.5 THEN 'order' WHEN random() < 0.8 THEN 'manual' ELSE 'system' END,
    CASE WHEN random() < 0.3 THEN 'Routine stock adjustment' ELSE NULL END,
    NOW() - (random() * INTERVAL '365 days')
FROM (SELECT id FROM inventory ORDER BY random() LIMIT 5000) inv
CROSS JOIN generate_series(1, 10) n;

-- -----------------------------------------------------------
-- Price history (10,000)
-- -----------------------------------------------------------
INSERT INTO price_history (product_id, old_price, new_price, currency, reason, created_at)
SELECT
    p.id,
    p.base_price,
    ROUND((p.base_price * (0.8 + random() * 0.4))::numeric, 2),
    'USD',
    (ARRAY['Seasonal adjustment','Competitor price match','Cost increase','Promotional pricing','Clearance','New pricing strategy'])[1 + floor(random() * 6)::int],
    NOW() - (random() * INTERVAL '365 days')
FROM products p
CROSS JOIN generate_series(1, 2) n;

-- -----------------------------------------------------------
-- Product bundles (50)
-- -----------------------------------------------------------
INSERT INTO product_bundles (name, slug, description, bundle_price, is_active, start_date, created_at)
SELECT
    'Bundle Pack ' || n || ' - ' || (ARRAY['Essential','Premium','Complete','Starter','Pro','Ultimate'])[1 + floor(random() * 6)::int],
    'bundle-pack-' || n,
    'Great value bundle with multiple products',
    ROUND((50 + random() * 500)::numeric, 2),
    random() < 0.8,
    NOW() - (random() * INTERVAL '180 days'),
    NOW() - (random() * INTERVAL '365 days')
FROM generate_series(1, 50) AS n;

-- -----------------------------------------------------------
-- Bundle items (~150)
-- -----------------------------------------------------------
INSERT INTO bundle_items (bundle_id, product_id, quantity, sort_order)
SELECT
    b.id,
    p.id,
    floor(random() * 3 + 1)::int,
    item_n
FROM product_bundles b
CROSS JOIN generate_series(1, 3) AS item_n
JOIN LATERAL (SELECT id FROM products ORDER BY random() LIMIT 1) p ON TRUE
ON CONFLICT (bundle_id, product_id, variant_id) DO NOTHING;
