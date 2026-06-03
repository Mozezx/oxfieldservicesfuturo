'use client'

import { useState } from 'react'
import { format } from 'date-fns'
import { useLocale, useTranslations } from 'next-intl'
import {
  ShoppingBag,
  Clock,
  CheckCircle2,
  XCircle,
  PackageCheck,
  ChevronDown,
  ChevronUp,
  User,
  AlertCircle,
} from 'lucide-react'
import { Header } from '@/components/layout/Header'
import { Card } from '@/components/ui/Card'
import { Skeleton } from '@/components/ui/Skeleton'
import {
  useToolRequisitions,
  useReviewRequisition,
  useMarkDelivered,
  type ToolRequisition,
  type RequisitionStatus,
} from '@/lib/queries/useToolRequisitions'

// ── Status config ────────────────────────────────────────────────────────────

const STATUS_CONFIG: Record<
  RequisitionStatus,
  { label: string; icon: React.ElementType; classes: string; dotClass: string }
> = {
  PENDING_APPROVAL: {
    label: 'Aguardando',
    icon: Clock,
    classes: 'bg-warning-muted text-warning',
    dotClass: 'bg-warning',
  },
  APPROVED: {
    label: 'Aprovado',
    icon: CheckCircle2,
    classes: 'bg-success-muted text-success',
    dotClass: 'bg-success',
  },
  REJECTED: {
    label: 'Rejeitado',
    icon: XCircle,
    classes: 'bg-red-500/10 text-red-500',
    dotClass: 'bg-red-500',
  },
  DELIVERED: {
    label: 'Entregue',
    icon: PackageCheck,
    classes: 'bg-accent-muted text-accent',
    dotClass: 'bg-accent',
  },
}

const FILTER_TABS: { label: string; value: string }[] = [
  { label: 'Todos', value: '' },
  { label: 'Aguardando', value: 'PENDING_APPROVAL' },
  { label: 'Aprovado', value: 'APPROVED' },
  { label: 'Rejeitado', value: 'REJECTED' },
  { label: 'Entregue', value: 'DELIVERED' },
]

// ── Fallback ─────────────────────────────────────────────────────────────────

export function RequisitionsPageFallback() {
  const t = useTranslations('storeWorkerPage')
  return (
    <>
      <Header title={t('ordersTitle')} />
      <div className="px-4 py-6 sm:px-6 lg:px-8 space-y-4">
        {Array.from({ length: 4 }).map((_, i) => (
          <Skeleton key={i} className="h-24 w-full rounded-xl" />
        ))}
      </div>
    </>
  )
}

// ── Main page ────────────────────────────────────────────────────────────────

