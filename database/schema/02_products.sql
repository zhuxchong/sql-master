-- ============================================================
-- 02_products.sql - Products & Inventory Module (~20 tables)
-- ============================================================

-- -----------------------------------------------------------
-- 1. brands
-- -----------------------------------------------------------
CREATE TABLE brands (
    id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name        VARCHAR(120) NOT NULL UNIQUE,
    slug        VARCHAR(120) NOT NULL UNIQUE,
    logo_url    TEXT,
    website     TEXT,
    description TEXT,
    is_active   BOOLEAN     NOT NULL DEFAULT TRUE,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE brands IS 'Product brands / manufacturers';

-- -----------------------------------------------------------
-- 2. product_categories
-- -----------------------------------------------------------
CREATE TABLE product_categories (
    id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name        VARCHAR(120) NOT NULL,
    slug        VARCHAR(120) NOT NULL UNIQUE,
    description TEXT,
    image_url   TEXT,
    is_active   BOOLEAN     NOT NULL DEFAULT TRUE,
    sort_order  INT         NOT NULL DEFAULT 0,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE product_categories IS 'Product category definitions';

-- -----------------------------------------------------------
-- 3. category_tree
-- -----------------------------------------------------------
CREATE TABLE category_tree (
    id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    category_id UUID NOT NULL REFERENCES product_categories(id) ON DELETE CASCADE,
    parent_id   UUID REFERENCES product_categories(id) ON DELETE SET NULL,
    depth       INT  NOT NULL DEFAULT 0 CHECK (depth >= 0),
    path        TEXT NOT NULL DEFAULT '/',
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE category_tree IS 'Hierarchical category relationships (adjacency + path)';
CREATE INDEX idx_cat_tree_category ON category_tree(category_id);
CREATE INDEX idx_cat_tree_parent   ON category_tree(parent_id);

-- -----------------------------------------------------------
-- 4. products
-- -----------------------------------------------------------
CREATE TABLE products (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name            VARCHAR(255) NOT NULL,
    slug            VARCHAR(255) NOT NULL UNIQUE,
    sku             VARCHAR(60)  NOT NULL UNIQUE,
    brand_id        UUID REFERENCES brands(id) ON DELETE SET NULL,
    category_id     UUID REFERENCES product_categories(id) ON DELETE SET NULL,
    description     TEXT,
    short_description VARCHAR(500),
    base_price      NUMERIC(12,2) NOT NULL CHECK (base_price >= 0),
    compare_at_price NUMERIC(12,2) CHECK (compare_at_price IS NULL OR compare_at_price >= 0),
    cost_price      NUMERIC(12,2) CHECK (cost_price IS NULL OR cost_price >= 0),
    currency        CHAR(3)      DEFAULT 'USD',
    weight_kg       NUMERIC(8,3) CHECK (weight_kg IS NULL OR weight_kg >= 0),
    is_active       BOOLEAN      NOT NULL DEFAULT TRUE,
    is_featured     BOOLEAN      NOT NULL DEFAULT FALSE,
    is_digital      BOOLEAN      NOT NULL DEFAULT FALSE,
    status          VARCHAR(20)  NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','active','archived','discontinued')),
    metadata        JSONB        DEFAULT '{}',
    published_at    TIMESTAMPTZ,
    created_at      TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE products IS 'Master product catalog';
COMMENT ON COLUMN products.base_price IS 'Selling price in the product currency';
CREATE INDEX idx_products_brand    ON products(brand_id);
CREATE INDEX idx_products_category ON products(category_id);
CREATE INDEX idx_products_status   ON products(status);
CREATE INDEX idx_products_sku      ON products(sku);

-- -----------------------------------------------------------
-- 5. product_images
-- -----------------------------------------------------------
CREATE TABLE product_images (
    id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    product_id  UUID NOT NULL REFERENCES products(id) ON DELETE CASCADE,
    url         TEXT NOT NULL,
    alt_text    VARCHAR(255),
    sort_order  INT  NOT NULL DEFAULT 0,
    is_primary  BOOLEAN NOT NULL DEFAULT FALSE,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE product_images IS 'Product image gallery';
CREATE INDEX idx_product_images_product ON product_images(product_id);

-- -----------------------------------------------------------
-- 6. attribute_definitions
-- -----------------------------------------------------------
CREATE TABLE attribute_definitions (
    id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name        VARCHAR(120) NOT NULL UNIQUE,
    data_type   VARCHAR(20) NOT NULL CHECK (data_type IN ('text','number','boolean','color','select')),
    unit        VARCHAR(30),
    options     JSONB DEFAULT '[]',
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE attribute_definitions IS 'Definitions for product variant attributes (size, color …)';

-- -----------------------------------------------------------
-- 7. sku_variants
-- -----------------------------------------------------------
CREATE TABLE sku_variants (
    id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    product_id  UUID NOT NULL REFERENCES products(id) ON DELETE CASCADE,
    sku         VARCHAR(60)   NOT NULL UNIQUE,
    name        VARCHAR(255),
    price       NUMERIC(12,2) CHECK (price IS NULL OR price >= 0),
    cost_price  NUMERIC(12,2) CHECK (cost_price IS NULL OR cost_price >= 0),
    weight_kg   NUMERIC(8,3)  CHECK (weight_kg IS NULL OR weight_kg >= 0),
    barcode     VARCHAR(60),
    is_active   BOOLEAN       NOT NULL DEFAULT TRUE,
    image_url   TEXT,
    created_at  TIMESTAMPTZ   NOT NULL DEFAULT NOW(),
    updated_at  TIMESTAMPTZ   NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE sku_variants IS 'Purchasable SKU-level variants of a product';
CREATE INDEX idx_sku_variants_product ON sku_variants(product_id);

-- -----------------------------------------------------------
-- 8. variant_attributes
-- -----------------------------------------------------------
CREATE TABLE variant_attributes (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    variant_id      UUID NOT NULL REFERENCES sku_variants(id) ON DELETE CASCADE,
    attribute_id    UUID NOT NULL REFERENCES attribute_definitions(id) ON DELETE CASCADE,
    value           TEXT NOT NULL,
    UNIQUE(variant_id, attribute_id)
);
COMMENT ON TABLE variant_attributes IS 'Attribute values assigned to a specific variant';
CREATE INDEX idx_variant_attrs_variant ON variant_attributes(variant_id);

-- -----------------------------------------------------------
-- 9. product_specifications
-- -----------------------------------------------------------
CREATE TABLE product_specifications (
    id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    product_id  UUID NOT NULL REFERENCES products(id) ON DELETE CASCADE,
    spec_group  VARCHAR(80),
    spec_name   VARCHAR(120) NOT NULL,
    spec_value  TEXT NOT NULL,
    sort_order  INT NOT NULL DEFAULT 0,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE product_specifications IS 'Product specification key-value pairs (e.g. dimensions, material)';
CREATE INDEX idx_product_specs_product ON product_specifications(product_id);

-- -----------------------------------------------------------
-- 10. product_tags
-- -----------------------------------------------------------
CREATE TABLE product_tags (
    id         UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name       VARCHAR(80) NOT NULL UNIQUE,
    slug       VARCHAR(80) NOT NULL UNIQUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE product_tags IS 'Free-form tags for products';

-- -----------------------------------------------------------
-- 11. product_tag_map
-- -----------------------------------------------------------
CREATE TABLE product_tag_map (
    product_id UUID NOT NULL REFERENCES products(id) ON DELETE CASCADE,
    tag_id     UUID NOT NULL REFERENCES product_tags(id) ON DELETE CASCADE,
    PRIMARY KEY (product_id, tag_id)
);
COMMENT ON TABLE product_tag_map IS 'Many-to-many: products ↔ tags';

-- -----------------------------------------------------------
-- 12. suppliers
-- -----------------------------------------------------------
CREATE TABLE suppliers (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name            VARCHAR(200) NOT NULL,
    code            VARCHAR(30)  NOT NULL UNIQUE,
    contact_name    VARCHAR(120),
    contact_email   VARCHAR(255),
    contact_phone   VARCHAR(30),
    website         TEXT,
    address         JSONB DEFAULT '{}',
    payment_terms   VARCHAR(60),
    rating          NUMERIC(3,2) CHECK (rating IS NULL OR (rating >= 0 AND rating <= 5)),
    is_active       BOOLEAN      NOT NULL DEFAULT TRUE,
    created_at      TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE suppliers IS 'Product suppliers / vendors';

-- -----------------------------------------------------------
-- 13. supplier_products
-- -----------------------------------------------------------
CREATE TABLE supplier_products (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    supplier_id     UUID NOT NULL REFERENCES suppliers(id) ON DELETE CASCADE,
    product_id      UUID NOT NULL REFERENCES products(id) ON DELETE CASCADE,
    supplier_sku    VARCHAR(60),
    unit_cost       NUMERIC(12,2) NOT NULL CHECK (unit_cost >= 0),
    currency        CHAR(3) DEFAULT 'USD',
    lead_time_days  INT CHECK (lead_time_days IS NULL OR lead_time_days >= 0),
    min_order_qty   INT DEFAULT 1 CHECK (min_order_qty > 0),
    is_preferred    BOOLEAN NOT NULL DEFAULT FALSE,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE(supplier_id, product_id)
);
COMMENT ON TABLE supplier_products IS 'Which suppliers can provide which products at what cost';
CREATE INDEX idx_supplier_products_product ON supplier_products(product_id);

-- -----------------------------------------------------------
-- 14. warehouses
-- -----------------------------------------------------------
CREATE TABLE warehouses (
    id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name        VARCHAR(120) NOT NULL,
    code        VARCHAR(20)  NOT NULL UNIQUE,
    address     JSONB DEFAULT '{}',
    latitude    NUMERIC(9,6),
    longitude   NUMERIC(9,6),
    is_active   BOOLEAN     NOT NULL DEFAULT TRUE,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE warehouses IS 'Physical warehouse locations';

-- -----------------------------------------------------------
-- 15. warehouse_zones
-- -----------------------------------------------------------
CREATE TABLE warehouse_zones (
    id           UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    warehouse_id UUID NOT NULL REFERENCES warehouses(id) ON DELETE CASCADE,
    name         VARCHAR(80)  NOT NULL,
    code         VARCHAR(20)  NOT NULL,
    zone_type    VARCHAR(30)  DEFAULT 'general' CHECK (zone_type IN ('general','cold','hazmat','oversized','returns')),
    capacity     INT CHECK (capacity IS NULL OR capacity > 0),
    created_at   TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    UNIQUE(warehouse_id, code)
);
COMMENT ON TABLE warehouse_zones IS 'Zones / areas within a warehouse';
CREATE INDEX idx_wh_zones_warehouse ON warehouse_zones(warehouse_id);

-- -----------------------------------------------------------
-- 16. inventory
-- -----------------------------------------------------------
CREATE TABLE inventory (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    product_id      UUID NOT NULL REFERENCES products(id) ON DELETE CASCADE,
    variant_id      UUID REFERENCES sku_variants(id) ON DELETE CASCADE,
    warehouse_id    UUID NOT NULL REFERENCES warehouses(id) ON DELETE CASCADE,
    zone_id         UUID REFERENCES warehouse_zones(id) ON DELETE SET NULL,
    quantity         INT NOT NULL DEFAULT 0 CHECK (quantity >= 0),
    reserved_qty     INT NOT NULL DEFAULT 0 CHECK (reserved_qty >= 0),
    reorder_point    INT DEFAULT 10 CHECK (reorder_point >= 0),
    reorder_qty      INT DEFAULT 50 CHECK (reorder_qty > 0),
    last_counted_at  TIMESTAMPTZ,
    updated_at       TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE(product_id, variant_id, warehouse_id)
);
COMMENT ON TABLE inventory IS 'Current stock levels per product/variant/warehouse';
CREATE INDEX idx_inventory_product   ON inventory(product_id);
CREATE INDEX idx_inventory_warehouse ON inventory(warehouse_id);

-- -----------------------------------------------------------
-- 17. inventory_transactions
-- -----------------------------------------------------------
CREATE TABLE inventory_transactions (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    inventory_id    UUID NOT NULL REFERENCES inventory(id) ON DELETE CASCADE,
    transaction_type VARCHAR(30) NOT NULL CHECK (transaction_type IN ('receive','ship','adjust','return','transfer','count')),
    quantity_change  INT NOT NULL,
    quantity_after   INT NOT NULL CHECK (quantity_after >= 0),
    reference_type   VARCHAR(30),
    reference_id     UUID,
    notes            TEXT,
    performed_by     UUID REFERENCES users(id),
    created_at       TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE inventory_transactions IS 'Immutable log of every stock movement';
CREATE INDEX idx_inv_txn_inventory ON inventory_transactions(inventory_id);
CREATE INDEX idx_inv_txn_time      ON inventory_transactions(created_at);

-- -----------------------------------------------------------
-- 18. price_history
-- -----------------------------------------------------------
CREATE TABLE price_history (
    id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    product_id  UUID NOT NULL REFERENCES products(id) ON DELETE CASCADE,
    variant_id  UUID REFERENCES sku_variants(id) ON DELETE CASCADE,
    old_price   NUMERIC(12,2) NOT NULL,
    new_price   NUMERIC(12,2) NOT NULL,
    currency    CHAR(3) DEFAULT 'USD',
    changed_by  UUID REFERENCES users(id),
    reason      VARCHAR(255),
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE price_history IS 'Audit trail of price changes';
CREATE INDEX idx_price_history_product ON price_history(product_id);

-- -----------------------------------------------------------
-- 19. product_bundles
-- -----------------------------------------------------------
CREATE TABLE product_bundles (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name            VARCHAR(255) NOT NULL,
    slug            VARCHAR(255) NOT NULL UNIQUE,
    description     TEXT,
    bundle_price    NUMERIC(12,2) NOT NULL CHECK (bundle_price >= 0),
    currency        CHAR(3) DEFAULT 'USD',
    is_active       BOOLEAN NOT NULL DEFAULT TRUE,
    start_date      TIMESTAMPTZ,
    end_date        TIMESTAMPTZ,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CHECK (end_date IS NULL OR end_date > start_date)
);
COMMENT ON TABLE product_bundles IS 'Bundled product offerings with a single price';

-- -----------------------------------------------------------
-- 20. bundle_items
-- -----------------------------------------------------------
CREATE TABLE bundle_items (
    id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    bundle_id   UUID NOT NULL REFERENCES product_bundles(id) ON DELETE CASCADE,
    product_id  UUID NOT NULL REFERENCES products(id) ON DELETE CASCADE,
    variant_id  UUID REFERENCES sku_variants(id) ON DELETE SET NULL,
    quantity    INT  NOT NULL DEFAULT 1 CHECK (quantity > 0),
    sort_order  INT  NOT NULL DEFAULT 0,
    UNIQUE(bundle_id, product_id, variant_id)
);
COMMENT ON TABLE bundle_items IS 'Products included in a bundle';
CREATE INDEX idx_bundle_items_bundle ON bundle_items(bundle_id);

-- -----------------------------------------------------------
-- VIEW: v_product_inventory_summary
-- -----------------------------------------------------------
CREATE OR REPLACE VIEW v_product_inventory_summary AS
SELECT
    p.id            AS product_id,
    p.name          AS product_name,
    p.sku,
    p.base_price,
    p.status,
    b.name          AS brand_name,
    pc.name         AS category_name,
    COALESCE(SUM(i.quantity), 0)     AS total_stock,
    COALESCE(SUM(i.reserved_qty), 0) AS total_reserved,
    COALESCE(SUM(i.quantity) - SUM(i.reserved_qty), 0) AS available_stock,
    COUNT(DISTINCT i.warehouse_id)   AS warehouse_count
FROM products p
LEFT JOIN brands b              ON b.id = p.brand_id
LEFT JOIN product_categories pc ON pc.id = p.category_id
LEFT JOIN inventory i           ON i.product_id = p.id
GROUP BY p.id, p.name, p.sku, p.base_price, p.status, b.name, pc.name;

COMMENT ON VIEW v_product_inventory_summary IS 'Product info with aggregated inventory across all warehouses';

-- -----------------------------------------------------------
-- VIEW: v_low_stock_alerts
-- -----------------------------------------------------------
CREATE OR REPLACE VIEW v_low_stock_alerts AS
SELECT
    p.id   AS product_id,
    p.name AS product_name,
    p.sku,
    w.name AS warehouse_name,
    i.quantity,
    i.reserved_qty,
    i.reorder_point,
    i.reorder_qty
FROM inventory i
JOIN products p   ON p.id = i.product_id
JOIN warehouses w ON w.id = i.warehouse_id
WHERE i.quantity <= i.reorder_point
  AND p.status = 'active';

COMMENT ON VIEW v_low_stock_alerts IS 'Products that have fallen below their reorder point';
