'use client';

import { GradeResult as GradeResultType } from '@/lib/types';

interface GradeResultProps {
  result: GradeResultType;
}

/**
 * Display auto-grading result: pass/fail with details.
 */
export default function GradeResultDisplay({ result }: GradeResultProps) {
  return (
    <div className={`rounded border p-3 ${result.passed
      ? 'bg-green-900/30 border-green-700'
      : 'bg-red-900/30 border-red-700'
    }`}>
      <div className="flex items-center gap-2 mb-2">
        <span className="text-lg">{result.passed ? '\u2705' : '\u274C'}</span>
        <span className={`font-medium ${result.passed ? 'text-green-400' : 'text-red-400'}`}>
          {result.passed ? 'PASS' : 'FAIL'}
        </span>
      </div>
      <p className="text-sm text-gray-300">{result.message}</p>
      {!result.passed && (
        <div className="mt-2 text-xs text-gray-400 space-y-1">
          <p>你的结果: {result.userRowCount} 行, 列: [{result.userColumns.join(', ')}]</p>
          <p>期望结果: {result.expectedRowCount} 行, 列: [{result.expectedColumns.join(', ')}]</p>
          {result.mismatchedRows !== undefined && (
            <p>不匹配行数: {result.mismatchedRows}</p>
          )}
        </div>
      )}
    </div>
  );
}
