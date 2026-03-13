-- ============================================================
-- 06_analytics.sql - Analytics & Logs Module (~15 tables)
-- ============================================================

-- -----------------------------------------------------------
-- 1. page_views
-- -----------------------------------------------------------
CREATE TABLE page_views (
    id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id     UUID REFERENCES users(id) ON DELETE SET NULL,
    session_id  VARCHAR(128),
    url         TEXT NOT NULL,
    referrer    TEXT,
    utm_source  VARCHAR(120),
    utm_medium  VARCHAR(120),
    utm_campaign VARCHAR(120),
    ip_address  INET,
    user_agent  TEXT,
    device_type VARCHAR(20) CHECK (device_type IS NULL OR device_type IN ('desktop','mobile','tablet')),
    country_code CHAR(2),
    duration_ms INT CHECK (duration_ms IS NULL OR duration_ms >= 0),
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE page_views IS 'Raw page view events for web analytics';
CREATE INDEX idx_page_views_user    ON page_views(user_id);
CREATE INDEX idx_page_views_session ON page_views(session_id);
CREATE INDEX idx_page_views_time    ON page_views(created_at);

-- -----------------------------------------------------------
-- 2. search_logs
-- -----------------------------------------------------------
CREATE TABLE search_logs (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id         UUID REFERENCES users(id) ON DELETE SET NULL,
    session_id      VARCHAR(128),
    query           TEXT NOT NULL,
    filters         JSONB DEFAULT '{}',
    result_count    INT CHECK (result_count IS NULL OR result_count >= 0),
    clicked_product_id UUID REFERENCES products(id) ON DELETE SET NULL,
    clicked_position INT,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE search_logs IS 'Site search queries and click-through data';
CREATE INDEX idx_search_logs_user ON search_logs(user_id);
CREATE INDEX idx_search_logs_time ON search_logs(created_at);

-- -----------------------------------------------------------
-- 3. product_view_logs
-- -----------------------------------------------------------
CREATE TABLE product_view_logs (
    id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id     UUID REFERENCES users(id) ON DELETE SET NULL,
    product_id  UUID NOT NULL REFERENCES products(id) ON DELETE CASCADE,
    session_id  VARCHAR(128),
    source      VARCHAR(60),
    duration_ms INT CHECK (duration_ms IS NULL OR duration_ms >= 0),
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE product_view_logs IS 'Individual product detail page views';
CREATE INDEX idx_product_views_product ON product_view_logs(product_id);
CREATE INDEX idx_product_views_user    ON product_view_logs(user_id);
CREATE INDEX idx_product_views_time    ON product_view_logs(created_at);

-- -----------------------------------------------------------
-- 4. audit_logs
-- -----------------------------------------------------------
CREATE TABLE audit_logs (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id         UUID REFERENCES users(id) ON DELETE SET NULL,
    action          VARCHAR(60) NOT NULL,
    entity_type     VARCHAR(60) NOT NULL,
    entity_id       UUID,
    old_values      JSONB,
    new_values      JSONB,
    ip_address      INET,
    user_agent      TEXT,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE audit_logs IS 'Immutable audit trail for data changes';
CREATE INDEX idx_audit_logs_user   ON audit_logs(user_id);
CREATE INDEX idx_audit_logs_entity ON audit_logs(entity_type, entity_id);
CREATE INDEX idx_audit_logs_time   ON audit_logs(created_at);

-- -----------------------------------------------------------
-- 5. api_request_logs
-- -----------------------------------------------------------
CREATE TABLE api_request_logs (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    method          VARCHAR(10) NOT NULL,
    path            TEXT NOT NULL,
    query_params    JSONB,
    status_code     SMALLINT NOT NULL,
    response_time_ms INT NOT NULL CHECK (response_time_ms >= 0),
    user_id         UUID REFERENCES users(id) ON DELETE SET NULL,
    ip_address      INET,
    user_agent      TEXT,
    request_body_size INT,
    response_body_size INT,
    error_message   TEXT,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE api_request_logs IS 'HTTP API request/response logging';
CREATE INDEX idx_api_logs_path   ON api_request_logs(path);
CREATE INDEX idx_api_logs_status ON api_request_logs(status_code);
CREATE INDEX idx_api_logs_time   ON api_request_logs(created_at);

-- -----------------------------------------------------------
-- 6. error_logs
-- -----------------------------------------------------------
CREATE TABLE error_logs (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    severity        VARCHAR(10) NOT NULL CHECK (severity IN ('debug','info','warning','error','critical')),
    source          VARCHAR(120) NOT NULL,
    message         TEXT NOT NULL,
    stack_trace     TEXT,
    context         JSONB DEFAULT '{}',
    user_id         UUID REFERENCES users(id) ON DELETE SET NULL,
    request_id      UUID,
    resolved        BOOLEAN NOT NULL DEFAULT FALSE,
    resolved_by     UUID REFERENCES users(id),
    resolved_at     TIMESTAMPTZ,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE error_logs IS 'Application error and exception logging';
CREATE INDEX idx_error_logs_severity ON error_logs(severity);
CREATE INDEX idx_error_logs_source   ON error_logs(source);
CREATE INDEX idx_error_logs_time     ON error_logs(created_at);

-- -----------------------------------------------------------
-- 7. report_daily_sales
-- -----------------------------------------------------------
CREATE TABLE report_daily_sales (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    report_date     DATE NOT NULL,
    total_orders    INT NOT NULL DEFAULT 0,
    total_revenue   NUMERIC(16,2) NOT NULL DEFAULT 0,
    total_items_sold INT NOT NULL DEFAULT 0,
    avg_order_value NUMERIC(12,2),
    new_customers   INT NOT NULL DEFAULT 0,
    returning_customers INT NOT NULL DEFAULT 0,
    refund_count    INT NOT NULL DEFAULT 0,
    refund_amount   NUMERIC(14,2) NOT NULL DEFAULT 0,
    currency        CHAR(3) DEFAULT 'USD',
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE(report_date, currency)
);
COMMENT ON TABLE report_daily_sales IS 'Pre-aggregated daily sales report';
CREATE INDEX idx_daily_sales_date ON report_daily_sales(report_date);

-- -----------------------------------------------------------
-- 8. report_monthly_sales
-- -----------------------------------------------------------
CREATE TABLE report_monthly_sales (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    report_year     SMALLINT NOT NULL,
    report_month    SMALLINT NOT NULL CHECK (report_month >= 1 AND report_month <= 12),
    total_orders    INT NOT NULL DEFAULT 0,
    total_revenue   NUMERIC(18,2) NOT NULL DEFAULT 0,
    total_items_sold INT NOT NULL DEFAULT 0,
    avg_order_value NUMERIC(12,2),
    new_customers   INT NOT NULL DEFAULT 0,
    growth_rate     NUMERIC(7,4),
    currency        CHAR(3) DEFAULT 'USD',
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE(report_year, report_month, currency)
);
COMMENT ON TABLE report_monthly_sales IS 'Pre-aggregated monthly sales report';

-- -----------------------------------------------------------
-- 9. report_product_performance
-- -----------------------------------------------------------
CREATE TABLE report_product_performance (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    product_id      UUID NOT NULL REFERENCES products(id) ON DELETE CASCADE,
    report_date     DATE NOT NULL,
    units_sold      INT NOT NULL DEFAULT 0,
    revenue         NUMERIC(14,2) NOT NULL DEFAULT 0,
    views           INT NOT NULL DEFAULT 0,
    cart_adds       INT NOT NULL DEFAULT 0,
    conversion_rate NUMERIC(7,4),
    avg_rating      NUMERIC(3,2),
    return_rate     NUMERIC(5,4),
    currency        CHAR(3) DEFAULT 'USD',
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE(product_id, report_date)
);
COMMENT ON TABLE report_product_performance IS 'Daily product performance aggregates';
CREATE INDEX idx_prod_perf_product ON report_product_performance(product_id);
CREATE INDEX idx_prod_perf_date    ON report_product_performance(report_date);

-- -----------------------------------------------------------
-- 10. report_user_activity
-- -----------------------------------------------------------
CREATE TABLE report_user_activity (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    report_date     DATE NOT NULL,
    total_active_users INT NOT NULL DEFAULT 0,
    new_signups     INT NOT NULL DEFAULT 0,
    total_logins    INT NOT NULL DEFAULT 0,
    total_page_views INT NOT NULL DEFAULT 0,
    total_searches  INT NOT NULL DEFAULT 0,
    total_orders    INT NOT NULL DEFAULT 0,
    avg_session_duration_ms INT,
    bounce_rate     NUMERIC(5,4),
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE(report_date)
);
COMMENT ON TABLE report_user_activity IS 'Daily user engagement and activity metrics';
CREATE INDEX idx_user_activity_date ON report_user_activity(report_date);

-- -----------------------------------------------------------
-- 11. ab_tests
-- -----------------------------------------------------------
CREATE TABLE ab_tests (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name            VARCHAR(200) NOT NULL,
    description     TEXT,
    hypothesis      TEXT,
    metric          VARCHAR(120) NOT NULL,
    status          VARCHAR(20) NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','running','paused','completed','cancelled')),
    traffic_percentage NUMERIC(5,2) DEFAULT 100 CHECK (traffic_percentage > 0 AND traffic_percentage <= 100),
    starts_at       TIMESTAMPTZ,
    ends_at         TIMESTAMPTZ,
    winner_variant_id UUID,
    created_by      UUID REFERENCES users(id),
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE ab_tests IS 'A/B test experiment definitions';
CREATE INDEX idx_ab_tests_status ON ab_tests(status);

-- -----------------------------------------------------------
-- 12. ab_test_variants
-- -----------------------------------------------------------
CREATE TABLE ab_test_variants (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    test_id         UUID NOT NULL REFERENCES ab_tests(id) ON DELETE CASCADE,
    name            VARCHAR(120) NOT NULL,
    description     TEXT,
    is_control      BOOLEAN NOT NULL DEFAULT FALSE,
    traffic_weight  NUMERIC(5,2) DEFAULT 50 CHECK (traffic_weight >= 0 AND traffic_weight <= 100),
    configuration   JSONB DEFAULT '{}',
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE ab_test_variants IS 'Variants (control + treatments) for an A/B test';
CREATE INDEX idx_ab_variants_test ON ab_test_variants(test_id);

-- -----------------------------------------------------------
-- 13. ab_test_results
-- -----------------------------------------------------------
CREATE TABLE ab_test_results (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    test_id         UUID NOT NULL REFERENCES ab_tests(id) ON DELETE CASCADE,
    variant_id      UUID NOT NULL REFERENCES ab_test_variants(id) ON DELETE CASCADE,
    user_id         UUID REFERENCES users(id) ON DELETE SET NULL,
    session_id      VARCHAR(128),
    converted       BOOLEAN NOT NULL DEFAULT FALSE,
    conversion_value NUMERIC(12,2),
    metadata        JSONB DEFAULT '{}',
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE ab_test_results IS 'Individual user participation and conversion in A/B tests';
CREATE INDEX idx_ab_results_test    ON ab_test_results(test_id);
CREATE INDEX idx_ab_results_variant ON ab_test_results(variant_id);

-- -----------------------------------------------------------
-- 14. data_exports
-- -----------------------------------------------------------
CREATE TABLE data_exports (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    requested_by    UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    export_type     VARCHAR(30) NOT NULL CHECK (export_type IN ('orders','customers','products','analytics','financial','full_backup')),
    format          VARCHAR(10) NOT NULL DEFAULT 'csv' CHECK (format IN ('csv','json','xlsx','parquet')),
    filters         JSONB DEFAULT '{}',
    status          VARCHAR(20) NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','processing','completed','failed','expired')),
    file_url        TEXT,
    file_size_bytes BIGINT,
    row_count       INT,
    error_message   TEXT,
    started_at      TIMESTAMPTZ,
    completed_at    TIMESTAMPTZ,
    expires_at      TIMESTAMPTZ,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE data_exports IS 'User-requested data export jobs';
CREATE INDEX idx_data_exports_user   ON data_exports(requested_by);
CREATE INDEX idx_data_exports_status ON data_exports(status);

-- -----------------------------------------------------------
-- 15. system_configs
-- -----------------------------------------------------------
CREATE TABLE system_configs (
    id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    config_key  VARCHAR(120) NOT NULL UNIQUE,
    config_value TEXT NOT NULL,
    value_type  VARCHAR(20) NOT NULL DEFAULT 'string' CHECK (value_type IN ('string','number','boolean','json')),
    description TEXT,
    is_public   BOOLEAN NOT NULL DEFAULT FALSE,
    updated_by  UUID REFERENCES users(id),
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE system_configs IS 'Key-value system configuration store';
CREATE INDEX idx_system_configs_key ON system_configs(config_key);

-- -----------------------------------------------------------
-- VIEW: v_daily_dashboard
-- -----------------------------------------------------------
CREATE OR REPLACE VIEW v_daily_dashboard AS
SELECT
    ds.report_date,
    ds.total_orders,
    ds.total_revenue,
    ds.avg_order_value,
    ds.new_customers,
    ua.total_active_users,
    ua.new_signups,
    ua.total_page_views,
    ua.bounce_rate,
    ds.refund_amount
FROM report_daily_sales ds
LEFT JOIN report_user_activity ua ON ua.report_date = ds.report_date
WHERE ds.currency = 'USD'
ORDER BY ds.report_date DESC;

COMMENT ON VIEW v_daily_dashboard IS 'Combined daily sales and user activity for executive dashboard';

-- -----------------------------------------------------------
-- VIEW: v_api_health
-- -----------------------------------------------------------
CREATE OR REPLACE VIEW v_api_health AS
SELECT
    DATE_TRUNC('hour', created_at) AS hour,
    COUNT(*)                        AS total_requests,
    COUNT(*) FILTER (WHERE status_code >= 500) AS server_errors,
    COUNT(*) FILTER (WHERE status_code >= 400 AND status_code < 500) AS client_errors,
    ROUND(AVG(response_time_ms), 2) AS avg_response_ms,
    PERCENTILE_CONT(0.95) WITHIN GROUP (ORDER BY response_time_ms) AS p95_response_ms,
    PERCENTILE_CONT(0.99) WITHIN GROUP (ORDER BY response_time_ms) AS p99_response_ms
FROM api_request_logs
GROUP BY DATE_TRUNC('hour', created_at)
ORDER BY hour DESC;

COMMENT ON VIEW v_api_health IS 'Hourly API health metrics (errors, latency percentiles)';
