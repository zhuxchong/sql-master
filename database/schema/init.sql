-- ============================================================
-- init.sql - Master initialization script
-- Execute: PGPASSWORD=postgres psql -h localhost -p 5434 -U postgres -d sql_master -f init.sql
-- ============================================================

\echo '=== Installing extensions ==='
\i 00_extensions.sql

\echo '=== Module 1: Users & Permissions ==='
\i 01_users.sql

\echo '=== Module 2: Products & Inventory ==='
\i 02_products.sql

\echo '=== Module 3: Orders & Payments ==='
\i 03_orders.sql

\echo '=== Module 4: Marketing & Campaigns ==='
\i 04_marketing.sql

\echo '=== Module 5: Content & Social ==='
\i 05_content.sql

\echo '=== Module 6: Analytics & Logs ==='
\i 06_analytics.sql

\echo '=== All modules loaded successfully ==='
\echo ''
\echo '--- Table count ---'
SELECT COUNT(*) AS total_tables FROM information_schema.tables WHERE table_schema = 'public' AND table_type = 'BASE TABLE';

\echo '--- View count ---'
SELECT COUNT(*) AS total_views FROM information_schema.views WHERE table_schema = 'public';

\echo '--- Tables by module ---'
\dt
