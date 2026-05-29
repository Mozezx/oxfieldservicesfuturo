'use client'

import { useState } from 'react'
import { motion } from 'framer-motion'
import { Header } from '@/components/layout/Header'
import { Card } from '@/components/ui/Card'
import { Button } from '@/components/ui/Button'
import { Skeleton } from '@/components/ui/Skeleton'
import { MarketplaceKpiCard } from '@/components/features/marketplace/MarketplaceKpiCard'
import { MarketplaceStatusBadge } from '@/components/features/marketplace/MarketplaceStatusBadge'
import { useSuppliers, useApproveSupplier, useRejectSupplier } from '@/lib/queries/useMarketplace'
import { Building2, Hourglass, BadgeCheck, Ban } from 'lucide-react'
import { toast } from 'sonner'

const FILTER_LABELS: Record<string, string> = {
  PENDING: 'Pendentes',
  APPROVED: 'Aprovados',
  REJECTED: 'Recusados',
}

const listVariants = {
  hidden: {},
  visible: { transition: { staggerChildren: 0.04 } },
}

const itemVariants = {
  hidden: { opacity: 0, y: 8 },
  visible: { opacity: 1, y: 0, transition: { duration: 0.25 } },
}

export default function MarketplaceFornecedoresPage() {
  const [filter, setFilter] = useState<string | undefined>(undefined)
  const { data, isLoading } = useSuppliers(filter)
  const approveMutation = useApproveSupplier()
  const rejectMutation = useRejectSupplier()

  const allItems = data?.items ?? []
  const pending  = allItems.filter(s => s.status === 'PENDING').length
  const approved = allItems.filter(s => s.status === 'APPROVED').length
  const rejected = allItems.filter(s => s.status === 'REJECTED').length

  return (
    <div className="flex flex-col min-h-full">
      <Header title="Fornecedores Marketplace" />

      <div className="flex-1 p-6 space-y-6">
        {/* KPIs */}
        <div className="grid grid-cols-2 sm:grid-cols-4 gap-4">
          <MarketplaceKpiCard
            label="Total"
            value={isLoading ? null : data?.total ?? 0}
            icon={Building2}
            iconBg="bg-accent/10"
            iconColor="text-accent"
            delay={0}
          />
          <MarketplaceKpiCard
            label="Pendentes"
            value={isLoading ? null : pending}
            icon={Hourglass}
            iconBg="bg-warning-muted"
            iconColor="text-warning"
            highlight={pending > 0}
            delay={0.05}
          />
          <MarketplaceKpiCard
            label="Aprovados"
            value={isLoading ? null : approved}
            icon={BadgeCheck}
            iconBg="bg-success-muted"
            iconColor="text-success"
            delay={0.10}
          />
          <MarketplaceKpiCard
            label="Recusados"
            value={isLoading ? null : rejected}
            icon={Ban}
            iconBg="bg-error-muted"
            iconColor="text-error"
            delay={0.15}
          />
        </div>

        {/* Filtros */}
        <div className="flex gap-2 border-b border-border pb-2">
          {([undefined, 'PENDING', 'APPROVED', 'REJECTED'] as const).map(s => (
            <Button
              key={s ?? 'all'}
              variant={filter === s ? 'primary' : 'outline'}
              size="sm"
              onClick={() => setFilter(s)}
            >
              {s ? (FILTER_LABELS[s] ?? s) : 'Todos'}
            </Button>
          ))}
        </div>

        {/* Lista */}
        <Card padding={false}>
          {isLoading ? (
            <div className="p-4 space-y-3">
              {Array.from({ length: 5 }).map((_, i) => (
                <div key={i} className="flex items-center gap-4 p-2">
                  <Skeleton className="h-10 w-10 rounded-lg shrink-0" />
                  <div className="flex-1 space-y-2">
                    <Skeleton className="h-4 w-40" />
                    <Skeleton className="h-3 w-56" />
                  </div>
                </div>
              ))}
            </div>
          ) : allItems.length === 0 ? (
            <div className="flex flex-col items-center justify-center py-16 gap-3">
              <div className="h-12 w-12 rounded-full bg-surface-hover flex items-center justify-center">
                <Building2 className="h-6 w-6 text-text-muted" />
              </div>
              <p className="text-sm text-text-secondary">Nenhum fornecedor encontrado.</p>
              <p className="text-xs text-text-muted">Tente ajustar os filtros acima.</p>
            </div>
          ) : (
            <motion.div
              initial="hidden"
              animate="visible"
              variants={listVariants}
              className="divide-y divide-divider"
            >
              {allItems.map(supplier => (
                <motion.div
                  key={supplier.id}
                  variants={itemVariants}
                  className="group flex items-center gap-4 p-4 hover:bg-surface-hover transition-colors"
                >
                  {/* Avatar inicial */}
                  <div className="h-10 w-10 rounded-lg bg-accent/10 flex items-center justify-center shrink-0">
                    <span className="text-sm font-bold text-accent">
                      {supplier.companyName.charAt(0).toUpperCase()}
                    </span>
                  </div>

                  {/* Info principal */}
                  <div className="flex-1 min-w-0">
                    <div className="flex items-center gap-2 flex-wrap">
                      <span className="font-semibold text-sm text-text-primary">{supplier.companyName}</span>
                      <MarketplaceStatusBadge status={supplier.status} label={FILTER_LABELS[supplier.status] ?? supplier.status} />
                    </div>
                    <p className="text-xs text-text-secondary mt-0.5">{supplier.email}</p>
                    <p className="text-xs text-text-muted mt-0.5">
                      {supplier.city && `${supplier.city} · `}
                      Comissão: <span className="font-medium text-text-secondary">{supplier.commissionPct}%</span>
                      {' · '}{supplier._count?.materials ?? 0} produtos
                      {' · '}{supplier._count?.orders ?? 0} pedidos
                    </p>
                  </div>

                  {/* Ações */}
                  {supplier.status === 'PENDING' && (
                    <div className="flex gap-2 shrink-0">
                      <Button
                        size="sm"
                        variant="primary"
                        onClick={() =>
                          approveMutation.mutate(supplier.id, {
                            onSuccess: () => toast.success('Fornecedor aprovado'),
                            onError: (e: any) => toast.error(e?.response?.data?.message ?? 'Erro'),
                          })
                        }
                        disabled={approveMutation.isPending}
                      >
                        Aprovar
                      </Button>
                      <Button
                        size="sm"
                        variant="secondary"
                        onClick={() =>
                          rejectMutation.mutate(supplier.id, {
                            onSuccess: () => toast.success('Fornecedor recusado'),
                            onError: (e: any) => toast.error(e?.response?.data?.message ?? 'Erro'),
                          })
                        }
                        disabled={rejectMutation.isPending}
                      >
                        Recusar
                      </Button>
                    </div>
                  )}
                </motion.div>
              ))}
            </motion.div>
          )}
        </Card>
      </div>
    </div>
  )
}
