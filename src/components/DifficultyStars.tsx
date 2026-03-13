'use client';

interface DifficultyStarsProps {
  difficulty: number;
  max?: number;
  size?: 'sm' | 'md';
}

/**
 * Render difficulty as filled/empty stars.
 */
export default function DifficultyStars({ difficulty, max = 5, size = 'sm' }: DifficultyStarsProps) {
  const sizeClass = size === 'sm' ? 'text-sm' : 'text-base';
  return (
    <span className={`${sizeClass} inline-flex gap-0.5`} title={`难度: ${difficulty}/${max}`}>
      {Array.from({ length: max }, (_, i) => (
        <span key={i} className={i < difficulty ? 'text-yellow-400' : 'text-gray-600'}>
          ★
        </span>
      ))}
    </span>
  );
}
