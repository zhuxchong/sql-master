'use client';

import { useState, useEffect, useCallback, use } from 'react';
import { useRouter } from 'next/navigation';
import SqlEditor from '@/components/SqlEditor';
import ResultTable from '@/components/ResultTable';
import DifficultyStars from '@/components/DifficultyStars';
import GradeResultDisplay from '@/components/GradeResult';
import KimiPanel from '@/components/KimiPanel';
import Toast from '@/components/Toast';
import { Question, GradeResult, CATEGORIES } from '@/lib/types';

/**
 * Practice page: SQL editor with question info, grading, and AI review.
 */
export default function PracticePage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params);
  const router = useRouter();
  const questionId = parseInt(id, 10);

  const [question, setQuestion] = useState<Question | null>(null);
  const [loading, setLoading] = useState(true);
  const [sql, setSql] = useState('');
  const [result, setResult] = useState<{
    rows: Record<string, unknown>[];
    fields: { name: string; dataTypeID: number }[];
    rowCount: number;
    duration: number;
    error?: string;
    notice?: string;
  } | null>(null);
  const [executing, setExecuting] = useState(false);
  const [gradeResult, setGradeResult] = useState<GradeResult | null>(null);
  const [grading, setGrading] = useState(false);
  const [showAnswer, setShowAnswer] = useState(false);
  const [revealedSteps, setRevealedSteps] = useState<Set<number>>(new Set([0]));
  const [showTechTips, setShowTechTips] = useState(false);
  const [showTips, setShowTips] = useState(false);
  const [kimiOpen, setKimiOpen] = useState(false);
  const [kimiReview, setKimiReview] = useState<string | null>(null);
  const [kimiLoading, setKimiLoading] = useState(false);
  const [kimiError, setKimiError] = useState<string | undefined>();
  const [toast, setToast] = useState({ show: false, message: '' });
  const [completed, setCompleted] = useState(false);
  const [relatedTables, setRelatedTables] = useState<{
    table_name: string;
    columns: { column_name: string; data_type: string; is_nullable: string; column_default: string | null }[];
  }[]>([]);
  const [showSchema, setShowSchema] = useState(true);

  // Load question
  useEffect(() => {
    async function load() {
      setLoading(true);
      try {
        const res = await fetch(`/api/questions/${questionId}`);
        if (res.ok) {
          const data = await res.json();
          setQuestion(data);
          setRelatedTables(data.related_tables || []);
        } else {
          setQuestion(null);
          setRelatedTables([]);
        }
      } catch {
        setQuestion(null);
        setRelatedTables([]);
      }
      setLoading(false);
    }
    load();
  }, [questionId]);

  // Load saved SQL and completion status from localStorage
  useEffect(() => {
    const savedSql = localStorage.getItem(`sql-master-sql-${questionId}`);
    if (savedSql) setSql(savedSql);

    const completedIds = localStorage.getItem('sql-master-completed');
    if (completedIds) {
      try {
        const ids: number[] = JSON.parse(completedIds);
        setCompleted(ids.includes(questionId));
      } catch { /* ignore */ }
    }
  }, [questionId]);

  // Save SQL to localStorage on change
  useEffect(() => {
    if (sql) {
      localStorage.setItem(`sql-master-sql-${questionId}`, sql);
    }
  }, [sql, questionId]);

  // Execute SQL
  const executeSql = useCallback(async () => {
    if (!sql.trim()) return;
    setExecuting(true);
    setGradeResult(null);
    try {
      const res = await fetch('/api/execute', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ sql }),
      });
      const data = await res.json();
      if (data.error) {
        setResult({ rows: [], fields: [], rowCount: 0, duration: data.duration || 0, error: data.error });
      } else {
        setResult(data);
      }
    } catch (err) {
      setResult({ rows: [], fields: [], rowCount: 0, duration: 0, error: String(err) });
    }
    setExecuting(false);
  }, [sql]);

  // Auto-grade
  const grade = useCallback(async () => {
    if (!sql.trim()) return;
    setGrading(true);
    try {
      const res = await fetch('/api/grade', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ questionId, userSql: sql }),
      });
      const data = await res.json();
      if (data.error) {
        setGradeResult({ passed: false, message: data.error, userRowCount: 0, expectedRowCount: 0, userColumns: [], expectedColumns: [] });
      } else {
        setGradeResult(data);
      }
    } catch (err) {
      setGradeResult({ passed: false, message: String(err), userRowCount: 0, expectedRowCount: 0, userColumns: [], expectedColumns: [] });
    }
    setGrading(false);
  }, [sql, questionId]);

  // Copy to Claude
  const copyToClaude = useCallback(() => {
    if (!question) return;
    const text = `请评审我的SQL答案:

## 题目
${question.description}

## 涉及知识点
${question.knowledge_points}

## 我的答案
\`\`\`sql
${sql}
\`\`\`

请从以下维度评审:
1. 正确性 - 逻辑是否正确，边界是否处理
2. 效率 - 是否有更优的写法
3. 代码风格 - 命名、格式、可读性
4. 完整性 - 是否覆盖所有要求
给出具体改进建议和优化后的SQL。`;

    navigator.clipboard.writeText(text);
    setToast({ show: true, message: '已复制到剪贴板' });
  }, [question, sql]);

  // Kimi review
  const requestKimiReview = useCallback(async () => {
    if (!question || !sql.trim()) return;
    setKimiOpen(true);
    setKimiLoading(true);
    setKimiError(undefined);
    setKimiReview(null);
    try {
      const res = await fetch('/api/kimi-review', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          description: question.description,
          userSql: sql,
          knowledgePoints: question.knowledge_points,
        }),
      });
      const data = await res.json();
      if (data.error) {
        setKimiError(data.error);
      } else {
        setKimiReview(data.review);
      }
    } catch (err) {
      setKimiError(String(err));
    }
    setKimiLoading(false);
  }, [question, sql]);

  // Mark complete
  const toggleComplete = useCallback(() => {
    const key = 'sql-master-completed';
    let ids: number[] = [];
    try {
      const stored = localStorage.getItem(key);
      if (stored) ids = JSON.parse(stored);
    } catch { /* ignore */ }

    if (completed) {
      ids = ids.filter(i => i !== questionId);
    } else {
      ids.push(questionId);
    }
    localStorage.setItem(key, JSON.stringify(ids));
    setCompleted(!completed);
  }, [completed, questionId]);

  // Navigate to prev/next
  const navigate = (direction: 'prev' | 'next') => {
    const nextId = direction === 'prev' ? questionId - 1 : questionId + 1;
    if (nextId < 1) return;
    router.push(`/practice/${nextId}`);
  };

  if (loading) {
    return (
      <div className="flex items-center justify-center h-[80vh] text-gray-400">
        <div className="animate-spin h-6 w-6 border-2 border-gray-400 border-t-transparent rounded-full mr-2" />
        加载中...
      </div>
    );
  }

  if (!question) {
    return (
      <div className="flex flex-col items-center justify-center h-[80vh] text-gray-400">
        <p className="text-lg mb-4">题目不存在</p>
        <button onClick={() => router.push('/')} className="text-blue-400 hover:underline">
          返回题目列表
        </button>
      </div>
    );
  }

  return (
    <div className="h-[calc(100vh-56px)] flex flex-col">
      {/* Action bar */}
      <div className="flex items-center justify-between px-4 py-2 bg-gray-800 border-b border-gray-700">
        <div className="flex items-center gap-3">
          <button onClick={() => navigate('prev')} className="text-gray-400 hover:text-white text-sm px-2 py-1 rounded hover:bg-gray-700">
            &larr; 上一题
          </button>
          <span className="text-gray-500">|</span>
          <button onClick={() => navigate('next')} className="text-gray-400 hover:text-white text-sm px-2 py-1 rounded hover:bg-gray-700">
            下一题 &rarr;
          </button>
        </div>
        <div className="flex items-center gap-2">
          <button
            onClick={executeSql}
            disabled={executing || !sql.trim()}
            className="bg-green-700 hover:bg-green-600 disabled:bg-gray-700 disabled:text-gray-500 text-white text-sm px-3 py-1.5 rounded flex items-center gap-1"
          >
            {executing ? (
              <div className="animate-spin h-3 w-3 border-2 border-white border-t-transparent rounded-full" />
            ) : (
              <span>&#9654;</span>
            )}
            运行
          </button>
          <button
            onClick={grade}
            disabled={grading || !sql.trim()}
            className="bg-blue-700 hover:bg-blue-600 disabled:bg-gray-700 disabled:text-gray-500 text-white text-sm px-3 py-1.5 rounded"
          >
            {grading ? '判题中...' : '提交判题'}
          </button>
          <button
            onClick={copyToClaude}
            disabled={!sql.trim()}
            className="bg-gray-700 hover:bg-gray-600 disabled:text-gray-500 text-white text-sm px-3 py-1.5 rounded"
          >
            复制到 Claude
          </button>
          <button
            onClick={requestKimiReview}
            disabled={!sql.trim()}
            className="bg-purple-700 hover:bg-purple-600 disabled:bg-gray-700 disabled:text-gray-500 text-white text-sm px-3 py-1.5 rounded"
          >
            Kimi 评审
          </button>
          <button
            onClick={() => setShowAnswer(!showAnswer)}
            className="bg-gray-700 hover:bg-gray-600 text-white text-sm px-3 py-1.5 rounded"
          >
            {showAnswer ? '隐藏答案' : '查看答案'}
          </button>
          <button
            onClick={toggleComplete}
            className={`text-sm px-3 py-1.5 rounded ${
              completed
                ? 'bg-green-700 text-white'
                : 'bg-gray-700 hover:bg-gray-600 text-white'
            }`}
          >
            {completed ? '已完成' : '标记完成'}
          </button>
        </div>
      </div>

      {/* Main content */}
      <div className="flex-1 flex overflow-hidden">
        {/* Left panel: question info */}
        <div className="w-[420px] min-w-[320px] border-r border-gray-700 overflow-y-auto bg-gray-850 p-4 space-y-4">
          {/* Title */}
          <div>
            <div className="flex items-center gap-2 mb-2">
              <span className="text-gray-500 font-mono text-sm">#{question.id}</span>
              <span className={`text-xs px-2 py-0.5 rounded-full text-white ${
                CATEGORIES[question.category]?.color || 'bg-gray-600'
              }`}>
                {CATEGORIES[question.category]?.label || question.category}
              </span>
            </div>
            <h2 className="text-xl font-bold text-white mb-1">{question.title}</h2>
            <DifficultyStars difficulty={question.difficulty} size="md" />
          </div>

          {/* Description */}
          <div className="text-sm text-gray-300 whitespace-pre-wrap leading-relaxed">
            {question.description}
          </div>

          {/* Related table schemas */}
          {relatedTables.length > 0 && (
            <div className="bg-gray-800 rounded-lg">
              <button
                onClick={() => setShowSchema(!showSchema)}
                className="w-full flex items-center justify-between p-3 text-sm font-medium text-emerald-400"
              >
                <span>&#128451; 相关表结构（{relatedTables.length} 张表）</span>
                <span className="text-gray-500">{showSchema ? '▲' : '▼'}</span>
              </button>
              {showSchema && (
                <div className="px-3 pb-3 space-y-3 max-h-[400px] overflow-y-auto">
                  {relatedTables.map(table => (
                    <div key={table.table_name} className="bg-gray-900 rounded p-2">
                      <h4 className="text-xs font-mono text-emerald-300 mb-1.5 font-bold">{table.table_name}</h4>
                      <table className="w-full text-xs">
                        <thead>
                          <tr className="text-gray-500">
                            <th className="text-left pb-1 pr-2">列名</th>
                            <th className="text-left pb-1 pr-2">类型</th>
                            <th className="text-left pb-1">可空</th>
                          </tr>
                        </thead>
                        <tbody>
                          {table.columns.map(col => (
                            <tr key={col.column_name} className="text-gray-400 border-t border-gray-800">
                              <td className="py-0.5 pr-2 font-mono text-gray-300">{col.column_name}</td>
                              <td className="py-0.5 pr-2 font-mono text-yellow-400/70">{col.data_type}</td>
                              <td className="py-0.5">{col.is_nullable === 'YES' ? <span className="text-gray-600">NULL</span> : <span className="text-red-400/60">NOT NULL</span>}</td>
                            </tr>
                          ))}
                        </tbody>
                      </table>
                    </div>
                  ))}
                </div>
              )}
            </div>
          )}

          {/* Knowledge points - always visible */}
          <div className="bg-gray-800 rounded-lg p-3">
            <h3 className="text-sm font-medium text-blue-400 mb-2">
              &#128218; 知识点说明
            </h3>
            <p className="text-sm text-gray-300 whitespace-pre-wrap">{question.knowledge_points}</p>
          </div>

          {/* Tech tips - collapsible */}
          <div className="bg-gray-800 rounded-lg">
            <button
              onClick={() => setShowTechTips(!showTechTips)}
              className="w-full flex items-center justify-between p-3 text-sm font-medium text-orange-400"
            >
              <span>&#128295; 技术提示</span>
              <span className="text-gray-500">{showTechTips ? '▲' : '▼'}</span>
            </button>
            {showTechTips && (
              <div className="px-3 pb-3 text-sm text-gray-300 whitespace-pre-wrap">
                {question.tech_tips}
              </div>
            )}
          </div>

          {/* Step-by-step hints */}
          {question.steps && question.steps.length > 0 && (
            <div className="bg-gray-800 rounded-lg p-3">
              <h3 className="text-sm font-medium text-green-400 mb-2">
                &#128161; 分步引导
              </h3>
              <div className="space-y-2">
                {question.steps.map((step, i) => (
                  <div key={i}>
                    {revealedSteps.has(i) ? (
                      <div className="text-sm text-gray-300 bg-gray-750 rounded p-2">
                        <span className="text-green-400 font-medium">步骤 {step.step}: </span>
                        {step.hint}
                      </div>
                    ) : (
                      <button
                        onClick={() => setRevealedSteps(prev => new Set(prev).add(i))}
                        className="text-sm text-gray-500 hover:text-gray-300 underline"
                      >
                        点击查看步骤 {step.step}
                      </button>
                    )}
                  </div>
                ))}
              </div>
            </div>
          )}

          {/* Tips - collapsible */}
          {question.tips && question.tips.length > 0 && (
            <div className="bg-gray-800 rounded-lg">
              <button
                onClick={() => setShowTips(!showTips)}
                className="w-full flex items-center justify-between p-3 text-sm font-medium text-yellow-400"
              >
                <span>&#9888;&#65039; 注意事项</span>
                <span className="text-gray-500">{showTips ? '▲' : '▼'}</span>
              </button>
              {showTips && (
                <ul className="px-3 pb-3 text-sm text-gray-300 space-y-1 list-disc list-inside">
                  {question.tips.map((tip, i) => (
                    <li key={i}>{tip}</li>
                  ))}
                </ul>
              )}
            </div>
          )}

          {/* Tags */}
          <div className="flex flex-wrap gap-1">
            {question.tags.map(tag => (
              <span key={tag} className="text-xs px-2 py-0.5 bg-gray-700 text-gray-300 rounded">
                {tag}
              </span>
            ))}
          </div>

          {/* Answer section */}
          {showAnswer && (
            <div className="bg-gray-800 rounded-lg p-3 border border-yellow-700/50">
              <h3 className="text-sm font-medium text-yellow-400 mb-2">参考答案</h3>
              <pre className="text-sm text-gray-300 bg-gray-900 rounded p-3 overflow-x-auto font-mono whitespace-pre-wrap">
                {question.answer_sql}
              </pre>
              {question.answer_explanation && (
                <div className="mt-3 text-sm text-gray-300 whitespace-pre-wrap">
                  <h4 className="font-medium text-yellow-400 mb-1">详细解析</h4>
                  {question.answer_explanation}
                </div>
              )}
            </div>
          )}
        </div>

        {/* Right panel: editor + results */}
        <div className="flex-1 flex flex-col overflow-hidden">
          {/* Editor */}
          <div className="h-[45%] min-h-[200px] border-b border-gray-700">
            <SqlEditor value={sql} onChange={setSql} onExecute={executeSql} />
          </div>

          {/* Results */}
          <div className="flex-1 overflow-auto bg-gray-900">
            {gradeResult ? (
              <div className="p-4">
                <GradeResultDisplay result={gradeResult} />
              </div>
            ) : result ? (
              <ResultTable
                rows={result.rows}
                fields={result.fields}
                rowCount={result.rowCount}
                duration={result.duration}
                error={result.error}
                notice={result.notice}
              />
            ) : (
              <div className="p-4 text-gray-500 text-sm">
                点击 &quot;运行&quot; 或按 Ctrl+Enter / Cmd+Enter 执行SQL
              </div>
            )}
          </div>
        </div>
      </div>

      {/* Kimi panel */}
      {kimiOpen && (
        <KimiPanel
          review={kimiReview}
          loading={kimiLoading}
          error={kimiError}
          onClose={() => setKimiOpen(false)}
        />
      )}

      {/* Toast */}
      <Toast
        message={toast.message}
        show={toast.show}
        onClose={() => setToast({ show: false, message: '' })}
      />
    </div>
  );
}
