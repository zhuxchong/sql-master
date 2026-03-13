'use client';

interface KimiPanelProps {
  review: string | null;
  loading: boolean;
  error?: string;
  onClose: () => void;
}

/**
 * Slide-out panel showing Kimi AI review results.
 */
export default function KimiPanel({ review, loading, error, onClose }: KimiPanelProps) {
  return (
    <div className="fixed inset-y-0 right-0 w-[480px] max-w-full bg-gray-900 border-l border-gray-700 shadow-2xl z-40 flex flex-col">
      <div className="flex items-center justify-between px-4 py-3 border-b border-gray-700">
        <h3 className="text-white font-medium">Kimi AI 评审</h3>
        <button
          onClick={onClose}
          className="text-gray-400 hover:text-white text-xl leading-none"
        >
          &times;
        </button>
      </div>
      <div className="flex-1 overflow-auto p-4">
        {loading && (
          <div className="flex items-center gap-2 text-gray-400">
            <div className="animate-spin h-4 w-4 border-2 border-gray-400 border-t-transparent rounded-full" />
            <span>正在评审中...</span>
          </div>
        )}
        {error && (
          <div className="rounded bg-red-900/50 border border-red-700 p-3 text-red-300 text-sm">
            {error}
          </div>
        )}
        {review && !loading && (
          <div className="prose prose-invert prose-sm max-w-none text-gray-300 whitespace-pre-wrap">
            {review}
          </div>
        )}
      </div>
    </div>
  );
}
