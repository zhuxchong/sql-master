-- ============================================================
-- 04_marketing.sql - Marketing & Campaigns Module (~15 tables)
-- ============================================================

-- -----------------------------------------------------------
-- 1. coupons
-- -----------------------------------------------------------
CREATE TABLE coupons (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    code            VARCHAR(50)  NOT NULL UNIQUE,
    name            VARCHAR(120) NOT NULL,
    description     TEXT,
    discount_type   VARCHAR(20)  NOT NULL CHECK (discount_type IN ('percentage','fixed_amount','free_shipping')),
    discount_value  NUMERIC(12,2) NOT NULL CHECK (discount_value >= 0),
    currency        CHAR(3) DEFAULT 'USD',
    min_order_amount NUMERIC(12,2) DEFAULT 0 CHECK (min_order_amount >= 0),
    max_discount_amount NUMERIC(12,2) CHECK (max_discount_amount IS NULL OR max_discount_amount >= 0),
    usage_limit     INT CHECK (usage_limit IS NULL OR usage_limit > 0),
    usage_per_user  INT DEFAULT 1 CHECK (usage_per_user IS NULL OR usage_per_user > 0),
    times_used      INT NOT NULL DEFAULT 0 CHECK (times_used >= 0),
    is_active       BOOLEAN     NOT NULL DEFAULT TRUE,
    starts_at       TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    expires_at      TIMESTAMPTZ,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CHECK (expires_at IS NULL OR expires_at > starts_at)
);
COMMENT ON TABLE coupons IS 'Discount coupon definitions';
CREATE INDEX idx_coupons_code ON coupons(code);

