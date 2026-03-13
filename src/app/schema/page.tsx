'use client';

import { useState, useEffect } from 'react';

interface Column {
  column_name: string;
  data_type: string;
  is_nullable: string;
  column_default: string | null;
  constraint_type?: string;
}

interface Index {
  index_name: string;
  index_definition: string;
}

interface ForeignKey {
  constraint_name: string;
  column_name: string;
  foreign_table: string;
  foreign_column: string;
}

interface Table {
  table_name: string;
  module: string;
  row_count: number;
  columns: Column[];
  indexes: Index[];
  foreign_keys: ForeignKey[];
}

interface ModuleData {
  label: string;
  tables: Table[];
}

/**
 * Schema browser: view all tables, columns, indexes, and foreign keys.
 */
export default function SchemaPage() {
  const [modules, setModules] = useState<Record<string, ModuleData>>({});
  const [tableCount, setTableCount] = useState(0);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [selectedTable, setSelectedTable] = useState<Table | null>(null);
  const [expandedModules, setExpandedModules] = useState<Set<string>>(new Set());

  useEffect(() => {
    async function load() {
      try {
        const res = await fetch('/api/schema');
        const data = await res.json();
        if (data.error) {
          setError(data.error);
        } else {
          setModules(data.modules || {});
          setTableCount(data.tableCount || 0);
          // Expand all modules by default
          setExpandedModules(new Set(Object.keys(data.modules || {})));
        }
      } catch (err) {
        setError(String(err));
      }
      setLoading(false);
    }
    load();
  }, []);

  const toggleModule = (mod: string) => {
    setExpandedModules(prev => {
      const next = new Set(prev);
      if (next.has(mod)) {
        next.delete(mod);
      } else {
        next.add(mod);
      }
      return next;
    });
  };

  if (loading) {
    return (
      <div className="flex items-center justify-center h-[80vh] text-gray-400">
        <div className="animate-spin h-6 w-6 border-2 border-gray-400 border-t-transparent rounded-full mr-2" />
        加载数据库结构...
      </div>
    );
  }

  if (error) {
    return (
      <div className="max-w-4xl mx-auto px-4 py-8">
        <div className="bg-red-900/30 border border-red-700 rounded-lg p-4 text-red-300">
          <h2 className="font-medium mb-2">连接数据库失败</h2>
          <p className="text-sm">{error}</p>
          <p className="text-sm mt-2 text-gray-400">请确认 PostgreSQL 服务已启动且 .env.local 配置正确</p>
        </div>
      </div>
    );
  }

  return (
    <div className="h-[calc(100vh-56px)] flex">
      {/* Left: table list */}
      <div className="w-[320px] border-r border-gray-700 overflow-y-auto bg-gray-850 p-4">
        <h2 className="text-lg font-bold text-white mb-1">数据库结构</h2>
        <p className="text-gray-500 text-sm mb-4">{tableCount} 张表</p>

        <div className="space-y-2">
          {Object.entries(modules).map(([mod, data]) => (
            <div key={mod}>
              <button
                onClick={() => toggleModule(mod)}
                className="w-full flex items-center justify-between text-sm font-medium text-gray-300 hover:text-white py-1"
              >
                <span>{data.label} ({data.tables.length})</span>
                <span className="text-gray-500">{expandedModules.has(mod) ? '▼' : '▶'}</span>
              </button>
              {expandedModules.has(mod) && (
                <div className="ml-2 space-y-0.5">
                  {data.tables.map(table => (
                    <button
                      key={table.table_name}
                      onClick={() => setSelectedTable(table)}
                      className={`w-full text-left text-sm px-2 py-1 rounded truncate ${
                        selectedTable?.table_name === table.table_name
                          ? 'bg-blue-700/30 text-blue-300'
                          : 'text-gray-400 hover:text-gray-200 hover:bg-gray-800'
                      }`}
                    >
                      <span className="font-mono">{table.table_name}</span>
                      <span className="text-gray-600 ml-1 text-xs">({table.row_count})</span>
                    </button>
                  ))}
                </div>
              )}
            </div>
          ))}
        </div>
      </div>

      {/* Right: table details */}
      <div className="flex-1 overflow-y-auto p-6">
        {selectedTable ? (
          <div>
            <h2 className="text-xl font-bold text-white mb-1 font-mono">{selectedTable.table_name}</h2>
            <p className="text-gray-500 text-sm mb-6">{selectedTable.row_count} 行 | 模块: {modules[selectedTable.module]?.label}</p>

            {/* Columns */}
            <div className="mb-8">
              <h3 className="text-sm font-medium text-gray-300 mb-3 uppercase tracking-wider">列信息</h3>
              <div className="overflow-x-auto">
                <table className="w-full text-sm">
                  <thead>
                    <tr className="border-b border-gray-700">
                      <th className="text-left text-gray-400 font-medium py-2 px-3">列名</th>
                      <th className="text-left text-gray-400 font-medium py-2 px-3">类型</th>
                      <th className="text-left text-gray-400 font-medium py-2 px-3">可空</th>
                      <th className="text-left text-gray-400 font-medium py-2 px-3">默认值</th>
                      <th className="text-left text-gray-400 font-medium py-2 px-3">约束</th>
                    </tr>
                  </thead>
                  <tbody>
                    {selectedTable.columns.map((col, i) => (
                      <tr key={i} className="border-b border-gray-800 hover:bg-gray-800/50">
                        <td className="py-2 px-3 font-mono text-white">{col.column_name}</td>
                        <td className="py-2 px-3 text-blue-400 font-mono">{col.data_type}</td>
                        <td className="py-2 px-3 text-gray-400">{col.is_nullable === 'YES' ? '是' : '否'}</td>
                        <td className="py-2 px-3 text-gray-400 font-mono text-xs">{col.column_default || '-'}</td>
                        <td className="py-2 px-3">
                          {col.constraint_type && (
                            <span className={`text-xs px-1.5 py-0.5 rounded ${
                              col.constraint_type === 'PRIMARY KEY'
                                ? 'bg-yellow-700/40 text-yellow-400'
                                : col.constraint_type === 'FOREIGN KEY'
                                ? 'bg-blue-700/40 text-blue-400'
                                : col.constraint_type === 'UNIQUE'
                                ? 'bg-purple-700/40 text-purple-400'
                                : 'bg-gray-700 text-gray-400'
                            }`}>
                              {col.constraint_type}
                            </span>
                          )}
                        </td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            </div>

            {/* Indexes */}
            {selectedTable.indexes.length > 0 && (
              <div className="mb-8">
                <h3 className="text-sm font-medium text-gray-300 mb-3 uppercase tracking-wider">索引</h3>
                <div className="space-y-2">
                  {selectedTable.indexes.map((idx, i) => (
                    <div key={i} className="bg-gray-800 rounded p-3">
                      <p className="text-sm font-mono text-green-400">{idx.index_name}</p>
                      <p className="text-xs text-gray-400 mt-1 font-mono">{idx.index_definition}</p>
                    </div>
                  ))}
                </div>
              </div>
            )}

            {/* Foreign keys */}
            {selectedTable.foreign_keys.length > 0 && (
              <div className="mb-8">
                <h3 className="text-sm font-medium text-gray-300 mb-3 uppercase tracking-wider">外键</h3>
                <div className="overflow-x-auto">
                  <table className="w-full text-sm">
                    <thead>
                      <tr className="border-b border-gray-700">
                        <th className="text-left text-gray-400 font-medium py-2 px-3">约束名</th>
                        <th className="text-left text-gray-400 font-medium py-2 px-3">本表列</th>
                        <th className="text-left text-gray-400 font-medium py-2 px-3">引用表</th>
                        <th className="text-left text-gray-400 font-medium py-2 px-3">引用列</th>
                      </tr>
                    </thead>
                    <tbody>
                      {selectedTable.foreign_keys.map((fk, i) => (
                        <tr key={i} className="border-b border-gray-800 hover:bg-gray-800/50">
                          <td className="py-2 px-3 font-mono text-xs text-gray-400">{fk.constraint_name}</td>
                          <td className="py-2 px-3 font-mono text-white">{fk.column_name}</td>
                          <td className="py-2 px-3 font-mono text-blue-400 cursor-pointer hover:underline"
                            onClick={() => {
                              // Find and select the referenced table
                              for (const mod of Object.values(modules)) {
                                const t = mod.tables.find(t => t.table_name === fk.foreign_table);
                                if (t) {
                                  setSelectedTable(t);
                                  return;
                                }
                              }
                            }}
                          >
                            {fk.foreign_table}
                          </td>
                          <td className="py-2 px-3 font-mono text-gray-300">{fk.foreign_column}</td>
                        </tr>
                      ))}
                    </tbody>
                  </table>
                </div>
              </div>
            )}
          </div>
        ) : (
          <div className="flex items-center justify-center h-full text-gray-500">
            <p>选择左侧的表查看详细信息</p>
          </div>
        )}
      </div>
    </div>
  );
}
