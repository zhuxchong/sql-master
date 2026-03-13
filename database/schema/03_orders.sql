-- ============================================================
-- 03_orders.sql - Orders & Payments Module (~20 tables)
-- ============================================================

-- -----------------------------------------------------------
-- 1. shopping_cart
-- -----------------------------------------------------------
CREATE TABLE shopping_cart (
    id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id     UUID REFERENCES users(id) ON DELETE SET NULL,
    session_id  VARCHAR(128),
    currency    CHAR(3) DEFAULT 'USD',
    status      VARCHAR(20) NOT NULL DEFAULT 'active' CHECK (status IN ('active','merged','converted','abandoned')),
    expires_at  TIMESTAMPTZ,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE shopping_cart IS 'User or guest shopping carts';
CREATE INDEX idx_cart_user    ON shopping_cart(user_id);
CREATE INDEX idx_cart_session ON shopping_cart(session_id);

-- -----------------------------------------------------------
-- 2. cart_items
-- -----------------------------------------------------------
CREATE TABLE cart_items (
    id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    cart_id     UUID NOT NULL REFERENCES shopping_cart(id) ON DELETE CASCADE,
    product_id  UUID NOT NULL REFERENCES products(id) ON DELETE CASCADE,
    variant_id  UUID REFERENCES sku_variants(id) ON DELETE SET NULL,
    quantity    INT  NOT NULL DEFAULT 1 CHECK (quantity > 0),
    unit_price  NUMERIC(12,2) NOT NULL CHECK (unit_price >= 0),
    added_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE(cart_id, product_id, variant_id)
);
COMMENT ON TABLE cart_items IS 'Line items in a shopping cart';
CREATE INDEX idx_cart_items_cart ON cart_items(cart_id);

-- -----------------------------------------------------------
-- 3. payment_methods
-- -----------------------------------------------------------
CREATE TABLE payment_methods (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id         UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    method_type     VARCHAR(30) NOT NULL CHECK (method_type IN ('credit_card','debit_card','paypal','bank_transfer','crypto','apple_pay','google_pay')),
    provider        VARCHAR(60),
    last_four       VARCHAR(4),
    expiry_month    SMALLINT CHECK (expiry_month IS NULL OR (expiry_month >= 1 AND expiry_month <= 12)),
    expiry_year     SMALLINT,
    cardholder_name VARCHAR(120),
    billing_address_id UUID REFERENCES user_addresses(id) ON DELETE SET NULL,
    is_default      BOOLEAN     NOT NULL DEFAULT FALSE,
    token           TEXT,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE payment_methods IS 'Saved payment methods per user (tokenized)';
CREATE INDEX idx_payment_methods_user ON payment_methods(user_id);

-- -----------------------------------------------------------
-- 4. delivery_addresses
-- -----------------------------------------------------------
CREATE TABLE delivery_addresses (
    id            UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id       UUID REFERENCES users(id) ON DELETE SET NULL,
    recipient_name VARCHAR(120) NOT NULL,
    phone         VARCHAR(30),
    address_line1 VARCHAR(255) NOT NULL,
    address_line2 VARCHAR(255),
    city          VARCHAR(120) NOT NULL,
    state         VARCHAR(120),
    postal_code   VARCHAR(20),
    country_code  CHAR(2) NOT NULL,
    instructions  TEXT,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE delivery_addresses IS 'Delivery addresses captured at order time';

-- -----------------------------------------------------------
-- 5. orders
-- -----------------------------------------------------------
CREATE TABLE orders (
    id                UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    order_number      VARCHAR(30)   NOT NULL UNIQUE,
    user_id           UUID          NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
    delivery_address_id UUID REFERENCES delivery_addresses(id),
    status            VARCHAR(30)   NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','confirmed','processing','shipped','delivered','cancelled','refunded')),
    subtotal          NUMERIC(14,2) NOT NULL CHECK (subtotal >= 0),
    discount_total    NUMERIC(14,2) NOT NULL DEFAULT 0 CHECK (discount_total >= 0),
    tax_total         NUMERIC(14,2) NOT NULL DEFAULT 0 CHECK (tax_total >= 0),
    shipping_total    NUMERIC(14,2) NOT NULL DEFAULT 0 CHECK (shipping_total >= 0),
    grand_total       NUMERIC(14,2) NOT NULL CHECK (grand_total >= 0),
    currency          CHAR(3)       DEFAULT 'USD',
    payment_status    VARCHAR(20)   NOT NULL DEFAULT 'unpaid' CHECK (payment_status IN ('unpaid','partial','paid','refunded')),
    notes             TEXT,
    metadata          JSONB         DEFAULT '{}',
    placed_at         TIMESTAMPTZ   NOT NULL DEFAULT NOW(),
    confirmed_at      TIMESTAMPTZ,
    shipped_at        TIMESTAMPTZ,
    delivered_at      TIMESTAMPTZ,
    cancelled_at      TIMESTAMPTZ,
    created_at        TIMESTAMPTZ   NOT NULL DEFAULT NOW(),
    updated_at        TIMESTAMPTZ   NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE orders IS 'Customer orders';
COMMENT ON COLUMN orders.grand_total IS 'subtotal - discount_total + tax_total + shipping_total';
CREATE INDEX idx_orders_user   ON orders(user_id);
CREATE INDEX idx_orders_status ON orders(status);
CREATE INDEX idx_orders_placed ON orders(placed_at);
CREATE INDEX idx_orders_number ON orders(order_number);

-- -----------------------------------------------------------
-- 6. order_items
-- -----------------------------------------------------------
CREATE TABLE order_items (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    order_id        UUID NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
    product_id      UUID NOT NULL REFERENCES products(id) ON DELETE RESTRICT,
    variant_id      UUID REFERENCES sku_variants(id),
    product_name    VARCHAR(255) NOT NULL,
    sku             VARCHAR(60)  NOT NULL,
    quantity        INT          NOT NULL CHECK (quantity > 0),
    unit_price      NUMERIC(12,2) NOT NULL CHECK (unit_price >= 0),
    discount_amount NUMERIC(12,2) NOT NULL DEFAULT 0 CHECK (discount_amount >= 0),
    tax_amount      NUMERIC(12,2) NOT NULL DEFAULT 0 CHECK (tax_amount >= 0),
    line_total      NUMERIC(14,2) NOT NULL CHECK (line_total >= 0),
    metadata        JSONB DEFAULT '{}',
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE order_items IS 'Individual line items within an order';
CREATE INDEX idx_order_items_order   ON order_items(order_id);
CREATE INDEX idx_order_items_product ON order_items(product_id);

-- -----------------------------------------------------------
-- 7. order_status_history
-- -----------------------------------------------------------
CREATE TABLE order_status_history (
    id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    order_id    UUID NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
    old_status  VARCHAR(30),
    new_status  VARCHAR(30) NOT NULL,
    changed_by  UUID REFERENCES users(id),
    reason      TEXT,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE order_status_history IS 'Audit trail of order status transitions';
CREATE INDEX idx_order_status_order ON order_status_history(order_id);

-- -----------------------------------------------------------
-- 8. order_discounts
-- -----------------------------------------------------------
CREATE TABLE order_discounts (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    order_id        UUID NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
    discount_type   VARCHAR(30) NOT NULL CHECK (discount_type IN ('coupon','promotion','manual','loyalty','bundle')),
    reference_id    UUID,
    description     VARCHAR(255),
    discount_amount NUMERIC(12,2) NOT NULL CHECK (discount_amount >= 0),
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE order_discounts IS 'Discounts applied to an order';
CREATE INDEX idx_order_discounts_order ON order_discounts(order_id);

-- -----------------------------------------------------------
-- 9. order_notes
-- -----------------------------------------------------------
CREATE TABLE order_notes (
    id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    order_id    UUID NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
    author_id   UUID REFERENCES users(id),
    note_type   VARCHAR(20) DEFAULT 'internal' CHECK (note_type IN ('internal','customer','system')),
    content     TEXT NOT NULL,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE order_notes IS 'Internal or customer-facing notes on orders';
CREATE INDEX idx_order_notes_order ON order_notes(order_id);

-- -----------------------------------------------------------
-- 10. order_splits
-- -----------------------------------------------------------
CREATE TABLE order_splits (
    id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    order_id    UUID NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
    warehouse_id UUID REFERENCES warehouses(id),
    status      VARCHAR(30) NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','processing','shipped','delivered')),
    tracking_number VARCHAR(120),
    shipped_at  TIMESTAMPTZ,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE order_splits IS 'Sub-shipments when an order ships from multiple warehouses';
CREATE INDEX idx_order_splits_order ON order_splits(order_id);

-- -----------------------------------------------------------
-- 11. split_items
-- -----------------------------------------------------------
CREATE TABLE split_items (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    split_id        UUID NOT NULL REFERENCES order_splits(id) ON DELETE CASCADE,
    order_item_id   UUID NOT NULL REFERENCES order_items(id) ON DELETE CASCADE,
    quantity        INT  NOT NULL CHECK (quantity > 0),
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE split_items IS 'Which order items are included in which split shipment';
CREATE INDEX idx_split_items_split ON split_items(split_id);

-- -----------------------------------------------------------
-- 12. payments
-- -----------------------------------------------------------
CREATE TABLE payments (
    id                  UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    order_id            UUID NOT NULL REFERENCES orders(id) ON DELETE RESTRICT,
    payment_method_id   UUID REFERENCES payment_methods(id),
    amount              NUMERIC(14,2) NOT NULL CHECK (amount > 0),
    currency            CHAR(3) DEFAULT 'USD',
    status              VARCHAR(20) NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','processing','completed','failed','cancelled')),
    gateway             VARCHAR(60),
    gateway_txn_id      VARCHAR(255),
    gateway_response    JSONB DEFAULT '{}',
    paid_at             TIMESTAMPTZ,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE payments IS 'Payment transactions for orders';
CREATE INDEX idx_payments_order  ON payments(order_id);
CREATE INDEX idx_payments_status ON payments(status);

-- -----------------------------------------------------------
-- 13. refunds
-- -----------------------------------------------------------
CREATE TABLE refunds (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    order_id        UUID NOT NULL REFERENCES orders(id) ON DELETE RESTRICT,
    payment_id      UUID REFERENCES payments(id),
    amount          NUMERIC(14,2) NOT NULL CHECK (amount > 0),
    currency        CHAR(3) DEFAULT 'USD',
    reason          TEXT NOT NULL,
    status          VARCHAR(20) NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','approved','processed','rejected')),
    processed_by    UUID REFERENCES users(id),
    gateway_refund_id VARCHAR(255),
    processed_at    TIMESTAMPTZ,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE refunds IS 'Refund requests and their processing status';
CREATE INDEX idx_refunds_order ON refunds(order_id);

-- -----------------------------------------------------------
-- 14. refund_items
-- -----------------------------------------------------------
CREATE TABLE refund_items (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    refund_id       UUID NOT NULL REFERENCES refunds(id) ON DELETE CASCADE,
    order_item_id   UUID NOT NULL REFERENCES order_items(id) ON DELETE RESTRICT,
    quantity        INT NOT NULL CHECK (quantity > 0),
    amount          NUMERIC(12,2) NOT NULL CHECK (amount >= 0),
    reason          TEXT,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE refund_items IS 'Individual items within a refund';
CREATE INDEX idx_refund_items_refund ON refund_items(refund_id);

-- -----------------------------------------------------------
-- 15. order_returns
-- -----------------------------------------------------------
CREATE TABLE order_returns (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    order_id        UUID NOT NULL REFERENCES orders(id) ON DELETE RESTRICT,
    user_id         UUID NOT NULL REFERENCES users(id),
    status          VARCHAR(20) NOT NULL DEFAULT 'requested' CHECK (status IN ('requested','approved','received','inspected','completed','rejected')),
    return_reason   VARCHAR(60) NOT NULL CHECK (return_reason IN ('defective','wrong_item','not_as_described','changed_mind','damaged_in_transit','other')),
    description     TEXT,
    tracking_number VARCHAR(120),
    refund_id       UUID REFERENCES refunds(id),
    requested_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    received_at     TIMESTAMPTZ,
    completed_at    TIMESTAMPTZ,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE order_returns IS 'Return merchandise authorization (RMA) records';
CREATE INDEX idx_order_returns_order ON order_returns(order_id);

-- -----------------------------------------------------------
-- 16. return_items
-- -----------------------------------------------------------
CREATE TABLE return_items (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    return_id       UUID NOT NULL REFERENCES order_returns(id) ON DELETE CASCADE,
    order_item_id   UUID NOT NULL REFERENCES order_items(id) ON DELETE RESTRICT,
    quantity        INT NOT NULL CHECK (quantity > 0),
    condition       VARCHAR(30) DEFAULT 'unopened' CHECK (condition IN ('unopened','like_new','used','damaged')),
    inspection_notes TEXT,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE return_items IS 'Individual items in a return request';
CREATE INDEX idx_return_items_return ON return_items(return_id);

-- -----------------------------------------------------------
-- 17. shipping_orders
-- -----------------------------------------------------------
CREATE TABLE shipping_orders (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    order_id        UUID NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
    carrier         VARCHAR(60) NOT NULL,
    service_level   VARCHAR(60),
    tracking_number VARCHAR(120),
    label_url       TEXT,
    estimated_delivery TIMESTAMPTZ,
    shipped_at      TIMESTAMPTZ,
    delivered_at    TIMESTAMPTZ,
    weight_kg       NUMERIC(8,3),
    cost            NUMERIC(10,2) CHECK (cost IS NULL OR cost >= 0),
    currency        CHAR(3) DEFAULT 'USD',
    status          VARCHAR(20) NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','label_created','in_transit','out_for_delivery','delivered','exception','returned')),
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE shipping_orders IS 'Shipping / carrier records per order';
CREATE INDEX idx_shipping_orders_order ON shipping_orders(order_id);

-- -----------------------------------------------------------
-- 18. shipping_tracking
-- -----------------------------------------------------------
CREATE TABLE shipping_tracking (
    id                  UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    shipping_order_id   UUID NOT NULL REFERENCES shipping_orders(id) ON DELETE CASCADE,
    status              VARCHAR(60) NOT NULL,
    location            VARCHAR(255),
    description         TEXT,
    event_at            TIMESTAMPTZ NOT NULL,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE shipping_tracking IS 'Chronological tracking events for a shipment';
CREATE INDEX idx_shipping_tracking_ship ON shipping_tracking(shipping_order_id);

-- -----------------------------------------------------------
-- 19. invoices
-- -----------------------------------------------------------
CREATE TABLE invoices (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    order_id        UUID NOT NULL REFERENCES orders(id) ON DELETE RESTRICT,
    invoice_number  VARCHAR(30) NOT NULL UNIQUE,
    status          VARCHAR(20) NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','issued','paid','overdue','cancelled','void')),
    subtotal        NUMERIC(14,2) NOT NULL,
    tax_total       NUMERIC(14,2) NOT NULL DEFAULT 0,
    grand_total     NUMERIC(14,2) NOT NULL,
    currency        CHAR(3) DEFAULT 'USD',
    issued_at       TIMESTAMPTZ,
    due_at          TIMESTAMPTZ,
    paid_at         TIMESTAMPTZ,
    notes           TEXT,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE invoices IS 'Invoices generated from orders';
CREATE INDEX idx_invoices_order ON invoices(order_id);

-- -----------------------------------------------------------
-- 20. invoice_items
-- -----------------------------------------------------------
CREATE TABLE invoice_items (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    invoice_id      UUID NOT NULL REFERENCES invoices(id) ON DELETE CASCADE,
    description     VARCHAR(255) NOT NULL,
    quantity        INT NOT NULL CHECK (quantity > 0),
    unit_price      NUMERIC(12,2) NOT NULL,
    tax_rate        NUMERIC(5,4) DEFAULT 0,
    line_total      NUMERIC(14,2) NOT NULL,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE invoice_items IS 'Line items on an invoice';
CREATE INDEX idx_invoice_items_invoice ON invoice_items(invoice_id);

-- -----------------------------------------------------------
-- VIEW: v_order_summary
-- -----------------------------------------------------------
CREATE OR REPLACE VIEW v_order_summary AS
SELECT
    o.id,
    o.order_number,
    o.status,
    o.payment_status,
    o.grand_total,
    o.currency,
    o.placed_at,
    u.email        AS customer_email,
    u.username     AS customer_username,
    COUNT(oi.id)   AS item_count,
    SUM(oi.quantity) AS total_units
FROM orders o
JOIN users u         ON u.id = o.user_id
LEFT JOIN order_items oi ON oi.order_id = o.id
GROUP BY o.id, o.order_number, o.status, o.payment_status, o.grand_total, o.currency, o.placed_at, u.email, u.username;

COMMENT ON VIEW v_order_summary IS 'Order overview with customer info and item counts';

-- -----------------------------------------------------------
-- VIEW: v_revenue_by_status
-- -----------------------------------------------------------
CREATE OR REPLACE VIEW v_revenue_by_status AS
SELECT
    o.status,
    o.currency,
    COUNT(*)               AS order_count,
    SUM(o.grand_total)     AS total_revenue,
    AVG(o.grand_total)     AS avg_order_value,
    MIN(o.placed_at)       AS first_order,
    MAX(o.placed_at)       AS last_order
FROM orders o
GROUP BY o.status, o.currency;

COMMENT ON VIEW v_revenue_by_status IS 'Revenue breakdown by order status and currency';