export function RequisitionsPageClient() {
  const t = useTranslations('storeWorkerPage')
  const [activeStatus, setActiveStatus] = useState('')
  const { data, isLoading } = useToolRequisitions(activeStatus || undefined)
  const review = useReviewRequisition()
  const deliver = useMarkDelivered()

  const items = data?.items ?? []
  const total = data?.total ?? 0

  const pendingCount = items.filter((r) => r.status === 'PENDING_APPROVAL').length

  return (
    <>
      <Header title={t('ordersTitle')} />

      <div className="w-full space-y-6 px-4 py-6 sm:px-6 lg:px-8">
        {/* Hero bar */}
        <div className="rounded-xl bg-sidebar-bg px-6 py-5 flex items-center justify-between gap-4">
          <div className="flex items-center gap-4">
            <div className="w-11 h-11 rounded-xl bg-accent/15 flex items-center justify-center shrink-0">
              <ShoppingBag className="w-5 h-5 text-accent" />
            </div>
            <div>
              <h1 className="text-xl font-bold text-white">{t('ordersTitle')}</h1>
              <p className="text-sidebar-text text-sm mt-0.5">{t('ordersSubtitle')}</p>
            </div>
          </div>
          {pendingCount > 0 && (
            <div className="flex items-center gap-2 bg-warning-muted text-warning px-3 py-1.5 rounded-lg text-sm font-semibold shrink-0">
              <AlertCircle className="w-4 h-4 shrink-0" />
              {pendingCount} a aguardar
            </div>
          )}
        </div>

        {/* KPI row */}
        <div className="grid grid-cols-2 gap-4 sm:grid-cols-4">
          {(
            [
              ['PENDING_APPROVAL', 'Aguardando'],
              ['APPROVED', 'Aprovados'],
              ['REJECTED', 'Rejeitados'],
              ['DELIVERED', 'Entregues'],
            ] as const
          ).map(([status, label]) => {
            const cfg = STATUS_CONFIG[status]
            const Icon = cfg.icon
            const count = (data?.items ?? []).filter((r) => r.status === status).length
            return (
              <Card key={status} className="flex items-center gap-3 cursor-pointer" onClick={() => setActiveStatus(activeStatus === status ? '' : status)}>
                <div className={`w-9 h-9 rounded-lg flex items-center justify-center shrink-0 ${cfg.classes}`}>
                  <Icon className="w-4 h-4" />
                </div>
                <div>
                  <p className="text-xl font-bold text-text-primary">{isLoading ? '—' : count}</p>
                  <p className="text-xs text-text-secondary">{label}</p>
                </div>
              </Card>
            )
          })}
        </div>

        {/* Filter tabs */}
        <div className="flex gap-1 border-b border-border pb-0">
          {FILTER_TABS.map((tab) => (
            <button
              key={tab.value}
              type="button"
              onClick={() => setActiveStatus(tab.value)}
              className={`px-4 py-2 text-sm font-medium border-b-2 transition-colors ${
                activeStatus === tab.value
                  ? 'border-accent text-accent'
                  : 'border-transparent text-text-secondary hover:text-text-primary'
              }`}
            >
              {tab.label}
              {tab.value === 'PENDING_APPROVAL' && pendingCount > 0 && (
                <span className="ml-1.5 bg-warning text-white text-xs px-1.5 py-0.5 rounded-full">
                  {pendingCount}
                </span>
              )}
            </button>
          ))}
        </div>

        {/* Content */}
        {isLoading ? (
          <div className="space-y-3">
            {Array.from({ length: 5 }).map((_, i) => (
              <Skeleton key={i} className="h-20 w-full rounded-xl" />
            ))}
          </div>
        ) : items.length === 0 ? (
          <div className="flex flex-col items-center justify-center py-16 text-center">
            <ShoppingBag className="w-12 h-12 text-text-disabled mb-4" />
            <p className="text-base font-semibold text-text-primary">Nenhum pedido encontrado</p>
            <p className="text-sm text-text-secondary mt-1">
              {activeStatus ? 'Tenta outro filtro.' : 'Ainda não há pedidos de compra.'}
            </p>
          </div>
        ) : (
          <div className="space-y-3">
            <p className="text-xs text-text-secondary">{total} pedido{total !== 1 ? 's' : ''}</p>
            {items.map((req) => (
              <RequisitionRow
                key={req.id}
                req={req}
                onApprove={() => review.mutate({ id: req.id, status: 'APPROVED' })}
                onReject={() => review.mutate({ id: req.id, status: 'REJECTED' })}
                onDeliver={() => deliver.mutate(req.id)}
                isPending={review.isPending || deliver.isPending}
              />
            ))}
          </div>
        )}
      </div>
    </>
  )
}

// ── Row card ─────────────────────────────────────────────────────────────────

