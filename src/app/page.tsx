'use client';

import { useState, useEffect, useCallback } from 'react';
import Link from 'next/link';
import DifficultyStars from '@/components/DifficultyStars';
import { CATEGORIES } from '@/lib/types';

interface QuestionSummary {
  id: number;
  category: string;
  title: string;
  difficulty: number;
  type: string;
  tags: string[];
  hint: string;
}

/**
 * Home page: question list with filtering and search.
 */
export default function Home() {
  const [questions, setQuestions] = useState<QuestionSummary[]>([]);
  const [loading, setLoading] = useState(true);
  const [category, setCategory] = useState('all');
  const [difficulty, setDifficulty] = useState(0);
  const [search, setSearch] = useState('');
  const [completed, setCompleted] = useState<Set<number>>(new Set());

  // Load completion status from localStorage
  useEffect(() => {
    const stored = localStorage.getItem('sql-master-completed');
    if (stored) {
      try {
        setCompleted(new Set(JSON.parse(stored)));
      } catch { /* ignore */ }
    }
  }, []);

  const fetchQuestions = useCallback(async () => {
    setLoading(true);
    const params = new URLSearchParams();
    if (category !== 'all') params.set('category', category);
    if (difficulty > 0) params.set('difficulty', String(difficulty));
    if (search) params.set('search', search);

    try {
      const res = await fetch(`/api/questions?${params}`);
      const data = await res.json();
      setQuestions(data.questions || []);
    } catch {
      setQuestions([]);
    }
    setLoading(false);
  }, [category, difficulty, search]);

  useEffect(() => {
    fetchQuestions();
  }, [fetchQuestions]);

  const total = questions.length;
  const completedCount = questions.filter(q => completed.has(q.id)).length;
  const progressPct = total > 0 ? Math.round((completedCount / total) * 100) : 0;

  // Get unique categories from questions
  const categories = ['all', ...new Set(questions.map(q => q.category))];

  return (
    <div className="max-w-7xl mx-auto px-4 py-6">
      {/* Header */}
      <div className="mb-6">
        <h1 className="text-2xl font-bold text-white mb-2">SQL 实战练习</h1>
        <p className="text-gray-400 text-sm">200道SQL实战题，从入门到精通</p>
      </div>

      {/* Progress */}
      <div className="mb-6 bg-gray-800 rounded-lg p-4">
        <div className="flex items-center justify-between mb-2">
          <span className="text-sm text-gray-400">完成进度</span>
          <span className="text-sm text-gray-300">{completedCount}/{total} ({progressPct}%)</span>
        </div>
        <div className="w-full bg-gray-700 rounded-full h-2">
          <div
            className="bg-green-500 h-2 rounded-full transition-all duration-300"
            style={{ width: `${progressPct}%` }}
          />
        </div>
      </div>

      {/* Filters */}
      <div className="flex flex-wrap gap-3 mb-6">
        {/* Search */}
        <input
          type="text"
          placeholder="搜索题目或标签..."
          value={search}
          onChange={e => setSearch(e.target.value)}
          className="bg-gray-800 border border-gray-700 rounded px-3 py-2 text-sm text-gray-200 placeholder-gray-500 focus:outline-none focus:border-blue-500 w-64"
        />

        {/* Category filter */}
        <select
          value={category}
          onChange={e => setCategory(e.target.value)}
          className="bg-gray-800 border border-gray-700 rounded px-3 py-2 text-sm text-gray-200 focus:outline-none focus:border-blue-500"
        >
          {categories.map(c => (
            <option key={c} value={c}>
              {c === 'all' ? '全部分类' : (CATEGORIES[c]?.label || c)}
            </option>
          ))}
        </select>

        {/* Difficulty filter */}
        <select
          value={difficulty}
          onChange={e => setDifficulty(Number(e.target.value))}
          className="bg-gray-800 border border-gray-700 rounded px-3 py-2 text-sm text-gray-200 focus:outline-none focus:border-blue-500"
        >
          <option value={0}>全部难度</option>
          {[1, 2, 3, 4, 5].map(d => (
            <option key={d} value={d}>{'★'.repeat(d)} {d}星</option>
          ))}
        </select>
      </div>

      {/* Question list */}
      {loading ? (
        <div className="flex items-center gap-2 text-gray-400 py-8">
          <div className="animate-spin h-5 w-5 border-2 border-gray-400 border-t-transparent rounded-full" />
          <span>加载中...</span>
        </div>
      ) : questions.length === 0 ? (
        <div className="text-center py-12 text-gray-500">
          <p className="text-lg mb-2">暂无题目</p>
          <p className="text-sm">题目数据正在准备中，请稍后刷新</p>
        </div>
      ) : (
        <div className="grid gap-3">
          {questions.map(q => (
            <Link
              key={q.id}
              href={`/practice/${q.id}`}
              className="block bg-gray-800 hover:bg-gray-750 border border-gray-700 hover:border-gray-600 rounded-lg p-4 transition-colors"
            >
              <div className="flex items-start justify-between">
                <div className="flex-1">
                  <div className="flex items-center gap-3 mb-2">
                    {/* Completion check */}
                    <span className={`w-5 h-5 rounded-full border-2 flex items-center justify-center text-xs ${
                      completed.has(q.id)
                        ? 'bg-green-600 border-green-500 text-white'
                        : 'border-gray-600'
                    }`}>
                      {completed.has(q.id) && '\u2713'}
                    </span>

                    <span className="text-gray-400 text-sm font-mono">#{q.id}</span>

                    <h3 className="text-white font-medium">{q.title}</h3>

                    {/* Category badge */}
                    <span className={`text-xs px-2 py-0.5 rounded-full text-white ${
                      CATEGORIES[q.category]?.color || 'bg-gray-600'
                    }`}>
                      {CATEGORIES[q.category]?.label || q.category}
                    </span>
                  </div>

                  {/* Tags */}
                  <div className="flex items-center gap-2 ml-8">
                    <DifficultyStars difficulty={q.difficulty} />
                    <div className="flex flex-wrap gap-1 ml-2">
                      {q.tags.slice(0, 5).map(tag => (
                        <span key={tag} className="text-xs px-1.5 py-0.5 bg-gray-700 text-gray-300 rounded">
                          {tag}
                        </span>
                      ))}
                    </div>
                  </div>
                </div>

                <span className="text-gray-600 text-sm">&rarr;</span>
              </div>
            </Link>
          ))}
        </div>
      )}
    </div>
  );
}
