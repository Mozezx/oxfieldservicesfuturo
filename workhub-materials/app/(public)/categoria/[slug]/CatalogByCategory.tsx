'use client';

import { useQuery } from '@tanstack/react-query';
import { getMaterials } from '@/lib/api';
import { ProductGrid } from '@/components/marketplace/ProductGrid';

interface Props {
  categoryId: string;
  categoryName: string;
}

export function CatalogByCategory({ categoryId }: Props) {
  const { data, isLoading } = useQuery({
    queryKey: ['materials', { categoryId }],
    queryFn: () => getMaterials({ categoryId, limit: 40 }),
  });

  return (
    <div className="space-y-4">
      <p className="text-sm text-muted-foreground">{data?.total ?? 0} produtos</p>
      <ProductGrid products={data?.items ?? []} loading={isLoading} />
    </div>
  );
}
