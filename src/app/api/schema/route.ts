import { NextResponse } from 'next/server';
import pool from '@/lib/db';

/**
 * GET /api/schema - Get database schema info: tables, columns, indexes, foreign keys.
 */
export async function GET() {
  const client = await pool.connect();

  try {
    // Get all user tables
    const tablesResult = await client.query(`
      SELECT table_name
      FROM information_schema.tables
      WHERE table_schema = 'public'
        AND table_type = 'BASE TABLE'
      ORDER BY table_name
    `);

    const tables = [];

    for (const tableRow of tablesResult.rows) {
      const tableName = tableRow.table_name;

      // Get columns
      const columnsResult = await client.query(`
        SELECT
          c.column_name,
          c.data_type,
          c.is_nullable,
          c.column_default,
          tc.constraint_type
        FROM information_schema.columns c
        LEFT JOIN information_schema.key_column_usage kcu
          ON c.table_name = kcu.table_name AND c.column_name = kcu.column_name
        LEFT JOIN information_schema.table_constraints tc
          ON kcu.constraint_name = tc.constraint_name AND tc.table_name = c.table_name
        WHERE c.table_schema = 'public'
          AND c.table_name = $1
        ORDER BY c.ordinal_position
      `, [tableName]);

      // Get indexes
      const indexesResult = await client.query(`
        SELECT indexname AS index_name, indexdef AS index_definition
        FROM pg_indexes
        WHERE schemaname = 'public' AND tablename = $1
        ORDER BY indexname
      `, [tableName]);

      // Get foreign keys
      const fksResult = await client.query(`
        SELECT
          tc.constraint_name,
          kcu.column_name,
          ccu.table_name AS foreign_table,
          ccu.column_name AS foreign_column
        FROM information_schema.table_constraints tc
        JOIN information_schema.key_column_usage kcu
          ON tc.constraint_name = kcu.constraint_name
        JOIN information_schema.constraint_column_usage ccu
          ON tc.constraint_name = ccu.constraint_name
        WHERE tc.constraint_type = 'FOREIGN KEY'
          AND tc.table_schema = 'public'
          AND tc.table_name = $1
      `, [tableName]);

      // Get row count estimate
      const countResult = await client.query(`
        SELECT reltuples::bigint AS estimate
        FROM pg_class
        WHERE relname = $1
      `, [tableName]);

      const rowCount = countResult.rows[0]?.estimate ?? 0;

      // Determine module from table name prefix
      const module = getModule(tableName);

      tables.push({
        table_name: tableName,
        module,
        row_count: Number(rowCount),
        columns: columnsResult.rows,
        indexes: indexesResult.rows,
        foreign_keys: fksResult.rows,
      });
    }

    // Group by module
    const modules: Record<string, { label: string; tables: typeof tables }> = {};
    for (const table of tables) {
      if (!modules[table.module]) {
        modules[table.module] = { label: getModuleLabel(table.module), tables: [] };
      }
      modules[table.module].tables.push(table);
    }

    return NextResponse.json({ modules, tableCount: tables.length });
  } catch (err: unknown) {
    const message = err instanceof Error ? err.message : String(err);
    return NextResponse.json({ error: message }, { status: 500 });
  } finally {
    client.release();
  }
}

function getModule(tableName: string): string {
  const prefixes: Record<string, string> = {
    users: 'user', user_: 'user', customer: 'user',
    product: 'product', categor: 'product', brand: 'product', sku: 'product',
    order: 'order', cart: 'order', payment: 'order', shipping: 'order',
    review: 'content', comment: 'content', post: 'content', article: 'content',
    inventory: 'inventory', warehouse: 'inventory', stock: 'inventory', supplier: 'inventory',
    promotion: 'marketing', coupon: 'marketing', campaign: 'marketing', marketing: 'marketing',
  };

  for (const [prefix, mod] of Object.entries(prefixes)) {
    if (tableName.startsWith(prefix)) return mod;
  }
  return 'other';
}

function getModuleLabel(module: string): string {
  const labels: Record<string, string> = {
    user: '用户管理',
    product: '商品管理',
    order: '订单管理',
    content: '内容管理',
    inventory: '库存管理',
    marketing: '营销管理',
    other: '其他',
  };
  return labels[module] || module;
}
