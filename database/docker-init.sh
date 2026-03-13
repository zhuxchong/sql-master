#!/bin/bash
set -e

echo "=== Importing schema ==="
cd /docker-entrypoint-initdb.d/database/schema
psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -f init.sql

echo "=== Importing seed data ==="
cd /docker-entrypoint-initdb.d/database/seed
psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -f seed.sql

echo "=== Database ready ==="
