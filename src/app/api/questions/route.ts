import { NextRequest, NextResponse } from 'next/server';
import { loadQuestions, invalidateQuestionCache } from '@/lib/questions';

/**
 * GET /api/questions - List questions with optional filters.
 * Query params: category, difficulty, search, page, pageSize
 */
export async function GET(request: NextRequest) {
  // Invalidate cache on every request so new files are picked up
  invalidateQuestionCache();

  const { searchParams } = new URL(request.url);
  const category = searchParams.get('category');
  const difficulty = searchParams.get('difficulty');
  const search = searchParams.get('search');

  let questions = loadQuestions();

  if (category && category !== 'all') {
    questions = questions.filter(q => q.category === category);
  }

  if (difficulty) {
    const d = parseInt(difficulty, 10);
    if (!isNaN(d)) {
      questions = questions.filter(q => q.difficulty === d);
    }
  }

  if (search) {
    const s = search.toLowerCase();
    questions = questions.filter(
      q =>
        q.title.toLowerCase().includes(s) ||
        q.tags.some(t => t.toLowerCase().includes(s)) ||
        q.description.toLowerCase().includes(s)
    );
  }

  // Return summary (exclude answer_sql and answer_explanation for list)
  const summary = questions.map(q => ({
    id: q.id,
    category: q.category,
    title: q.title,
    difficulty: q.difficulty,
    type: q.type,
    tags: q.tags,
    hint: q.hint,
  }));

  return NextResponse.json({ questions: summary, total: summary.length });
}
