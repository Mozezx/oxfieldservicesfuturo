'use client'

import { useState } from 'react'
import { motion } from 'framer-motion'
import { Header } from '@/components/layout/Header'
import { Card } from '@/components/ui/Card'
import { Skeleton } from '@/components/ui/Skeleton'
import { MarketplaceKpiCard } from '@/components/features/marketplace/MarketplaceKpiCard'
import { MarketplaceStatusBadge } from '@/components/features/marketplace/MarketplaceStatusBadge'
import { useMarketplaceOrders } from '@/lib/queries/useMarketplace'
import { BarChart3, Receipt, ShoppingCart } from 'lucide-react'
import { formatCurrency } from '@/lib/utils/formatCurrency'
import { cn } from '@/lib/utils/cn'

const STATUS_LABELS: Record<string, string> = {
  PENDING_PAYMENT: 'Aguardando pag.',
  PAID: 'Pago',
  CONFIRMED: 'Confirmado',
  PREPARING: 'Preparando',
  DISPATCHED: 'Enviado',
  DELIVERED: 'Entregue',
  CANCELLED: 'Cancelado',
  REFUNDED: 'Reembolsado',
}

const FILTER_TABS = [
  { value: undefined,     label: 'Todos' },
  { value: 'PAID',        label: 'Pago' },
  { value: 'PREPARING',   label: 'Preparando' },
  { value: 'DISPATCHED',  label: 'Enviado' },
  { value: 'DELIVERED',   label: 'Entregue' },
  { value: 'CANCELLED',   label: 'Cancelado' },
] as const

const listVariants = {
  hidden: {},
  visible: { transition: { staggerChildren: 0.04 } },
}

const itemVariants = {
  hidden: { opacity: 0, y: 8 },
  visible: { opacity: 1, y: 0, transition: { duration: 0.25 } },
}

export default function MarketplacePedidosPage() {
  const [filter, setFilter] = useState<string | undefined>(undefined)
  const { data, isLoading } = useMarketplaceOrders(filter)

  const totalGMV        = data?.items?.reduce((s, o) => s + o.total, 0) ?? 0
  const totalCommission = data?.items?.reduce((s, o) => s + o.commissionAmt, 0) ?? 0

  return (
    <div className="flex flex-col min-h-full">
      <Header title="Pedidos Marketplace" />

      <div className="flex-1 p-6 space-y-6">
        {/* KPIs */}
        <div className="grid grid-cols-3 gap-4">
          <MarketplaceKpiCard
            label="Volume total (GMV)"
            value={isLoading ? null : formatCurrency(totalGMV)}
            icon={BarChart3}
            iconBg="bg-accent/10"
            iconColor="text-accent"
            delay={0}
          />
          <MarketplaceKpiCard
            label="Comissão OXHUB"
            value={isLoading ? null : formatCurrency(totalCommission)}
            icon={Receipt}
            iconBg="bg-success-muted"
            iconColor="text-success"
            subLabel="receita da plataforma"
            delay={0.05}
          />
          <MarketplaceKpiCard
            label="Total de pedidos"
            value={isLoading ? null : data?.total ?? 0}
            icon={ShoppingCart}
            iconBg="bg-info-muted"
            iconColor="text-info"
            delay={0.10}
          />
        </div>

        {/* Filtros tipo tab com indicador animado */}
        <div className="flex border-b border-border overflow-x-auto">
          {FILTER_TABS.map(tab => (
            <button
              key={tab.value ?? 'all'}
              onClick={() => setFilter(tab.value)}
              className={cn(
                'relative px-4 py-2.5 text-sm font-medium transition-colors whitespace-nowrap shrink-0 focus:outline-none',
                filter === tab.value
                  ? 'text-accent'
                  : 'text-text-secondary hover:text-text-primary',
              )}
            >
              {tab.label}
              {filter === tab.value && (
                <motion.div
                  layoutId="pedidos-tab-indicator"
                  className="absolute bottom-0 left-0 right-0 h-0.5 bg-accent"
                  transition={{ type: 'spring', damping: 30, stiffness: 350 }}
                />
              )}
            </button>
          ))}
        </div>

        {/* Lista */}
        <Card padding={false}>
          {isLoading ? (
            <div className="p-4 space-y-3">
              {Array.from({ length: 8 }).map((_, i) => (
                <div key={i} className="flex items-center gap-4 p-2">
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
          ) : (data?.items?.length ?? 0) === 0 ? (
            <div className="flex flex-col items-center justify-center py-16 gap-3">
              <div className="h-12 w-12 rounded-full bg-surface-hover flex items-center justify-center">
                <ShoppingCart className="h-6 w-6 text-text-muted" />
              </div>
              <p className="text-sm text-text-secondary">Nenhum pedido encontrado.</p>
              <p className="text-xs text-text-muted">Tente ajustar o filtro acima.</p>
            </div>
          ) : (
            <motion.div
              initial="hidden"
              animate="visible"
              variants={listVariants}
              className="divide-y divide-divider"
            >
              {data!.items!.map(order => (
                <motion.div
                  key={order.id}
                  variants={itemVariants}
                  className="group flex items-center gap-4 p-4 hover:bg-surface-hover transition-colors"
                >
                  <div className="flex-1 min-w-0">
                    <div className="flex items-center gap-2 flex-wrap">
                      <span className="font-mono text-xs bg-surface-hover border border-border text-text-secondary px-2 py-0.5 rounded">
                        #{order.id.slice(-8).toUpperCase()}
                      </span>
                      <MarketplaceStatusBadge
                        status={order.status}
                        label={STATUS_LABELS[order.status] ?? order.status}
                      />
                    </div>
                    <p className="font-semibold text-sm text-text-primary mt-1">
                      {order.supplier.companyName}
                    </p>
                    <p className="text-xs text-text-muted mt-0.5">
                      {order.items.length} produto(s) · {new Date(order.createdAt).toLocaleDateString('pt-PT')}
                    </p>
                  </div>

                  <div className="text-right shrink-0">
                    <p className="font-mono font-bold text-sm text-text-primary">
                      {formatCurrency(order.total)}
                    </p>
                    <p className="text-xs text-success font-medium mt-0.5">
                      comissão: {formatCurrency(order.commissionAmt)}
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
