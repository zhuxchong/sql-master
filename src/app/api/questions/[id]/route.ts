import { NextRequest, NextResponse } from 'next/server';
import { getQuestionById, invalidateQuestionCache } from '@/lib/questions';
import pool from '@/lib/db';

/**
 * Extract table names from SQL string.
 */
function extractTableNames(sql: string): string[] {
  const tables = new Set<string>();
  // Match FROM, JOIN, INTO, UPDATE, TABLE table_name patterns
  const patterns = [
    /\bFROM\s+([a-z_][a-z0-9_]*)/gi,
    /\bJOIN\s+([a-z_][a-z0-9_]*)/gi,
    /\bINTO\s+([a-z_][a-z0-9_]*)/gi,
    /\bUPDATE\s+([a-z_][a-z0-9_]*)/gi,
    /\bTABLE\s+(?:IF\s+(?:NOT\s+)?EXISTS\s+)?([a-z_][a-z0-9_]*)/gi,
  ];
  for (const pattern of patterns) {
    let match;
    while ((match = pattern.exec(sql)) !== null) {
      const name = match[1].toLowerCase();
      // Skip SQL keywords that might match
      if (!['set', 'select', 'where', 'values', 'as', 'on', 'and', 'or', 'not', 'null', 'true', 'false', 'default'].includes(name)) {
        tables.add(name);
      }
    }
  }
  return Array.from(tables).sort();
}

/**
 * GET /api/questions/[id] - Get a single question with all fields + related table schemas.
 */
export async function GET(
  _request: NextRequest,
  { params }: { params: Promise<{ id: string }> }
) {
  invalidateQuestionCache();
  const { id } = await params;
  const questionId = parseInt(id, 10);

  if (isNaN(questionId)) {
    return NextResponse.json({ error: '无效的题目ID' }, { status: 400 });
  }

  const question = getQuestionById(questionId);
  if (!question) {
    return NextResponse.json({ error: '题目不存在' }, { status: 404 });
  }

  // Extract related table names from answer SQL and description
  const tableNames = extractTableNames(question.answer_sql);

  // Fetch table schemas from database
  let relatedTables: {
    table_name: string;
    columns: { column_name: string; data_type: string; is_nullable: string; column_default: string | null }[];
  }[] = [];

  if (tableNames.length > 0 && question.type === 'query') {
    const client = await pool.connect();
    try {
      for (const tableName of tableNames) {
        const colResult = await client.query(`
          SELECT
            c.column_name,
            CASE
              WHEN c.data_type = 'USER-DEFINED' THEN c.udt_name
              WHEN c.data_type = 'ARRAY' THEN c.udt_name
              WHEN c.character_maximum_length IS NOT NULL THEN c.data_type || '(' || c.character_maximum_length || ')'
              WHEN c.numeric_precision IS NOT NULL AND c.data_type = 'numeric' THEN 'numeric(' || c.numeric_precision || ',' || c.numeric_scale || ')'
              ELSE c.data_type
            END AS data_type,
            c.is_nullable,
            c.column_default
          FROM information_schema.columns c
          WHERE c.table_schema = 'public' AND c.table_name = $1
          ORDER BY c.ordinal_position
        `, [tableName]);

        if (colResult.rows.length > 0) {
          relatedTables.push({
            table_name: tableName,
            columns: colResult.rows,
          });
        }
      }
    } finally {
      client.release();
    }
  }

  return NextResponse.json({ ...question, related_tables: relatedTables });
}
