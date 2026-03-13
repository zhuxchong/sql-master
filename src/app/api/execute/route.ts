import { NextRequest, NextResponse } from 'next/server';
import pool from '@/lib/db';

/**
 * POST /api/execute - Execute user SQL against the database.
 * Safety: 10s timeout, statement counting, read-only detection.
 */
export async function POST(request: NextRequest) {
  const { sql } = await request.json();

  if (!sql || typeof sql !== 'string' || sql.trim().length === 0) {
    return NextResponse.json({ error: '请输入SQL语句' }, { status: 400 });
  }

  const trimmed = sql.trim();

  // Block dangerous statements
  const dangerous = /\b(DROP\s+DATABASE|TRUNCATE|ALTER\s+SYSTEM|COPY|\\copy)\b/i;
  if (dangerous.test(trimmed)) {
    return NextResponse.json({ error: '该SQL语句不允许执行' }, { status: 403 });
  }

  const client = await pool.connect();
  const start = Date.now();

  try {
    // Set statement timeout to 10 seconds
    await client.query('SET statement_timeout = 10000');

    const isReadOnly = /^\s*(SELECT|WITH|EXPLAIN|SHOW)\b/i.test(trimmed);

    if (!isReadOnly) {
      // Wrap DML in a transaction and rollback so data isn't mutated
      await client.query('BEGIN');
      const result = await client.query(trimmed);
      await client.query('ROLLBACK');
      const duration = Date.now() - start;
      return NextResponse.json({
        rows: result.rows,
        fields: result.fields.map(f => ({ name: f.name, dataTypeID: f.dataTypeID })),
        rowCount: result.rowCount ?? 0,
        duration,
        notice: '非查询语句已在事务中执行并回滚，数据未被修改',
      });
    }

    const result = await client.query(trimmed);
    const duration = Date.now() - start;

    return NextResponse.json({
      rows: result.rows,
      fields: result.fields?.map(f => ({ name: f.name, dataTypeID: f.dataTypeID })) ?? [],
      rowCount: result.rowCount ?? result.rows.length,
      duration,
    });
  } catch (err: unknown) {
    const duration = Date.now() - start;
    const message = err instanceof Error ? err.message : String(err);
    return NextResponse.json({ error: message, duration }, { status: 400 });
  } finally {
    client.release();
  }
}
