-- ============================================================
-- 01_users.sql - Users & Permissions Module (~15 tables)
-- ============================================================

-- -----------------------------------------------------------
-- 1. departments
-- -----------------------------------------------------------
CREATE TABLE departments (
    id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name        VARCHAR(120) NOT NULL,
    code        VARCHAR(30)  NOT NULL UNIQUE,
    description TEXT,
    is_active   BOOLEAN      NOT NULL DEFAULT TRUE,
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    updated_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE departments IS 'Company departments / business units';

-- -----------------------------------------------------------
-- 2. department_hierarchy
-- -----------------------------------------------------------
CREATE TABLE department_hierarchy (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    department_id   UUID NOT NULL REFERENCES departments(id) ON DELETE CASCADE,
    parent_id       UUID REFERENCES departments(id) ON DELETE SET NULL,
    depth           INT  NOT NULL DEFAULT 0 CHECK (depth >= 0),
    path            TEXT NOT NULL DEFAULT '/',
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE department_hierarchy IS 'Adjacency + materialized path for department tree';
CREATE INDEX idx_dept_hierarchy_parent ON department_hierarchy(parent_id);
CREATE INDEX idx_dept_hierarchy_dept   ON department_hierarchy(department_id);

-- -----------------------------------------------------------
-- 3. users
-- -----------------------------------------------------------
CREATE TABLE users (
    id             UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    email          VARCHAR(255) NOT NULL UNIQUE,
    username       VARCHAR(60)  NOT NULL UNIQUE,
    password_hash  VARCHAR(255) NOT NULL,
    phone          VARCHAR(30),
    is_active      BOOLEAN      NOT NULL DEFAULT TRUE,
    is_verified    BOOLEAN      NOT NULL DEFAULT FALSE,
    last_login_at  TIMESTAMPTZ,
    created_at     TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    updated_at     TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE users IS 'Core user accounts for authentication';
COMMENT ON COLUMN users.password_hash IS 'bcrypt / argon2 hashed password';
CREATE INDEX idx_users_email    ON users(email);
CREATE INDEX idx_users_username ON users(username);

-- -----------------------------------------------------------
-- 4. user_profiles
-- -----------------------------------------------------------
CREATE TABLE user_profiles (
    id            UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id       UUID NOT NULL UNIQUE REFERENCES users(id) ON DELETE CASCADE,
    first_name    VARCHAR(80),
    last_name     VARCHAR(80),
    display_name  VARCHAR(120),
    avatar_url    TEXT,
    bio           TEXT,
    date_of_birth DATE,
    gender        VARCHAR(20) CHECK (gender IN ('male','female','non_binary','other','prefer_not_to_say')),
    locale        VARCHAR(10) DEFAULT 'en_US',
    timezone      VARCHAR(50) DEFAULT 'UTC',
    metadata      JSONB DEFAULT '{}',
    created_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at    TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE user_profiles IS 'Extended profile information for users';

-- -----------------------------------------------------------
-- 5. user_addresses
-- -----------------------------------------------------------
CREATE TABLE user_addresses (
    id            UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id       UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    label         VARCHAR(50) DEFAULT 'home' CHECK (label IN ('home','work','billing','shipping','other')),
    address_line1 VARCHAR(255) NOT NULL,
    address_line2 VARCHAR(255),
    city          VARCHAR(120) NOT NULL,
    state         VARCHAR(120),
    postal_code   VARCHAR(20),
    country_code  CHAR(2)      NOT NULL,
    is_default    BOOLEAN      NOT NULL DEFAULT FALSE,
    created_at    TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    updated_at    TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE user_addresses IS 'User postal / shipping addresses';
CREATE INDEX idx_user_addresses_user ON user_addresses(user_id);

-- -----------------------------------------------------------
-- 6. user_preferences
-- -----------------------------------------------------------
CREATE TABLE user_preferences (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id         UUID NOT NULL UNIQUE REFERENCES users(id) ON DELETE CASCADE,
    newsletter      BOOLEAN NOT NULL DEFAULT TRUE,
    sms_marketing   BOOLEAN NOT NULL DEFAULT FALSE,
    push_enabled    BOOLEAN NOT NULL DEFAULT TRUE,
    theme           VARCHAR(20) DEFAULT 'system' CHECK (theme IN ('light','dark','system')),
    language        VARCHAR(10) DEFAULT 'en',
    preferences     JSONB DEFAULT '{}',
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE user_preferences IS 'Per-user notification and display preferences';

-- -----------------------------------------------------------
-- 7. roles
-- -----------------------------------------------------------
CREATE TABLE roles (
    id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name        VARCHAR(60)  NOT NULL UNIQUE,
    description TEXT,
    is_system   BOOLEAN      NOT NULL DEFAULT FALSE,
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    updated_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE roles IS 'Named authorization roles (admin, editor, viewer …)';

-- -----------------------------------------------------------
-- 8. permissions
-- -----------------------------------------------------------
CREATE TABLE permissions (
    id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    resource    VARCHAR(120) NOT NULL,
    action      VARCHAR(60)  NOT NULL,
    description TEXT,
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    UNIQUE(resource, action)
);
COMMENT ON TABLE permissions IS 'Granular resource+action permission definitions';

-- -----------------------------------------------------------
-- 9. role_permissions
-- -----------------------------------------------------------
CREATE TABLE role_permissions (
    id            UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    role_id       UUID NOT NULL REFERENCES roles(id) ON DELETE CASCADE,
    permission_id UUID NOT NULL REFERENCES permissions(id) ON DELETE CASCADE,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE(role_id, permission_id)
);
COMMENT ON TABLE role_permissions IS 'Many-to-many: roles ↔ permissions';
CREATE INDEX idx_role_perms_role ON role_permissions(role_id);

-- -----------------------------------------------------------
-- 10. user_roles
-- -----------------------------------------------------------
CREATE TABLE user_roles (
    id         UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id    UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    role_id    UUID NOT NULL REFERENCES roles(id) ON DELETE CASCADE,
    granted_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    granted_by UUID REFERENCES users(id),
    UNIQUE(user_id, role_id)
);
COMMENT ON TABLE user_roles IS 'Many-to-many: users ↔ roles';
CREATE INDEX idx_user_roles_user ON user_roles(user_id);

-- -----------------------------------------------------------
-- 11. employees
-- -----------------------------------------------------------
CREATE TABLE employees (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id         UUID NOT NULL UNIQUE REFERENCES users(id) ON DELETE CASCADE,
    department_id   UUID REFERENCES departments(id) ON DELETE SET NULL,
    employee_number VARCHAR(30) NOT NULL UNIQUE,
    job_title       VARCHAR(120),
    manager_id      UUID REFERENCES employees(id),
    hire_date       DATE NOT NULL,
    termination_date DATE,
    status          VARCHAR(20) NOT NULL DEFAULT 'active' CHECK (status IN ('active','on_leave','terminated','suspended')),
    salary          NUMERIC(12,2) CHECK (salary >= 0),
    currency        CHAR(3) DEFAULT 'USD',
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE employees IS 'Employee records linked to user accounts';
CREATE INDEX idx_employees_dept    ON employees(department_id);
CREATE INDEX idx_employees_manager ON employees(manager_id);

-- -----------------------------------------------------------
-- 12. employee_contracts
-- -----------------------------------------------------------
CREATE TABLE employee_contracts (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    employee_id     UUID NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
    contract_type   VARCHAR(30) NOT NULL CHECK (contract_type IN ('full_time','part_time','contractor','intern','temporary')),
    start_date      DATE NOT NULL,
    end_date        DATE,
    base_salary     NUMERIC(12,2) NOT NULL CHECK (base_salary >= 0),
    currency        CHAR(3) DEFAULT 'USD',
    terms           JSONB DEFAULT '{}',
    document_url    TEXT,
    signed_at       TIMESTAMPTZ,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CHECK (end_date IS NULL OR end_date > start_date)
);
COMMENT ON TABLE employee_contracts IS 'Employment contract records';
CREATE INDEX idx_emp_contracts_emp ON employee_contracts(employee_id);

-- -----------------------------------------------------------
-- 13. login_logs
-- -----------------------------------------------------------
CREATE TABLE login_logs (
    id         UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id    UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    ip_address INET,
    user_agent TEXT,
    status     VARCHAR(20) NOT NULL CHECK (status IN ('success','failed','blocked','mfa_required')),
    failure_reason VARCHAR(120),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE login_logs IS 'Audit trail of login attempts';
CREATE INDEX idx_login_logs_user ON login_logs(user_id);
CREATE INDEX idx_login_logs_time ON login_logs(created_at);

-- -----------------------------------------------------------
-- 14. user_sessions
-- -----------------------------------------------------------
CREATE TABLE user_sessions (
    id            UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id       UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    token_hash    VARCHAR(255) NOT NULL UNIQUE,
    ip_address    INET,
    user_agent    TEXT,
    is_active     BOOLEAN     NOT NULL DEFAULT TRUE,
    expires_at    TIMESTAMPTZ NOT NULL,
    last_active_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_at    TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE user_sessions IS 'Active user sessions / refresh tokens';
CREATE INDEX idx_sessions_user    ON user_sessions(user_id);
CREATE INDEX idx_sessions_expires ON user_sessions(expires_at);

-- -----------------------------------------------------------
-- 15. password_reset_tokens
-- -----------------------------------------------------------
CREATE TABLE password_reset_tokens (
    id         UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id    UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    token_hash VARCHAR(255) NOT NULL UNIQUE,
    is_used    BOOLEAN     NOT NULL DEFAULT FALSE,
    expires_at TIMESTAMPTZ NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE password_reset_tokens IS 'One-time password reset tokens';
CREATE INDEX idx_pw_reset_user ON password_reset_tokens(user_id);

-- -----------------------------------------------------------
-- VIEW: v_user_full_profile
-- -----------------------------------------------------------
CREATE OR REPLACE VIEW v_user_full_profile AS
SELECT
    u.id,
    u.email,
    u.username,
    u.is_active,
    u.is_verified,
    u.last_login_at,
    p.first_name,
    p.last_name,
    p.display_name,
    p.avatar_url,
    p.timezone,
    e.employee_number,
    e.job_title,
    e.status AS employment_status,
    d.name   AS department_name
FROM users u
LEFT JOIN user_profiles p  ON p.user_id = u.id
LEFT JOIN employees e      ON e.user_id = u.id
LEFT JOIN departments d    ON d.id = e.department_id;

COMMENT ON VIEW v_user_full_profile IS 'Consolidated user + profile + employee + department info';

-- -----------------------------------------------------------
-- VIEW: v_user_permissions
-- -----------------------------------------------------------
CREATE OR REPLACE VIEW v_user_permissions AS
SELECT
    u.id   AS user_id,
    u.email,
    r.name AS role_name,
    pm.resource,
    pm.action
FROM users u
JOIN user_roles ur       ON ur.user_id = u.id
JOIN roles r             ON r.id = ur.role_id
JOIN role_permissions rp ON rp.role_id = r.id
JOIN permissions pm      ON pm.id = rp.permission_id;

COMMENT ON VIEW v_user_permissions IS 'Flat list of every permission each user holds through their roles';
