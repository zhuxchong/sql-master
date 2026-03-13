import { NextRequest, NextResponse } from 'next/server';
import pool from '@/lib/db';
import { getQuestionById } from '@/lib/questions';
import { GradeResult } from '@/lib/types';

/**
 * POST /api/grade - Auto-grade user SQL by comparing result sets.
 * Runs both user SQL and answer SQL in the same transaction, compares results.
 */
export async function POST(request: NextRequest) {
  const { questionId, userSql } = await request.json();

  if (!questionId || !userSql) {
    return NextResponse.json({ error: '缺少题目ID或SQL语句' }, { status: 400 });
  }

  const question = getQuestionById(questionId);
  if (!question) {
    return NextResponse.json({ error: '题目不存在' }, { status: 404 });
  }

  if (!question.answer_sql) {
    return NextResponse.json({ error: '该题目暂无参考答案' }, { status: 400 });
  }

  const client = await pool.connect();

  try {
    await client.query('SET statement_timeout = 10000');
    await client.query('BEGIN');

    let userResult;
    try {
      userResult = await client.query(userSql.trim());
    } catch (err: unknown) {
      await client.query('ROLLBACK');
      const msg = err instanceof Error ? err.message : String(err);
      return NextResponse.json({
        passed: false,
        message: `你的SQL执行出错: ${msg}`,
        userRowCount: 0,
        expectedRowCount: 0,
        userColumns: [],
        expectedColumns: [],
      } satisfies GradeResult);
    }

    let expectedResult;
    try {
      expectedResult = await client.query(question.answer_sql.trim());
    } catch (err: unknown) {
      await client.query('ROLLBACK');
      const msg = err instanceof Error ? err.message : String(err);
      return NextResponse.json({
        passed: false,
        message: `参考答案执行出错 (请联系管理员): ${msg}`,
        userRowCount: userResult.rows.length,
        expectedRowCount: 0,
        userColumns: userResult.fields.map((f: { name: string }) => f.name),
        expectedColumns: [],
      } satisfies GradeResult);
    }

    await client.query('ROLLBACK');

    // Compare results
    const userRows = userResult.rows;
    const expectedRows = expectedResult.rows;
    const userCols = userResult.fields.map((f: { name: string }) => f.name);
    const expectedCols = expectedResult.fields.map((f: { name: string }) => f.name);

    // Check column count
    if (userCols.length !== expectedCols.length) {
      return NextResponse.json({
        passed: false,
        message: `列数不匹配: 你的结果有 ${userCols.length} 列，期望 ${expectedCols.length} 列`,
        userRowCount: userRows.length,
        expectedRowCount: expectedRows.length,
        userColumns: userCols,
        expectedColumns: expectedCols,
      } satisfies GradeResult);
    }

    // Check row count
    if (userRows.length !== expectedRows.length) {
      return NextResponse.json({
        passed: false,
        message: `行数不匹配: 你的结果有 ${userRows.length} 行，期望 ${expectedRows.length} 行`,
        userRowCount: userRows.length,
        expectedRowCount: expectedRows.length,
        userColumns: userCols,
        expectedColumns: expectedCols,
      } satisfies GradeResult);
    }

    // Compare row data (ignore column aliases, compare by position; ignore row order)
    const normalize = (rows: Record<string, unknown>[]) =>
      rows
        .map(row => JSON.stringify(Object.values(row)))
        .sort();

    const userNorm = normalize(userRows);
    const expectedNorm = normalize(expectedRows);

    let mismatchedRows = 0;
    for (let i = 0; i < userNorm.length; i++) {
      if (userNorm[i] !== expectedNorm[i]) {
        mismatchedRows++;
      }
    }

    if (mismatchedRows > 0) {
      return NextResponse.json({
        passed: false,
        message: `数据不匹配: 有 ${mismatchedRows} 行数据与期望不同`,
        userRowCount: userRows.length,
        expectedRowCount: expectedRows.length,
        userColumns: userCols,
        expectedColumns: expectedCols,
        mismatchedRows,
      } satisfies GradeResult);
    }

    return NextResponse.json({
      passed: true,
      message: '恭喜! 你的答案完全正确!',
      userRowCount: userRows.length,
      expectedRowCount: expectedRows.length,
      userColumns: userCols,
      expectedColumns: expectedCols,
    } satisfies GradeResult);
  } catch (err: unknown) {
    const msg = err instanceof Error ? err.message : String(err);
    return NextResponse.json({ error: msg }, { status: 500 });
  } finally {
    client.release();
  }
}
