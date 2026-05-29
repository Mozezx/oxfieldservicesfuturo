'use client';

import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import { getMySupplier, getMaterialsBySupplier, api } from '@/lib/api';
import { Button } from '@/components/ui/button';
import { Plus, Edit, EyeOff, Eye, Package } from 'lucide-react';
import Link from 'next/link';
import { toast } from 'sonner';
import Image from 'next/image';

export default function ProdutosPage() {
  const qc = useQueryClient();
  const { data: supplier } = useQuery({ queryKey: ['my-supplier'], queryFn: getMySupplier });

  const { data, isLoading } = useQuery({
    queryKey: ['my-materials', supplier?.id],
    queryFn: () => getMaterialsBySupplier(supplier!.id, { limit: 50 }),
    enabled: !!supplier?.id,
  });

  const toggleMutation = useMutation({
    mutationFn: ({ id, active }: { id: string; active: boolean }) =>
      api.patch(`/workhub/materials/${id}`, { active }).then((r: any) => r.data),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['my-materials'] });
      toast.success('Produto atualizado');
    },
  });

  if (isLoading) {
    return (
      <div className="p-8">
        <div className="grid grid-cols-2 sm:grid-cols-3 lg:grid-cols-4 gap-4 mt-16">
          {[...Array(8)].map((_, i) => (
            <div key={i} className="aspect-[3/4] rounded-lg bg-card animate-pulse" />
          ))}
        </div>
      </div>
    );
  }

  const items = data?.items ?? [];

  return (
    <div className="min-h-screen bg-forge-grid">
      <div className="p-8 space-y-7 max-w-6xl">

        {/* Header */}
        <div className="flex items-end justify-between gap-4">
          <div>
            <p
              className="text-[10px] font-bold tracking-[0.2em] uppercase mb-1.5"
              style={{ color: 'var(--color-muted-foreground)', fontFamily: 'var(--font-dm-mono), monospace' }}
            >
              Catálogo
            </p>
            <h1 className="text-[2rem] leading-tight font-display">Meus Produtos</h1>
            {items.length > 0 && (
              <p className="text-sm text-muted-foreground mt-1">
                {items.length} produto{items.length !== 1 ? 's' : ''} cadastrado{items.length !== 1 ? 's' : ''}
              </p>
            )}
          </div>
          <Button asChild size="sm">
            <Link href="/produtos/novo">
              <Plus className="h-3.5 w-3.5 mr-1.5" />
              Novo produto
            </Link>
          </Button>
        </div>

        {/* Empty state */}
        {items.length === 0 && (
          <div className="flex flex-col items-center justify-center py-28 space-y-5">
            <div
              className="w-16 h-16 rounded-full flex items-center justify-center"
              style={{ background: 'var(--color-muted)' }}
            >
              <Package className="h-7 w-7 text-muted-foreground" />
            </div>
            <div className="text-center">
              <h3 className="font-medium">Nenhum produto ainda</h3>
              <p className="text-sm text-muted-foreground mt-1">
                Cadastre seu primeiro produto para começar a vender na OXHUB.
              </p>
            </div>
            <Button asChild size="sm">
              <Link href="/produtos/novo">Cadastrar produto</Link>
            </Button>
          </div>
        )}

        {/* Product Grid */}
        {items.length > 0 && (
          <div className="grid grid-cols-2 sm:grid-cols-3 lg:grid-cols-4 gap-4 animate-fade-in">
            {items.map((product: any) => (
              <div
                key={product.id}
                className="group relative rounded-lg border border-border overflow-hidden bg-card"
              >
                {/* Image */}
                <div
                  className="relative aspect-square overflow-hidden"
                  style={{ background: 'var(--color-muted)' }}
                >
                  {product.images?.[0] ? (
                    <Image
                      src={product.images[0]}
                      alt={product.name}
                      fill
                      className="object-cover transition-transform duration-300 group-hover:scale-105"
                      sizes="(max-width: 640px) 50vw, (max-width: 1024px) 33vw, 25vw"
                    />
                  ) : (
                    <div className="absolute inset-0 flex items-center justify-center">
                      <Package className="h-8 w-8 text-muted-foreground/20" />
                    </div>
                  )}

                  {/* Active indicator dot */}
                  <div
                    className="absolute top-2.5 right-2.5 w-2 h-2 rounded-full ring-2 ring-card"
                    style={{
                      background: product.active
                        ? 'var(--color-success)'
                        : 'var(--color-muted-foreground)',
                    }}
                  />
                </div>

                {/* Info */}
                <div className="p-3">
                  <p className="text-[13px] font-medium line-clamp-1 leading-snug">
                    {product.name}
                  </p>
                  <p className="text-[11px] text-muted-foreground mt-0.5">{product.category.name}</p>
                  <div className="flex items-center justify-between mt-2.5">
                    <span
                      className="text-[13px] font-bold leading-none"
                      style={{ color: 'var(--color-primary)', fontFamily: 'var(--font-dm-mono), monospace' }}
                    >
                      €{product.price.toFixed(2)}
                      <span
                        className="text-[10px] font-normal"
                        style={{ color: 'var(--color-muted-foreground)', fontFamily: 'var(--font-barlow), sans-serif' }}
                      >
                        /{product.unit}
                      </span>
                    </span>
                    <span className="text-[10px] text-muted-foreground">
                      Est. {product.stock}
                    </span>
                  </div>
                </div>

                {/* Hover overlay */}
                <div
                  className="absolute inset-0 flex items-center justify-center gap-2 opacity-0 group-hover:opacity-100 transition-opacity duration-200"
                  style={{ background: 'color-mix(in oklch, var(--color-card) 90%, transparent)' }}
                >
                  <button
                    onClick={() =>
                      toggleMutation.mutate({ id: product.id, active: !product.active })
                    }
                    className="p-2.5 rounded-md transition-colors"
                    style={{ background: 'var(--color-muted)' }}
                    title={product.active ? 'Desativar' : 'Ativar'}
                  >
                    {product.active ? (
                      <EyeOff className="h-4 w-4" />
                    ) : (
                      <Eye className="h-4 w-4" />
                    )}
                  </button>
                  <Link
                    href={`/produtos/${product.id}`}
                    className="p-2.5 rounded-md transition-colors"
                    style={{
                      background: 'var(--color-primary)',
                      color: 'var(--color-primary-foreground)',
                    }}
                  >
                    <Edit className="h-4 w-4" />
                  </Link>
                </div>
              </div>
            ))}
          </div>
        )}
      </div>
    </div>
  );
}