-- -----------------------------------------------------------
-- 2. coupon_rules
-- -----------------------------------------------------------
CREATE TABLE coupon_rules (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    coupon_id       UUID NOT NULL REFERENCES coupons(id) ON DELETE CASCADE,
    rule_type       VARCHAR(30) NOT NULL CHECK (rule_type IN ('category','product','brand','user_group','min_quantity','first_order')),
    rule_operator   VARCHAR(10) NOT NULL DEFAULT 'in' CHECK (rule_operator IN ('in','not_in','eq','gte','lte')),
    rule_value      JSONB NOT NULL,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE coupon_rules IS 'Eligibility rules that constrain coupon usage';
CREATE INDEX idx_coupon_rules_coupon ON coupon_rules(coupon_id);

-- -----------------------------------------------------------
-- 3. coupon_usage
-- -----------------------------------------------------------
CREATE TABLE coupon_usage (
    id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    coupon_id   UUID NOT NULL REFERENCES coupons(id) ON DELETE CASCADE,
    user_id     UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    order_id    UUID NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
    discount_applied NUMERIC(12,2) NOT NULL CHECK (discount_applied >= 0),
    used_at     TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE coupon_usage IS 'Log of each coupon redemption';
CREATE INDEX idx_coupon_usage_coupon ON coupon_usage(coupon_id);
CREATE INDEX idx_coupon_usage_user   ON coupon_usage(user_id);

-- -----------------------------------------------------------
-- 4. promotions
-- -----------------------------------------------------------
CREATE TABLE promotions (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name            VARCHAR(200) NOT NULL,
    slug            VARCHAR(200) NOT NULL UNIQUE,
    description     TEXT,
    promotion_type  VARCHAR(30)  NOT NULL CHECK (promotion_type IN ('buy_x_get_y','percentage_off','fixed_off','bundle_deal','tiered_discount')),
    discount_value  NUMERIC(12,2) NOT NULL CHECK (discount_value >= 0),
    is_active       BOOLEAN      NOT NULL DEFAULT TRUE,
    priority        INT          NOT NULL DEFAULT 0,
    stackable       BOOLEAN      NOT NULL DEFAULT FALSE,
    starts_at       TIMESTAMPTZ  NOT NULL,
    ends_at         TIMESTAMPTZ,
    rules           JSONB        DEFAULT '{}',
    created_at      TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    CHECK (ends_at IS NULL OR ends_at > starts_at)
);
COMMENT ON TABLE promotions IS 'Automated promotional campaigns';
CREATE INDEX idx_promotions_active ON promotions(is_active, starts_at, ends_at);

-- -----------------------------------------------------------
-- 5. promotion_products
-- -----------------------------------------------------------
CREATE TABLE promotion_products (
    id            UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    promotion_id  UUID NOT NULL REFERENCES promotions(id) ON DELETE CASCADE,
    product_id    UUID NOT NULL REFERENCES products(id) ON DELETE CASCADE,
    variant_id    UUID REFERENCES sku_variants(id) ON DELETE CASCADE,
    override_discount NUMERIC(12,2) CHECK (override_discount IS NULL OR override_discount >= 0),
    created_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE(promotion_id, product_id, variant_id)
);
COMMENT ON TABLE promotion_products IS 'Products included in a specific promotion';
CREATE INDEX idx_promo_products_promo ON promotion_products(promotion_id);

-- -----------------------------------------------------------
-- 6. flash_sales
-- -----------------------------------------------------------
CREATE TABLE flash_sales (
    id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name        VARCHAR(200) NOT NULL,
    description TEXT,
    starts_at   TIMESTAMPTZ NOT NULL,
    ends_at     TIMESTAMPTZ NOT NULL,
    is_active   BOOLEAN     NOT NULL DEFAULT TRUE,
    banner_url  TEXT,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CHECK (ends_at > starts_at)
);
COMMENT ON TABLE flash_sales IS 'Time-limited flash sale events';

-- -----------------------------------------------------------
-- 7. flash_sale_items
-- -----------------------------------------------------------
CREATE TABLE flash_sale_items (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    flash_sale_id   UUID NOT NULL REFERENCES flash_sales(id) ON DELETE CASCADE,
    product_id      UUID NOT NULL REFERENCES products(id) ON DELETE CASCADE,
    variant_id      UUID REFERENCES sku_variants(id),
    sale_price      NUMERIC(12,2) NOT NULL CHECK (sale_price >= 0),
    max_quantity    INT CHECK (max_quantity IS NULL OR max_quantity > 0),
    sold_quantity   INT NOT NULL DEFAULT 0 CHECK (sold_quantity >= 0),
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE(flash_sale_id, product_id, variant_id)
);
COMMENT ON TABLE flash_sale_items IS 'Products listed in a flash sale with special pricing';
CREATE INDEX idx_flash_sale_items_sale ON flash_sale_items(flash_sale_id);

-- -----------------------------------------------------------
-- 8. membership_levels
-- -----------------------------------------------------------
CREATE TABLE membership_levels (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name            VARCHAR(60) NOT NULL UNIQUE,
    slug            VARCHAR(60) NOT NULL UNIQUE,
    tier            INT NOT NULL UNIQUE CHECK (tier >= 0),
    min_points      INT NOT NULL DEFAULT 0 CHECK (min_points >= 0),
    color           VARCHAR(20),
    icon_url        TEXT,
    description     TEXT,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE membership_levels IS 'Loyalty tier definitions (Bronze, Silver, Gold …)';

-- -----------------------------------------------------------
-- 9. membership_benefits
-- -----------------------------------------------------------
CREATE TABLE membership_benefits (
    id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    level_id    UUID NOT NULL REFERENCES membership_levels(id) ON DELETE CASCADE,
    benefit_type VARCHAR(30) NOT NULL CHECK (benefit_type IN ('discount','free_shipping','early_access','points_multiplier','exclusive_product','priority_support')),
    value       NUMERIC(10,2),
    description TEXT NOT NULL,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE membership_benefits IS 'Benefits granted at each membership tier';
CREATE INDEX idx_membership_benefits_level ON membership_benefits(level_id);

-- -----------------------------------------------------------
-- 10. user_memberships
-- -----------------------------------------------------------
CREATE TABLE user_memberships (
    id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id     UUID NOT NULL UNIQUE REFERENCES users(id) ON DELETE CASCADE,
    level_id    UUID NOT NULL REFERENCES membership_levels(id),
    joined_at   TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    expires_at  TIMESTAMPTZ,
    is_active   BOOLEAN NOT NULL DEFAULT TRUE,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE user_memberships IS 'Current membership tier for each user';
CREATE INDEX idx_user_memberships_level ON user_memberships(level_id);

-- -----------------------------------------------------------
-- 11. user_points
-- -----------------------------------------------------------
CREATE TABLE user_points (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id         UUID NOT NULL UNIQUE REFERENCES users(id) ON DELETE CASCADE,
    total_earned    INT NOT NULL DEFAULT 0 CHECK (total_earned >= 0),
    total_spent     INT NOT NULL DEFAULT 0 CHECK (total_spent >= 0),
    current_balance INT NOT NULL DEFAULT 0 CHECK (current_balance >= 0),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE user_points IS 'Loyalty points balance per user';

-- -----------------------------------------------------------
-- 12. points_transactions
-- -----------------------------------------------------------
CREATE TABLE points_transactions (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id         UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    transaction_type VARCHAR(20) NOT NULL CHECK (transaction_type IN ('earn','redeem','expire','adjust','bonus')),
    points          INT NOT NULL,
    balance_after   INT NOT NULL CHECK (balance_after >= 0),
    reference_type  VARCHAR(30),
    reference_id    UUID,
    description     VARCHAR(255),
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE points_transactions IS 'Immutable log of loyalty points earned / spent / adjusted';
CREATE INDEX idx_points_txn_user ON points_transactions(user_id);
CREATE INDEX idx_points_txn_time ON points_transactions(created_at);

-- -----------------------------------------------------------
-- 13. email_campaigns
-- -----------------------------------------------------------
CREATE TABLE email_campaigns (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name            VARCHAR(200) NOT NULL,
    subject         VARCHAR(500) NOT NULL,
    from_name       VARCHAR(120),
    from_email      VARCHAR(255),
    html_content    TEXT,
    plain_content   TEXT,
    status          VARCHAR(20) NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','scheduled','sending','sent','cancelled')),
    segment_rules   JSONB DEFAULT '{}',
    scheduled_at    TIMESTAMPTZ,
    sent_at         TIMESTAMPTZ,
    created_by      UUID REFERENCES users(id),
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE email_campaigns IS 'Email marketing campaign definitions';

-- -----------------------------------------------------------
-- 14. campaign_recipients
-- -----------------------------------------------------------
CREATE TABLE campaign_recipients (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    campaign_id     UUID NOT NULL REFERENCES email_campaigns(id) ON DELETE CASCADE,
    user_id         UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    email           VARCHAR(255) NOT NULL,
    status          VARCHAR(20) NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','sent','delivered','opened','clicked','bounced','unsubscribed','complained')),
    sent_at         TIMESTAMPTZ,
    opened_at       TIMESTAMPTZ,
    clicked_at      TIMESTAMPTZ,
    UNIQUE(campaign_id, user_id)
);
COMMENT ON TABLE campaign_recipients IS 'Per-recipient delivery and engagement tracking';
CREATE INDEX idx_campaign_recip_campaign ON campaign_recipients(campaign_id);
CREATE INDEX idx_campaign_recip_status   ON campaign_recipients(status);

-- -----------------------------------------------------------
-- 15. campaign_analytics
-- -----------------------------------------------------------
CREATE TABLE campaign_analytics (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    campaign_id     UUID NOT NULL UNIQUE REFERENCES email_campaigns(id) ON DELETE CASCADE,
    total_sent      INT NOT NULL DEFAULT 0,
    total_delivered  INT NOT NULL DEFAULT 0,
    total_opened    INT NOT NULL DEFAULT 0,
    total_clicked   INT NOT NULL DEFAULT 0,
    total_bounced   INT NOT NULL DEFAULT 0,
    total_unsubscribed INT NOT NULL DEFAULT 0,
    total_complained INT NOT NULL DEFAULT 0,
    open_rate       NUMERIC(5,4),
    click_rate      NUMERIC(5,4),
    bounce_rate     NUMERIC(5,4),
    revenue_attributed NUMERIC(14,2) DEFAULT 0,
    currency        CHAR(3) DEFAULT 'USD',
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE campaign_analytics IS 'Aggregate campaign performance metrics';

-- -----------------------------------------------------------
-- VIEW: v_active_promotions
-- -----------------------------------------------------------
CREATE OR REPLACE VIEW v_active_promotions AS
SELECT
    p.id,
    p.name,
    p.promotion_type,
    p.discount_value,
    p.starts_at,
    p.ends_at,
    p.stackable,
    COUNT(pp.id) AS product_count
FROM promotions p
LEFT JOIN promotion_products pp ON pp.promotion_id = p.id
WHERE p.is_active = TRUE
  AND p.starts_at <= NOW()
  AND (p.ends_at IS NULL OR p.ends_at > NOW())
GROUP BY p.id, p.name, p.promotion_type, p.discount_value, p.starts_at, p.ends_at, p.stackable;

COMMENT ON VIEW v_active_promotions IS 'Currently active promotions with product counts';

-- -----------------------------------------------------------
-- VIEW: v_coupon_effectiveness
-- -----------------------------------------------------------
CREATE OR REPLACE VIEW v_coupon_effectiveness AS
SELECT
    c.id          AS coupon_id,
    c.code,
    c.name,
    c.discount_type,
    c.discount_value,
    c.usage_limit,
    c.times_used,
    CASE WHEN c.usage_limit > 0
         THEN ROUND(c.times_used::NUMERIC / c.usage_limit * 100, 2)
         ELSE NULL
    END AS usage_percentage,
    COALESCE(SUM(cu.discount_applied), 0) AS total_discount_given,
    c.is_active,
    c.starts_at,
    c.expires_at
FROM coupons c
LEFT JOIN coupon_usage cu ON cu.coupon_id = c.id
GROUP BY c.id, c.code, c.name, c.discount_type, c.discount_value, c.usage_limit, c.times_used, c.is_active, c.starts_at, c.expires_at;

COMMENT ON VIEW v_coupon_effectiveness IS 'Coupon usage statistics and effectiveness metrics';
