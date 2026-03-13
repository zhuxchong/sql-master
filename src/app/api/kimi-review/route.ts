import { NextRequest, NextResponse } from 'next/server';
import OpenAI from 'openai';

const client = new OpenAI({
  apiKey: process.env.KIMI_API_KEY,
  baseURL: process.env.KIMI_BASE_URL,
});

/**
 * POST /api/kimi-review - Send question + user SQL to Kimi API for AI review.
 */
export async function POST(request: NextRequest) {
  const { description, userSql, knowledgePoints } = await request.json();

  if (!description || !userSql) {
    return NextResponse.json({ error: '缺少题目描述或SQL语句' }, { status: 400 });
  }

  const prompt = `请评审以下SQL/数据库设计答案:

## 题目
${description}

## 涉及知识点
${knowledgePoints || '无'}

## 答案
\`\`\`sql
${userSql}
\`\`\`

请从以下维度评审并打分(1-10):
1. 正确性
2. 效率/性能
3. 代码风格
4. 完整性

给出改进建议。`;

  try {
    const completion = await client.chat.completions.create({
      model: process.env.KIMI_MODEL || 'kimi-k2.5',
      messages: [
        { role: 'system', content: '你是一位资深的数据库专家和SQL导师。请用中文回复。' },
        { role: 'user', content: prompt },
      ],
      temperature: 0.7,
    });

    const review = completion.choices[0]?.message?.content || '未获取到评审结果';
    return NextResponse.json({ review });
  } catch (err: unknown) {
    const message = err instanceof Error ? err.message : String(err);
    return NextResponse.json({ error: `Kimi API 调用失败: ${message}` }, { status: 500 });
  }
}
