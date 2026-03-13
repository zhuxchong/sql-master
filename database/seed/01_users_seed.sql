-- ============================================================
-- 01_users_seed.sql - Users & Permissions seed data
-- ============================================================

-- -----------------------------------------------------------
-- Departments (12 departments)
-- -----------------------------------------------------------
INSERT INTO departments (name, code, description) VALUES
('Engineering',    'ENG',  'Software engineering and development'),
('Product',        'PROD', 'Product management and design'),
('Marketing',      'MKT',  'Marketing and growth'),
('Sales',          'SALES','Sales and business development'),
('Finance',        'FIN',  'Finance and accounting'),
('Human Resources','HR',   'People operations'),
('Customer Support','CS',  'Customer service and support'),
('Operations',     'OPS',  'Operations and logistics'),
('Legal',          'LEGAL','Legal and compliance'),
('Data Science',   'DS',   'Data science and analytics'),
('Quality Assurance','QA', 'Testing and quality'),
('Executive',      'EXEC', 'Executive leadership');

-- -----------------------------------------------------------
-- Department hierarchy
-- -----------------------------------------------------------
INSERT INTO department_hierarchy (department_id, parent_id, depth, path)
SELECT d.id, NULL, 0, '/' || d.code
FROM departments d WHERE d.code = 'EXEC';

INSERT INTO department_hierarchy (department_id, parent_id, depth, path)
SELECT d.id, exec.id, 1, '/EXEC/' || d.code
FROM departments d, departments exec
WHERE d.code IN ('ENG','PROD','MKT','SALES','FIN','HR','OPS','LEGAL')
  AND exec.code = 'EXEC';

INSERT INTO department_hierarchy (department_id, parent_id, depth, path)
SELECT d.id, eng.id, 2, '/EXEC/ENG/' || d.code
FROM departments d, departments eng
WHERE d.code IN ('DS','QA')
  AND eng.code = 'ENG';

-- -----------------------------------------------------------
-- Users (10,000)
-- -----------------------------------------------------------
INSERT INTO users (email, username, password_hash, phone, is_active, is_verified, last_login_at, created_at)
SELECT
    'user' || n || '@example.com',
    'user' || n,
    '$2b$12$LJ3m4ys3Lk0TdcEOftVfdu',  -- placeholder bcrypt hash
    CASE WHEN random() < 0.7 THEN '+1' || (1000000000 + floor(random() * 9000000000)::bigint)::text ELSE NULL END,
    CASE WHEN random() < 0.95 THEN TRUE ELSE FALSE END,
    CASE WHEN random() < 0.85 THEN TRUE ELSE FALSE END,
    CASE WHEN random() < 0.8
         THEN NOW() - (random() * INTERVAL '30 days')
         ELSE NULL END,
    NOW() - (random() * INTERVAL '730 days')
FROM generate_series(1, 10000) AS n;

