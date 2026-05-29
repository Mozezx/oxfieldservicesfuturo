'use client';

import { useQuery } from '@tanstack/react-query';
import { useSearchParams, useRouter } from 'next/navigation';
import { useState } from 'react';
import { getMaterials, getCategories } from '@/lib/api';
import { ProductGrid } from '@/components/marketplace/ProductGrid';
import { CategoryNav } from '@/components/marketplace/CategoryNav';
import { MOCK_PRODUCTS, MOCK_CATEGORIES } from '@/lib/mock-products';

export default function ProdutosPage() {
  const params = useSearchParams();
  const router = useRouter();

  const [search, setSearch] = useState(params.get('q') ?? params.get('search') ?? '');

  const queryParams = {
    search: params.get('q') ?? params.get('search') ?? undefined,
    categoryId: params.get('categoryId') ?? undefined,
    page: Number(params.get('page') ?? 1),
    limit: 20,
  };

  const { data, isLoading } = useQuery({
    queryKey: ['materials', queryParams],
    queryFn: () => getMaterials(queryParams),
    retry: false,
  });

  const { data: categories = [] } = useQuery({
    queryKey: ['categories'],
    queryFn: getCategories,
    retry: false,
  });

  // Fallback para mock quando API não está disponível
  const apiProducts = data?.items ?? [];
  const useMock = !isLoading && apiProducts.length === 0;
  const displayProducts = useMock
    ? MOCK_PRODUCTS.filter(p => {
        const q = queryParams.search?.toLowerCase();
        return !q || p.name.toLowerCase().includes(q) || p.brand?.toLowerCase().includes(q);
      })
    : apiProducts;

  const displayCategories = (categories as any[]).length > 0 ? categories as any[] : MOCK_CATEGORIES;

  const handleSearch = (e: React.FormEvent) => {
    e.preventDefault();
    const url = new URLSearchParams();
    if (search) url.set('q', search);
    router.push(`/produtos?${url.toString()}`);
  };

  return (
    <div className="min-h-screen">
      {/* Header da página */}
      <div className="bg-card border-b border-border">
        <div className="max-w-7xl mx-auto px-4 py-4">
          <form onSubmit={handleSearch} className="flex gap-2 max-w-xl">
            <input
              value={search}
              onChange={e => setSearch(e.target.value)}
              placeholder="Pesquisar produtos, marcas..."
              className="flex-1 h-10 px-4 rounded-lg border-2 border-border focus:border-primary focus:outline-none text-sm bg-muted text-foreground placeholder:text-muted-foreground transition-colors"
            />
            <button
              type="submit"
              className="h-10 px-5 bg-primary hover:bg-primary/90 text-white text-sm font-semibold rounded-lg transition-colors"
            >
              Pesquisar
            </button>
          </form>
        </div>
      </div>

      <div className="max-w-7xl mx-auto px-4 py-6 space-y-5">
        {/* Categories */}
        <CategoryNav categories={displayCategories} />

        {/* Count */}
        <div className="flex items-center justify-between">
          <p className="text-sm text-muted-foreground">
            <span className="font-semibold text-foreground">{displayProducts.length}</span> produtos encontrados
            {useMock && <span className="ml-2 text-xs text-warning bg-warning/10 px-2 py-0.5 rounded-full">prévia — backend offline</span>}
          </p>
        </div>

        {/* Grid */}
        <ProductGrid
          products={displayProducts}
          loading={isLoading}
        />

        {/* Pagination */}
        {data && data.total > data.limit && (
          <div className="flex justify-center gap-2 pt-4">
            <button
              className="px-4 py-2 rounded-lg border border-border text-foreground text-sm font-medium disabled:opacity-40 hover:bg-muted transition-colors"
              disabled={queryParams.page <= 1}
              onClick={() => {
                const url = new URLSearchParams(params.toString());
                url.set('page', String(queryParams.page - 1));
                router.push(`/produtos?${url.toString()}`);
              }}
            >
              ← Anterior
            </button>
            <span className="flex items-center text-sm text-muted-foreground px-4">
              Página {queryParams.page} de {Math.ceil(data.total / data.limit)}
            </span>
            <button
              className="px-4 py-2 rounded-lg border border-border text-foreground text-sm font-medium disabled:opacity-40 hover:bg-muted transition-colors"
              disabled={queryParams.page >= Math.ceil(data.total / data.limit)}
              onClick={() => {
                const url = new URLSearchParams(params.toString());
                url.set('page', String(queryParams.page + 1));
                router.push(`/produtos?${url.toString()}`);
              }}
            >
              Próxima →
            </button>
          </div>
        )}
      </div>
    </div>
  );
}
