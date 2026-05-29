'use client';

import { useParams } from 'next/navigation';
import { useQuery } from '@tanstack/react-query';
import { getMaterials, getCategories } from '@/lib/api';
import { ProductGrid } from '@/components/marketplace/ProductGrid';
import { MOCK_CATEGORIES, MOCK_PRODUCTS } from '@/lib/mock-products';
import Link from 'next/link';
import { ArrowLeft } from '@phosphor-icons/react';

export default function CategoryPage() {
  const { slug } = useParams() as { slug: string };

  const { data: categories = [] } = useQuery({
    queryKey: ['categories'],
    queryFn: getCategories,
    retry: false,
  });

  const allCategories = (categories as any[]).length > 0 ? categories as any[] : MOCK_CATEGORIES;
  const category = allCategories.find((c: any) => c.slug === slug);

  const { data, isLoading } = useQuery({
    queryKey: ['materials-by-cat', slug],
    queryFn: () => getMaterials({ categorySlug: slug, limit: 40 }),
    enabled: !!category?.id,
    retry: false,
  });

  const apiProducts = data?.items ?? [];
  const useMock = !isLoading && apiProducts.length === 0;
  const displayProducts = useMock
    ? MOCK_PRODUCTS.filter(p => p.category.id === category?.id)
    : apiProducts;

  const categoryName = category?.name ?? slug.replace(/-/g, ' ');

  return (
    <div className="min-h-screen">
      <div className="bg-card border-b border-border">
        <div className="max-w-7xl mx-auto px-4 py-3 flex items-center gap-2 text-sm">
          <Link href="/" className="text-muted-foreground hover:text-primary transition-colors">Início</Link>
          <span className="text-muted-foreground/40">/</span>
          <Link href="/produtos" className="text-muted-foreground hover:text-primary transition-colors">Produtos</Link>
          <span className="text-muted-foreground/40">/</span>
          <span className="text-foreground font-medium capitalize">{categoryName}</span>
        </div>
      </div>

      <div className="max-w-7xl mx-auto px-4 py-6 space-y-5">
        <div className="flex items-center gap-4">
          <Link href="/produtos" className="flex items-center gap-1.5 text-sm text-muted-foreground hover:text-primary transition-colors">
            <ArrowLeft weight="bold" className="h-4 w-4" />
            Voltar
          </Link>
          <div>
            <h1 className="text-xl font-black text-foreground capitalize">{categoryName}</h1>
            <p className="text-sm text-muted-foreground">
              {displayProducts.length} produtos
              {useMock && <span className="ml-2 text-xs text-warning bg-warning/10 px-2 py-0.5 rounded-full">prévia</span>}
            </p>
          </div>
        </div>

        <ProductGrid products={displayProducts} loading={isLoading} />

        {displayProducts.length === 0 && !isLoading && (
          <div className="text-center py-20 space-y-3">
            <p className="text-muted-foreground text-lg">Nenhum produto nesta categoria ainda.</p>
            <Link href="/produtos" className="inline-flex items-center gap-2 text-primary font-semibold text-sm hover:underline">
              <ArrowLeft weight="bold" className="h-4 w-4" /> Ver todos os produtos
            </Link>
          </div>
        )}
      </div>
    </div>
  );
}