-- -----------------------------------------------------------
-- User profiles (one per user)
-- -----------------------------------------------------------
INSERT INTO user_profiles (user_id, first_name, last_name, display_name, bio, date_of_birth, gender, locale, timezone)
SELECT
    u.id,
    (ARRAY['James','Mary','John','Patricia','Robert','Jennifer','Michael','Linda','David','Elizabeth',
           'William','Barbara','Richard','Susan','Joseph','Jessica','Thomas','Sarah','Charles','Karen',
           'Christopher','Lisa','Daniel','Nancy','Matthew','Betty','Anthony','Margaret','Mark','Sandra',
           'Emma','Olivia','Ava','Isabella','Sophia','Mia','Charlotte','Amelia','Harper','Evelyn'])[1 + floor(random() * 40)::int],
    (ARRAY['Smith','Johnson','Williams','Brown','Jones','Garcia','Miller','Davis','Rodriguez','Martinez',
           'Hernandez','Lopez','Gonzalez','Wilson','Anderson','Thomas','Taylor','Moore','Jackson','Martin',
           'Lee','Perez','Thompson','White','Harris','Sanchez','Clark','Ramirez','Lewis','Robinson',
           'Walker','Young','Allen','King','Wright','Scott','Torres','Nguyen','Hill','Flores'])[1 + floor(random() * 40)::int],
    'User ' || row_number() OVER (ORDER BY u.id),
    CASE WHEN random() < 0.3 THEN 'Passionate about technology and innovation.' ELSE NULL END,
    DATE '1960-01-01' + (random() * (DATE '2005-01-01' - DATE '1960-01-01'))::int,
    (ARRAY['male','female','non_binary','other','prefer_not_to_say'])[1 + floor(random() * 5)::int],
    (ARRAY['en_US','en_GB','zh_CN','ja_JP','ko_KR','es_MX','fr_FR','de_DE','pt_BR','it_IT'])[1 + floor(random() * 10)::int],
    (ARRAY['UTC','America/New_York','America/Los_Angeles','America/Chicago','Europe/London','Europe/Berlin','Asia/Tokyo','Asia/Shanghai','Asia/Seoul','Australia/Sydney'])[1 + floor(random() * 10)::int]
FROM users u;

-- -----------------------------------------------------------
-- User addresses (~15,000 - some users have multiple)
-- -----------------------------------------------------------
INSERT INTO user_addresses (user_id, label, address_line1, address_line2, city, state, postal_code, country_code, is_default)
SELECT
    u.id,
    (ARRAY['home','work','billing','shipping','other'])[1 + floor(random() * 5)::int],
    floor(random() * 9999 + 1)::text || ' ' ||
        (ARRAY['Main St','Oak Ave','Elm Blvd','Cedar Ln','Pine Dr','Maple Rd','Broadway','Park Ave','Washington Blvd','Lincoln Way'])[1 + floor(random() * 10)::int],
    CASE WHEN random() < 0.3 THEN 'Apt ' || floor(random() * 500 + 1)::text ELSE NULL END,
    (ARRAY['New York','Los Angeles','Chicago','Houston','Phoenix','Philadelphia','San Antonio','San Diego','Dallas','San Jose',
           'Austin','Jacksonville','Fort Worth','Columbus','Charlotte','Indianapolis','San Francisco','Seattle','Denver','Nashville'])[1 + floor(random() * 20)::int],
    (ARRAY['NY','CA','IL','TX','AZ','PA','TX','CA','TX','CA','TX','FL','TX','OH','NC','IN','CA','WA','CO','TN'])[1 + floor(random() * 20)::int],
    LPAD(floor(random() * 99999 + 10000)::text, 5, '0'),
    'US',
    addr_num = 1
FROM users u
CROSS JOIN generate_series(1, 1 + floor(random() * 2)::int) AS addr_num
WHERE random() < 0.75;

-- -----------------------------------------------------------
-- User preferences (one per user, ~8000)
-- -----------------------------------------------------------
INSERT INTO user_preferences (user_id, newsletter, sms_marketing, push_enabled, theme, language)
SELECT
    u.id,
    random() < 0.6,
    random() < 0.2,
    random() < 0.7,
    (ARRAY['light','dark','system'])[1 + floor(random() * 3)::int],
    (ARRAY['en','zh','ja','ko','es','fr','de','pt','it','ru'])[1 + floor(random() * 10)::int]
FROM users u
WHERE random() < 0.8;

-- -----------------------------------------------------------
-- Roles (8 roles)
-- -----------------------------------------------------------
INSERT INTO roles (name, description, is_system) VALUES
('super_admin',    'Full system access',                              TRUE),
('admin',          'Administrative access',                           TRUE),
('manager',        'Department manager access',                       FALSE),
('editor',         'Content editing access',                          FALSE),
('moderator',      'Community moderation access',                     FALSE),
('support_agent',  'Customer support access',                         FALSE),
('analyst',        'Read-only analytics access',                      FALSE),
('customer',       'Default customer role',                           FALSE);

