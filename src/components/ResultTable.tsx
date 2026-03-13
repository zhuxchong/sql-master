'use client';

interface ResultTableProps {
  rows: Record<string, unknown>[];
  fields: { name: string; dataTypeID: number }[];
  rowCount: number;
  duration: number;
  error?: string;
  notice?: string;
}

/**
 * Displays SQL query results as a scrollable table.
 */
export default function ResultTable({ rows, fields, rowCount, duration, error, notice }: ResultTableProps) {
  if (error) {
    return (
      <div className="p-4">
        <div className="rounded bg-red-900/50 border border-red-700 p-3 text-red-300 font-mono text-sm whitespace-pre-wrap">
          {error}
        </div>
        {duration > 0 && (
          <p className="text-gray-500 text-xs mt-2">耗时: {duration}ms</p>
        )}
      </div>
    );
  }

  if (rows.length === 0 && fields.length === 0) {
    return (
      <div className="p-4 text-gray-400 text-sm">
        点击 "运行" 或按 Ctrl+Enter 执行SQL
      </div>
    );
  }

  return (
    <div className="flex flex-col h-full">
      {notice && (
        <div className="bg-yellow-900/30 border-b border-yellow-700/50 px-3 py-1.5 text-yellow-400 text-xs">
          {notice}
        </div>
      )}
      <div className="flex-1 overflow-auto">
        <table className="w-full text-sm text-left">
          <thead className="bg-gray-800/80 sticky top-0">
            <tr>
              <th className="px-3 py-2 text-gray-400 font-medium text-xs border-b border-gray-700">#</th>
              {fields.map((f, i) => (
                <th key={i} className="px-3 py-2 text-gray-300 font-medium text-xs border-b border-gray-700 whitespace-nowrap">
                  {f.name}
                </th>
              ))}
            </tr>
          </thead>
          <tbody>
            {rows.map((row, ri) => (
              <tr key={ri} className="border-b border-gray-800 hover:bg-gray-800/50">
                <td className="px-3 py-1.5 text-gray-500 text-xs">{ri + 1}</td>
                {fields.map((f, fi) => (
                  <td key={fi} className="px-3 py-1.5 text-gray-300 font-mono text-xs whitespace-nowrap max-w-xs truncate">
                    {row[f.name] === null ? (
                      <span className="text-gray-600 italic">NULL</span>
                    ) : (
                      String(row[f.name])
                    )}
                  </td>
                ))}
              </tr>
            ))}
          </tbody>
        </table>
      </div>
      <div className="flex items-center gap-4 px-3 py-2 bg-gray-800/50 border-t border-gray-700 text-xs text-gray-400">
        <span>{rowCount} 行</span>
        <span>耗时: {duration}ms</span>
      </div>
    </div>
  );
}
