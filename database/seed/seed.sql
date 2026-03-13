-- ============================================================
-- seed.sql - Master seed file (runs all modules in order)
-- ============================================================
-- Usage:
--   PGPASSWORD=postgres psql -h localhost -p 5434 -U postgres -d sql_master -f database/seed/seed.sql
--
-- FK dependency order:
--   1. Users (no dependencies)
--   2. Products (no dependencies)
--   3. Orders (depends on users + products)
--   4. Marketing (depends on users + products + orders)
--   5. Content (depends on users + products + orders)
--   6. Analytics (depends on everything)

\echo '===== Starting seed data generation ====='
\echo ''

\echo '>> [1/6] Seeding Users & Permissions...'
\i 01_users_seed.sql
\echo '>> [1/6] Users done.'
\echo ''

\echo '>> [2/6] Seeding Products & Inventory...'
\i 02_products_seed.sql
\echo '>> [2/6] Products done.'
\echo ''

\echo '>> [3/6] Seeding Orders & Payments...'
\i 03_orders_seed.sql
\echo '>> [3/6] Orders done.'
\echo ''

\echo '>> [4/6] Seeding Marketing & Campaigns...'
\i 04_marketing_seed.sql
\echo '>> [4/6] Marketing done.'
\echo ''

\echo '>> [5/6] Seeding Content & Social...'
\i 05_content_seed.sql
\echo '>> [5/6] Content done.'
\echo ''

\echo '>> [6/6] Seeding Analytics & Logs...'
\i 06_analytics_seed.sql
\echo '>> [6/6] Analytics done.'
\echo ''

\echo '===== Seed data generation complete! ====='
\echo ''
\echo 'Row counts per table:'
SELECT relname AS table_name, n_live_tup AS row_count
FROM pg_stat_user_tables
WHERE schemaname = 'public'
ORDER BY n_live_tup DESC;
