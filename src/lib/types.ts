export interface QuestionStep {
  step: number;
  hint: string;
}

export interface Question {
  id: number;
  category: string;
  title: string;
  difficulty: number;
  description: string;
  knowledge_points: string;
  tech_tips: string;
  steps: QuestionStep[];
  tips: string[];
  hint: string;
  type: 'query' | 'design';
  answer_sql: string;
  answer_explanation: string;
  tags: string[];
}

export interface GradeResult {
  passed: boolean;
  message: string;
  userRowCount: number;
  expectedRowCount: number;
  userColumns: string[];
  expectedColumns: string[];
  mismatchedRows?: number;
}

export interface ExecuteResult {
  rows: Record<string, unknown>[];
  fields: { name: string; dataTypeID: number }[];
  rowCount: number;
  duration: number;
  error?: string;
}

export interface KimiReviewResult {
  review: string;
  error?: string;
}

export interface SchemaTable {
  table_name: string;
  module: string;
  row_count: number;
  columns: SchemaColumn[];
  indexes: SchemaIndex[];
  foreign_keys: SchemaForeignKey[];
}

export interface SchemaColumn {
  column_name: string;
  data_type: string;
  is_nullable: string;
  column_default: string | null;
  constraint_type?: string;
}

export interface SchemaIndex {
  index_name: string;
  index_definition: string;
}

export interface SchemaForeignKey {
  constraint_name: string;
  column_name: string;
  foreign_table: string;
  foreign_column: string;
}

/** Category metadata for display */
export const CATEGORIES: Record<string, { label: string; color: string }> = {
  basic_query: { label: '基础查询', color: 'bg-green-600' },
  join: { label: '多表连接', color: 'bg-blue-600' },
  aggregation: { label: '聚合分组', color: 'bg-purple-600' },
  subquery_cte: { label: '子查询与CTE', color: 'bg-yellow-600' },
  window_function: { label: '窗口函数', color: 'bg-orange-600' },
  dml: { label: 'DML操作', color: 'bg-teal-600' },
  performance: { label: '性能优化', color: 'bg-indigo-600' },
  postgresql: { label: 'PostgreSQL特性', color: 'bg-cyan-600' },
  table_design: { label: '表结构设计', color: 'bg-pink-600' },
  normalization: { label: '范式与反范式', color: 'bg-rose-600' },
  index_strategy: { label: '索引策略', color: 'bg-amber-600' },
  constraints: { label: '约束与完整性', color: 'bg-lime-600' },
  partitioning: { label: '分区与归档', color: 'bg-sky-600' },
  advanced_patterns: { label: '高级模式', color: 'bg-red-600' },
  scenario_design: { label: '场景设计', color: 'bg-fuchsia-600' },
};
