'use client'

import { useEffect, useMemo, useState } from 'react'
import { useSearchParams } from 'next/navigation'
import { useRouter } from '@/i18n/navigation'
import { useTranslations } from 'next-intl'
import { Header } from '@/components/layout/Header'
import { ToolCheckoutTable } from '@/components/features/tools/ToolCheckoutTable'
import { NewToolModal } from '@/components/features/tools/NewToolModal'
import { ToolWorkspace, type WorkspaceMetric } from '@/components/features/tools/ToolWorkspace'
import { ToolGrid } from '@/components/features/tools/ToolGrid'
import {
  useTools,
  useToolCategories,
  useToolCheckouts,
  useConfirmReturnCheckout,
  useForceReturnCheckout,
} from '@/lib/queries/useTools'
import { Hammer, Package, AlertTriangle, Layers, CheckCircle2 } from 'lucide-react'

export function ToolsPageFallback() {
  const t = useTranslations('toolsPage')
  return (
    <>
      <Header title={t('title')} />
      <div className="px-4 py-6 sm:px-6 lg:px-8">
        <p className="text-sm text-text-secondary">{t('loading')}</p>
      </div>
    </>
  )
}

export function ToolsPageClient() {
  const t = useTranslations('toolsPage')
  const searchParams = useSearchParams()
  const router = useRouter()
  const [categoryId, setCategoryId] = useState<string>('')
  const [search, setSearch] = useState('')
  const [inUseOnly, setInUseOnly] = useState(false)
  const [newToolOpen, setNewToolOpen] = useState(false)

  const { data: categories } = useToolCategories()
  const { data: tools, isLoading } = useTools(categoryId ? { categoryId } : undefined)
  const { data: checkouts, isLoading: loadingCo } = useToolCheckouts()
  const confirmReturn = useConfirmReturnCheckout()
  const forceReturn = useForceReturnCheckout()

  const filtered = useMemo(() => {
    if (!tools) return []
    return tools.filter((x) => {
      if (inUseOnly && (x.checkouts?.length ?? 0) === 0) return false
      if (search && !x.name.toLowerCase().includes(search.toLowerCase())) return false
      return true
    })
  }, [tools, inUseOnly, search])

  useEffect(() => {
    if (searchParams.get('newTool') === '1') {
      setNewToolOpen(true)
      router.replace('/tools', { scroll: false })
    }
  }, [searchParams, router])

  const totalTools = tools?.length ?? 0
  const inUseCount = checkouts?.length ?? 0
  const categoryCount = categories?.length ?? 0

  const metrics: WorkspaceMetric[] = [
    { icon: Package, label: t('statTotal'), value: totalTools, tone: 'accent', loading: isLoading },
    { icon: AlertTriangle, label: t('statInUse'), value: inUseCount, tone: 'warning', loading: loadingCo },
    { icon: Layers, label: t('statCategories'), value: categoryCount, tone: 'default' },
  ]

  return (
    <>
      <ToolWorkspace
        headerTitle={t('title')}
        icon={Hammer}
        title={t('pageTitle')}
        subtitle={t('subtitle')}
        primaryActionLabel={t('newTool')}
        onPrimaryAction={() => setNewToolOpen(true)}
        metrics={metrics}
        search={search}
        onSearchChange={setSearch}
        searchPlaceholder={t('searchTools')}
        categoryId={categoryId}
        onCategoryChange={setCategoryId}
        categories={categories}
        allCategoriesLabel={t('allCategories')}
        extraFilter={
          <label className="flex cursor-pointer select-none items-center gap-2 text-sm text-text-secondary">
            <input
              type="checkbox"
              checked={inUseOnly}
              onChange={(e) => setInUseOnly(e.target.checked)}
              className="accent-accent"
            />
            {t('filterInUse')}
          </label>
        }
        beforeGrid={
          <section className="overflow-hidden rounded-card border border-border bg-surface shadow-sm">
            <div className="flex items-center gap-2 border-b border-border px-5 py-3.5">
              <Hammer className="h-4 w-4 shrink-0 text-warning" />
              <h2 className="text-sm font-semibold text-text-primary">{t('activeCheckouts')}</h2>
              {inUseCount > 0 && (
                <span className="rounded-full bg-warning-muted px-2 py-0.5 text-xs font-semibold text-warning">
                  {inUseCount}
                </span>
              )}
            </div>
            <div className="p-4 sm:p-5">
              {loadingCo ? (
                <p className="text-sm text-text-secondary">{t('loading')}</p>
              ) : inUseCount === 0 ? (
                <div className="flex flex-col items-center justify-center gap-2 py-8 text-center">
                  <div className="flex h-11 w-11 items-center justify-center rounded-xl bg-success-muted text-success">
                    <CheckCircle2 className="h-5 w-5" />
                  </div>
                  <p className="text-sm text-text-secondary">{t('inUseEmpty')}</p>
                </div>
              ) : (
                <ToolCheckoutTable
                  rows={checkouts}
                  isLoading={loadingCo}
                  onConfirmReturn={(id) => confirmReturn.mutate(id)}
                  confirmPending={confirmReturn.isPending}
                  onForceReturn={(id) => forceReturn.mutate(id)}
                  forcePending={forceReturn.isPending}
                />
              )}
            </div>
          </section>
        }
      >
        <ToolGrid tools={filtered} isLoading={isLoading} mode="checkout" emptyText={t('empty')} />
      </ToolWorkspace>

      <NewToolModal isOpen={newToolOpen} onClose={() => setNewToolOpen(false)} />
    </>
  )
}
