'use client'

import { useMemo, useState } from 'react'
import { motion } from 'framer-motion'
import { Header } from '@/components/layout/Header'
import { Card } from '@/components/ui/Card'
import { Input } from '@/components/ui/Input'
import { Skeleton } from '@/components/ui/Skeleton'
import { useMarketplaceMaterials } from '@/lib/queries/useMarketplace'
import { formatCurrency } from '@/lib/utils/formatCurrency'
import { Boxes, Search } from 'lucide-react'

const listVariants = {
  hidden: {},
  visible: { transition: { staggerChildren: 0.04 } },
}

const itemVariants = {
  hidden: { opacity: 0, y: 8 },
  visible: { opacity: 1, y: 0, transition: { duration: 0.25 } },
}

export default function MarketplaceProdutosPage() {
  const [search, setSearch] = useState('')
  const { data, isLoading } = useMarketplaceMaterials()

  const filtered = useMemo(() =>
    data?.items?.filter(p =>
      !search ||
      p.name.toLowerCase().includes(search.toLowerCase()) ||
      p.supplier?.companyName?.toLowerCase().includes(search.toLowerCase()) ||
      p.brand?.toLowerCase().includes(search.toLowerCase()),
    ) ?? [],
  [data, search])

  const featuredCount = data?.items?.filter(p => p.featured).length ?? 0
  const inactiveCount = data?.items?.filter(p => !p.active).length ?? 0

  return (
    <div className="flex flex-col min-h-full">
      <Header title="Produtos Marketplace" />

      <div className="flex-1 p-6 space-y-6">
        {/* Stats bar + busca */}
        <div className="flex items-center justify-between gap-4 flex-wrap">
          {!isLoading && data ? (
            <div className="flex items-center gap-4 text-xs text-text-secondary">
              <span>
                <span className="font-semibold text-text-primary">{data.total}</span> produtos
              </span>
              <span className="text-border">|</span>
              <span>
                <span className="font-semibold text-accent">{featuredCount}</span> em destaque
              </span>
              <span className="text-border">|</span>
              <span>
                <span className="font-semibold text-error">{inactiveCount}</span> inativos
              </span>
            </div>
          ) : (
            <Skeleton className="h-4 w-48" />
          )}

          <div className="relative w-64">
            <Search className="absolute left-3 top-1/2 -translate-y-1/2 h-4 w-4 text-text-muted" />
            <Input
              placeholder="Buscar produto..."
              className="pl-9"
              value={search}
              onChange={e => setSearch(e.target.value)}
            />
          </div>
        </div>

        {/* Lista */}
        <Card padding={false}>
          {isLoading ? (
            <div className="p-4 space-y-3">
              {Array.from({ length: 6 }).map((_, i) => (
                <div key={i} className="flex items-center gap-4 p-2">
                  <Skeleton className="h-14 w-14 rounded-lg shrink-0" />
                  <div className="flex-1 space-y-2">
                    <Skeleton className="h-4 w-48" />
                    <Skeleton className="h-3 w-64" />
                  </div>
                  <div className="space-y-1.5 text-right">
                    <Skeleton className="h-4 w-20 ml-auto" />
                    <Skeleton className="h-3 w-16 ml-auto" />
                  </div>
                </div>
              ))}
            </div>
          ) : filtered.length === 0 ? (
            <div className="flex flex-col items-center justify-center py-16 gap-3">
              <div className="h-12 w-12 rounded-full bg-surface-hover flex items-center justify-center">
                <Boxes className="h-6 w-6 text-text-muted" />
              </div>
              <p className="text-sm text-text-secondary">Nenhum produto encontrado.</p>
              <p className="text-xs text-text-muted">Tente ajustar a busca acima.</p>
            </div>
          ) : (
            <motion.div
              initial="hidden"
              animate="visible"
              variants={listVariants}
              className="divide-y divide-divider"
            >
              {filtered.map((product: any) => (
                <motion.div
                  key={product.id}
                  variants={itemVariants}
                  className="group flex items-center gap-4 p-4 hover:bg-surface-hover transition-colors cursor-pointer"
                >
                  {/* Thumbnail 56px */}
                  <div className="h-14 w-14 rounded-lg bg-surface-hover border border-border flex items-center justify-center shrink-0 overflow-hidden">
                    {product.images?.[0] ? (
                      // eslint-disable-next-line @next/next/no-img-element
                      <img src={product.images[0]} alt={product.name} className="h-14 w-14 object-cover" />
                    ) : (
                      <Boxes className="h-6 w-6 text-text-muted" />
                    )}
                  </div>

                  {/* Info principal */}
                  <div className="flex-1 min-w-0">
                    <div className="flex items-center gap-1.5 flex-wrap">
                      <span className="font-semibold text-sm text-text-primary">{product.name}</span>
                      {!product.active && (
                        <span className="text-xs bg-surface-hover text-text-secondary border border-border px-2 py-0.5 rounded-full">
                          Inativo
                        </span>
                      )}
                      {product.featured && (
                        <span className="text-xs bg-accent/10 text-accent px-2 py-0.5 rounded-full">
                          Destaque
                        </span>
                      )}
                    </div>
                    <p className="text-xs text-text-secondary mt-0.5">
                      {product.supplier?.companyName}
                      {product.category?.name && <> · {product.category.name}</>}
                      {product.brand && <> · {product.brand}</>}
                    </p>
                  </div>

                  {/* Preço + estoque */}
                  <div className="text-right shrink-0">
                    <p className="font-mono font-bold text-sm text-text-primary">
                      {formatCurrency(product.price)}/{product.unit}
                    </p>
                    <p className="text-xs text-text-muted mt-0.5">
                      Estoque:{' '}
                      <span className={product.stock < 5 ? 'text-warning font-medium' : 'text-text-secondary'}>
                        {product.stock}
                      </span>
                    </p>
                  </div>
                </motion.div>
              ))}
            </motion.div>
          )}
        </Card>
      </div>
    </div>
  )
}