function RequisitionRow({
  req,
  onApprove,
  onReject,
  onDeliver,
  isPending,
}: {
  req: ToolRequisition
  onApprove: () => void
  onReject: () => void
  onDeliver: () => void
  isPending: boolean
}) {
  const t = useTranslations('storeWorkerPage')
  const locale = useLocale()
  const [expanded, setExpanded] = useState(false)
  const cfg = STATUS_CONFIG[req.status]
  const Icon = cfg.icon
  const shortId = req.id.slice(0, 8).toUpperCase()
  const itemTotal = req.items.reduce((s, i) => s + Number(i.lineTotal), 0)

  return (
    <div className="rounded-xl border border-border bg-surface overflow-hidden transition-shadow hover:shadow-md">
      {/* Main row */}
      <div className="flex items-center gap-4 px-5 py-4">
        {/* Avatar */}
        <div className="shrink-0">
          {req.worker.user.avatarUrl ? (
            <img
              src={req.worker.user.avatarUrl}
              alt={req.worker.user.name}
              className="w-9 h-9 rounded-full object-cover"
            />
          ) : (
            <div className="w-9 h-9 rounded-full bg-accent/15 flex items-center justify-center">
              <User className="w-4 h-4 text-accent" />
            </div>
          )}
        </div>

        {/* Worker + ID */}
        <div className="min-w-0 flex-1">
          <p className="text-sm font-semibold text-text-primary truncate">{req.worker.user.name}</p>
          <p className="text-xs text-text-secondary font-mono">PED-{shortId}</p>
        </div>

        {/* Date */}
        <div className="hidden sm:block text-right shrink-0">
          <p className="text-xs text-text-secondary">
            {format(new Date(req.createdAt), 'dd/MM/yyyy')}
          </p>
          <p className="text-xs text-text-disabled">
            {format(new Date(req.createdAt), 'HH:mm')}
          </p>
        </div>

        {/* Items + total */}
        <div className="hidden md:block text-right shrink-0 min-w-[80px]">
          <p className="text-sm font-bold text-text-primary">
            €{itemTotal.toFixed(2).replace('.', ',')}
          </p>
          <p className="text-xs text-text-secondary">
            {req.items.length} {req.items.length === 1 ? 'item' : 'itens'}
          </p>
        </div>

        {/* Status badge */}
        <span className={`inline-flex items-center gap-1.5 px-2.5 py-1 rounded-lg text-xs font-semibold shrink-0 ${cfg.classes}`}>
          <Icon className="w-3.5 h-3.5" />
          {cfg.label}
        </span>

        {/* Actions */}
        <div className="flex items-center gap-2 shrink-0">
          {req.status === 'PENDING_APPROVAL' && (
            <>
              <button
                type="button"
                disabled={isPending}
                onClick={onApprove}
                className="px-3 py-1.5 rounded-lg bg-success-muted text-success text-xs font-semibold hover:bg-success/20 transition-colors disabled:opacity-50"
              >
                Aprovar
              </button>
              <button
                type="button"
                disabled={isPending}
                onClick={onReject}
                className="px-3 py-1.5 rounded-lg bg-red-500/10 text-red-500 text-xs font-semibold hover:bg-red-500/20 transition-colors disabled:opacity-50"
              >
                Rejeitar
              </button>
            </>
          )}
          {req.status === 'APPROVED' && (
            <button
              type="button"
              disabled={isPending}
              onClick={onDeliver}
              className="px-3 py-1.5 rounded-lg bg-accent-muted text-accent text-xs font-semibold hover:bg-accent/20 transition-colors disabled:opacity-50"
            >
              Entregue
            </button>
          )}
          <button
            type="button"
            onClick={() => setExpanded((v) => !v)}
            className="p-1.5 rounded-lg text-text-secondary hover:text-text-primary hover:bg-surface-hover transition-colors"
            aria-label={expanded ? 'Colapsar' : 'Expandir'}
          >
            {expanded ? <ChevronUp className="w-4 h-4" /> : <ChevronDown className="w-4 h-4" />}
          </button>
        </div>
      </div>

      {/* Expanded items */}
      {expanded && (
        <div className="border-t border-border bg-surface-raised px-5 py-3 space-y-2">
          {req.items.map((item) => (
            <div key={item.id} className="flex items-center justify-between gap-3 text-sm">
              <div className="min-w-0">
                <span className="text-text-primary font-medium truncate block">{item.productName}</span>
                {item.productCode && (
                  <span className="text-xs text-text-disabled font-mono">{item.productCode}</span>
                )}
              </div>
              <div className="flex items-center gap-4 shrink-0 text-right">
                <span className="text-text-secondary text-xs">{item.quantity}×</span>
                <span className="text-xs text-text-secondary">
                  €{Number(item.unitPrice).toFixed(2).replace('.', ',')}
                </span>
                <span className="text-sm font-semibold text-text-primary w-20 text-right">
                  {Number(item.unitPrice) === 0 ? (
                    <span className="text-warning text-xs font-bold">PROMO</span>
                  ) : (
                    `€${Number(item.lineTotal).toFixed(2).replace('.', ',')}`
                  )}
                </span>
              </div>
            </div>
          ))}
          <div className="flex justify-between items-center pt-2 border-t border-border">
            <span className="text-xs text-text-secondary">{t('orderTotal')}</span>
            <span className="text-base font-bold text-text-primary">
              {new Intl.NumberFormat(locale, { style: 'currency', currency: 'EUR' }).format(itemTotal)}
            </span>
          </div>
          {req.notes && (
            <p className="text-xs text-text-secondary italic mt-1">Nota: {req.notes}</p>
          )}
          {req.reviewedBy && (
            <p className="text-xs text-text-disabled mt-1">
              Revisto por <span className="text-text-secondary">{req.reviewedBy.name}</span>
              {req.reviewedAt && ` · ${format(new Date(req.reviewedAt), 'dd/MM/yyyy HH:mm')}`}
            </p>
          )}
        </div>
      )}
    </div>
  )
}
