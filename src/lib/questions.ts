import fs from 'fs';
import path from 'path';
import { Question } from './types';

const QUESTIONS_DIR = path.join(process.cwd(), 'questions');

let cachedQuestions: Question[] | null = null;

/**
 * Load all questions from JSON files in the questions directory.
 * Files are expected to be arrays of Question objects.
 */
export function loadQuestions(): Question[] {
  if (cachedQuestions) return cachedQuestions;

  const questions: Question[] = [];

  if (!fs.existsSync(QUESTIONS_DIR)) {
    return questions;
  }

  const files = fs.readdirSync(QUESTIONS_DIR).filter(f => f.endsWith('.json') && f !== 'index.json');

  for (const file of files) {
    try {
      const content = fs.readFileSync(path.join(QUESTIONS_DIR, file), 'utf-8');
      const parsed = JSON.parse(content);
      const items = Array.isArray(parsed) ? parsed : [parsed];
      questions.push(...items);
    } catch {
      console.error(`Failed to parse question file: ${file}`);
    }
  }

  questions.sort((a, b) => a.id - b.id);
  cachedQuestions = questions;
  return questions;
}

/** Get a single question by ID */
export function getQuestionById(id: number): Question | undefined {
  return loadQuestions().find(q => q.id === id);
}

/** Invalidate the cache (useful during development) */
export function invalidateQuestionCache(): void {
  cachedQuestions = null;
}