-- -----------------------------------------------------------
-- Permissions (60 permissions across resources)
-- -----------------------------------------------------------
INSERT INTO permissions (resource, action, description)
SELECT
    resource,
    action,
    resource || ':' || action || ' permission'
FROM (VALUES
    ('users','create'),('users','read'),('users','update'),('users','delete'),('users','list'),
    ('products','create'),('products','read'),('products','update'),('products','delete'),('products','list'),
    ('orders','create'),('orders','read'),('orders','update'),('orders','delete'),('orders','list'),
    ('orders','cancel'),('orders','refund'),
    ('inventory','read'),('inventory','update'),('inventory','adjust'),
    ('coupons','create'),('coupons','read'),('coupons','update'),('coupons','delete'),
    ('promotions','create'),('promotions','read'),('promotions','update'),('promotions','delete'),
    ('posts','create'),('posts','read'),('posts','update'),('posts','delete'),('posts','publish'),
    ('comments','create'),('comments','read'),('comments','update'),('comments','delete'),('comments','moderate'),
    ('reviews','read'),('reviews','moderate'),('reviews','delete'),
    ('reports','read'),('reports','export'),
    ('settings','read'),('settings','update'),
    ('analytics','read'),('analytics','export'),
    ('campaigns','create'),('campaigns','read'),('campaigns','update'),('campaigns','delete'),('campaigns','send'),
    ('roles','create'),('roles','read'),('roles','update'),('roles','delete'),
    ('departments','create'),('departments','read'),('departments','update'),('departments','delete'),
    ('payments','read'),('payments','process'),('payments','refund')
) AS t(resource, action);

-- -----------------------------------------------------------
-- Role permissions (admin gets all, others get subsets)
-- -----------------------------------------------------------
-- super_admin gets everything
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r, permissions p WHERE r.name = 'super_admin';

-- admin gets everything except role/dept management
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r, permissions p
WHERE r.name = 'admin' AND p.resource NOT IN ('roles','departments');

-- manager gets read on most + update on some
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r, permissions p
WHERE r.name = 'manager' AND (p.action IN ('read','list') OR (p.resource IN ('orders','inventory') AND p.action = 'update'));

-- editor gets content permissions
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r, permissions p
WHERE r.name = 'editor' AND p.resource IN ('posts','comments','reviews');

-- customer gets basic read
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r, permissions p
WHERE r.name = 'customer' AND p.action = 'read' AND p.resource IN ('products','orders','posts','comments');

-- -----------------------------------------------------------
-- User roles (every user is a customer, some have additional roles)
-- -----------------------------------------------------------
-- All users are customers
INSERT INTO user_roles (user_id, role_id, granted_at)
SELECT u.id, r.id, u.created_at
FROM users u, roles r
WHERE r.name = 'customer';

-- 50 admins
INSERT INTO user_roles (user_id, role_id, granted_at)
SELECT u.id, r.id, u.created_at + INTERVAL '1 day'
FROM (SELECT id, created_at FROM users ORDER BY created_at LIMIT 50) u, roles r
WHERE r.name = 'admin';

-- 5 super admins
INSERT INTO user_roles (user_id, role_id, granted_at)
SELECT u.id, r.id, u.created_at + INTERVAL '1 day'
FROM (SELECT id, created_at FROM users ORDER BY created_at LIMIT 5) u, roles r
WHERE r.name = 'super_admin';

-- 200 editors
INSERT INTO user_roles (user_id, role_id, granted_at)
SELECT u.id, r.id, u.created_at + INTERVAL '7 days'
FROM (SELECT id, created_at FROM users ORDER BY random() LIMIT 200) u, roles r
WHERE r.name = 'editor';

