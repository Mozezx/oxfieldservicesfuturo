'use client';

import Link from 'next/link';
import { usePathname } from 'next/navigation';
import { cn } from '@/lib/utils';

interface Category {
  id: string;
  name: string;
  slug: string;
  icon?: string;
  _count?: { materials: number };
}

interface CategoryNavProps {
  categories: Category[];
}

export function CategoryNav({ categories }: CategoryNavProps) {
  const pathname = usePathname();

  return (
    <nav className="flex gap-2 overflow-x-auto pb-2 scrollbar-hide">
      <Link
        href="/produtos"
        className={cn(
          'flex-shrink-0 flex items-center gap-1.5 px-4 py-2 rounded-full text-sm font-medium transition-colors',
          pathname === '/produtos'
            ? 'bg-primary text-primary-foreground'
            : 'bg-muted hover:bg-muted/80',
        )}
      >
        Todos
      </Link>
      {categories.map(cat => (
        <Link
          key={cat.id}
          href={`/categoria/${cat.slug}`}
          className={cn(
            'flex-shrink-0 flex items-center gap-1.5 px-4 py-2 rounded-full text-sm font-medium transition-colors',
            pathname === `/categoria/${cat.slug}`
              ? 'bg-primary text-primary-foreground'
              : 'bg-muted hover:bg-muted/80',
          )}
        >
          {cat.icon && <span>{cat.icon}</span>}
          {cat.name}
        </Link>
      ))}
    </nav>
  );
}
