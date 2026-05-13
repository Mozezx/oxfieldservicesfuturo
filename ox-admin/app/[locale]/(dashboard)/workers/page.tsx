'use client'

import { useState } from 'react'
import { useTranslations } from 'next-intl'
import { Header } from '@/components/layout/Header'
import { Card } from '@/components/ui/Card'
import { WorkersTable } from '@/components/features/workers/WorkersTable'
import { AddWorkerModal } from '@/components/features/workers/AddWorkerModal'
import { Skeleton } from '@/components/ui/Skeleton'
import { useWorkers } from '@/lib/queries/useWorkers'
import { Users, UserCheck, UserX, Star, Search, UserPlus } from 'lucide-react'
import { Button } from '@/components/ui/Button'

export default function WorkersPage() {
  const t = useTranslations('workers')
  const [search, setSearch] = useState('')
  const [showAddModal, setShowAddModal] = useState(false)
  const [filterAvail, setFilterAvail] = useState<'all' | 'available' | 'occupied'>('all')
  const { data: workers, isLoading } = useWorkers()

  const filtered = workers?.filter((w) => {
    const matchSearch =
      !search ||
      w.user.name.toLowerCase().includes(search.toLowerCase()) ||
      w.user.email.toLowerCase().includes(search.toLowerCase()) ||
      w.skills.some((s) => s.toLowerCase().includes(search.toLowerCase()))
    const matchAvail =
      filterAvail === 'all' ||
      (filterAvail === 'available' && w.available) ||
      (filterAvail === 'occupied' && !w.available)
    return matchSearch && matchAvail
  })

  const total = workers?.length ?? 0
  const available = workers?.filter((w) => w.available).length ?? 0
  const occupied = total - available
  const avgRating =
    total > 0
      ? (workers!.reduce((s, w) => s + Number(w.rating), 0) / total).toFixed(1)
      : '—'

  const TABS: { key: typeof filterAvail; label: string }[] = [
    { key: 'all', label: t('filterAll') },
    { key: 'available', label: t('filterAvailable') },
    { key: 'occupied', label: t('filterOccupied') },
  ]

  return (
    <>
      <Header title={t('title')} />
      <div className="p-6 space-y-6">

        {/* Page hero — navy banner */}
        <div className="rounded-xl bg-sidebar-bg text-white px-6 py-5 flex items-center justify-between gap-4 flex-wrap">
          <div>
            <h1 className="text-xl font-bold">{t('title')}</h1>
            <p className="text-sidebar-text text-sm mt-0.5">{t('subtitleCount', { count: total })}</p>
          </div>
          <div className="flex items-center gap-3 ml-auto">
            <Button
              type="button"
              variant="secondary"
              size="sm"
              className="border-white/30 bg-white/10 text-white hover:bg-white/20"
              onClick={() => setShowAddModal(true)}
            >
              <UserPlus className="w-4 h-4" />
              {t('addWorkerBtn')}
            </Button>
            <Users className="w-10 h-10 text-sidebar-text/40 shrink-0 hidden sm:block" />
          </div>
        </div>

        {/* KPI stats */}
        <div className="grid grid-cols-2 lg:grid-cols-4 gap-4">
          {isLoading ? (
            [1, 2, 3, 4].map((i) => <Skeleton key={i} className="h-20 rounded-card" />)
          ) : (
            <>
              <Card className="flex items-center gap-4">
                <div className="w-10 h-10 rounded-lg bg-accent/10 flex items-center justify-center shrink-0">
                  <Users className="w-5 h-5 text-accent" />
                </div>
                <div>
                  <p className="text-2xl font-bold text-text-primary">{total}</p>
                  <p className="text-xs text-text-secondary">{t('statTotal')}</p>
                </div>
              </Card>
              <Card className="flex items-center gap-4">
                <div className="w-10 h-10 rounded-lg bg-success-muted flex items-center justify-center shrink-0">
                  <UserCheck className="w-5 h-5 text-success" />
                </div>
                <div>
                  <p className="text-2xl font-bold text-success">{available}</p>
                  <p className="text-xs text-text-secondary">{t('statAvailable')}</p>
                </div>
              </Card>
              <Card className="flex items-center gap-4">
                <div className="w-10 h-10 rounded-lg bg-warning-muted flex items-center justify-center shrink-0">
                  <UserX className="w-5 h-5 text-warning" />
                </div>
                <div>
                  <p className="text-2xl font-bold text-warning">{occupied}</p>
                  <p className="text-xs text-text-secondary">{t('statOccupied')}</p>
                </div>
              </Card>
              <Card className="flex items-center gap-4">
                <div className="w-10 h-10 rounded-lg bg-amber-500/10 flex items-center justify-center shrink-0">
                  <Star className="w-5 h-5 text-amber-500" />
                </div>
                <div>
                  <p className="text-2xl font-bold text-text-primary">{avgRating}</p>
                  <p className="text-xs text-text-secondary">{t('statAvgRating')}</p>
                </div>
              </Card>
            </>
          )}
        </div>

        {/* Search + filter bar */}
        <div className="flex flex-col sm:flex-row gap-3">
          <div className="relative flex-1 max-w-sm">
            <Search className="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-text-disabled" />
            <input
              type="text"
              value={search}
              onChange={(e) => setSearch(e.target.value)}
              placeholder={t('searchPlaceholder')}
              className="w-full bg-surface border border-border rounded-input pl-9 pr-3 py-2 text-sm text-text-primary placeholder:text-text-disabled focus:outline-none focus:border-accent"
            />
          </div>
          <div className="flex gap-1 bg-surface-hover rounded-lg p-1 border border-border self-start">
            {TABS.map(({ key, label }) => (
              <button
                key={key}
                onClick={() => setFilterAvail(key)}
                className={`px-3 py-1.5 rounded-md text-sm font-medium transition-colors ${
                  filterAvail === key
                    ? 'bg-surface text-text-primary shadow-sm'
                    : 'text-text-secondary hover:text-text-primary'
                }`}
              >
                {label}
              </button>
            ))}
          </div>
        </div>

        {/* Table */}
        <Card padding={false}>
          <WorkersTable workers={filtered} isLoading={isLoading} />
        </Card>

        <AddWorkerModal isOpen={showAddModal} onClose={() => setShowAddModal(false)} />
      </div>
    </>
  )
}