-- -----------------------------------------------------------
-- Employees (500)
-- -----------------------------------------------------------
INSERT INTO employees (user_id, department_id, employee_number, job_title, hire_date, status, salary, currency)
SELECT
    u.id,
    (SELECT id FROM departments ORDER BY random() LIMIT 1),
    'EMP' || LPAD(row_number() OVER (ORDER BY u.created_at)::text, 5, '0'),
    (ARRAY['Software Engineer','Senior Engineer','Product Manager','Designer','Data Analyst',
           'Marketing Specialist','Sales Representative','Support Agent','Operations Manager',
           'Finance Analyst','QA Engineer','DevOps Engineer','Content Writer','HR Specialist',
           'Team Lead','Director','VP'])[1 + floor(random() * 17)::int],
    (u.created_at - INTERVAL '30 days')::date,
    CASE WHEN random() < 0.9 THEN 'active'
         WHEN random() < 0.95 THEN 'on_leave'
         ELSE 'terminated' END,
    ROUND((40000 + random() * 160000)::numeric, 2),
    'USD'
FROM (SELECT id, created_at FROM users ORDER BY created_at LIMIT 500) u;

-- -----------------------------------------------------------
-- Employee contracts (one per employee)
-- -----------------------------------------------------------
INSERT INTO employee_contracts (employee_id, contract_type, start_date, base_salary, currency, signed_at)
SELECT
    e.id,
    (ARRAY['full_time','part_time','contractor','intern','temporary'])[
        CASE WHEN random() < 0.7 THEN 1
             WHEN random() < 0.85 THEN 2
             WHEN random() < 0.93 THEN 3
             WHEN random() < 0.97 THEN 4
             ELSE 5 END],
    e.hire_date,
    e.salary,
    'USD',
    e.hire_date::timestamptz - INTERVAL '7 days'
FROM employees e;

-- -----------------------------------------------------------
-- Login logs (50,000)
-- -----------------------------------------------------------
INSERT INTO login_logs (user_id, ip_address, user_agent, status, created_at)
SELECT
    (SELECT id FROM users ORDER BY random() LIMIT 1),
    ('10.' || floor(random() * 255)::int || '.' || floor(random() * 255)::int || '.' || floor(random() * 255)::int)::inet,
    (ARRAY[
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36',
        'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36',
        'Mozilla/5.0 (iPhone; CPU iPhone OS 16_0 like Mac OS X) AppleWebKit/605.1.15',
        'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36',
        'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36'
    ])[1 + floor(random() * 5)::int],
    (ARRAY['success','success','success','success','failed','blocked'])[1 + floor(random() * 6)::int],
    NOW() - (random() * INTERVAL '365 days')
FROM generate_series(1, 50000);

-- -----------------------------------------------------------
-- User sessions (5,000 active)
-- -----------------------------------------------------------
INSERT INTO user_sessions (user_id, token_hash, ip_address, is_active, expires_at, last_active_at, created_at)
SELECT
    u.id,
    encode(gen_random_bytes(32), 'hex') || '_' || n,
    ('192.168.' || floor(random() * 255)::int || '.' || floor(random() * 255)::int)::inet,
    CASE WHEN random() < 0.4 THEN TRUE ELSE FALSE END,
    NOW() + (random() * INTERVAL '30 days'),
    NOW() - (random() * INTERVAL '7 days'),
    NOW() - (random() * INTERVAL '30 days')
FROM (SELECT id FROM users ORDER BY random() LIMIT 5000) u
CROSS JOIN generate_series(1, 1) n;

-- -----------------------------------------------------------
-- Password reset tokens (500)
-- -----------------------------------------------------------
INSERT INTO password_reset_tokens (user_id, token_hash, is_used, expires_at, created_at)
SELECT
    (SELECT id FROM users ORDER BY random() LIMIT 1),
    encode(gen_random_bytes(32), 'hex'),
    random() < 0.7,
    NOW() + INTERVAL '1 hour' - (random() * INTERVAL '48 hours'),
    NOW() - (random() * INTERVAL '90 days')
FROM generate_series(1, 500);
