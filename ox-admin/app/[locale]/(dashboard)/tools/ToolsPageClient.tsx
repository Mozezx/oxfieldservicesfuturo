'use client'

import { useEffect, useMemo, useState } from 'react'
import { useSearchParams } from 'next/navigation'
import { useRouter } from '@/i18n/navigation'
import { useTranslations } from 'next-intl'
import { Link } from '@/i18n/navigation'
import { Header } from '@/components/layout/Header'
import { PageHeader } from '@/components/layout/PageHeader'
import { ToolCard } from '@/components/features/tools/ToolCard'
import { ToolCheckoutTable } from '@/components/features/tools/ToolCheckoutTable'
import { ToolCategoriesManager } from '@/components/features/tools/ToolCategoriesManager'
import { NewToolModal } from '@/components/features/tools/NewToolModal'
import {
  useTools,
  useToolCategories,
  useToolCheckouts,
  useForceReturnCheckout,
} from '@/lib/queries/useTools'
import { Hammer, Plus, Tags } from 'lucide-react'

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
  const [inUseOnly, setInUseOnly] = useState(false)
  const [newToolOpen, setNewToolOpen] = useState(false)

  const { data: categories } = useToolCategories()
  const { data: tools, isLoading } = useTools(categoryId || undefined)
  const { data: checkouts, isLoading: loadingCo } = useToolCheckouts()
  const forceReturn = useForceReturnCheckout()

  const filtered = useMemo(() => {
    if (!tools) return []
    if (!inUseOnly) return tools
    return tools.filter((x) => (x.checkouts?.length ?? 0) > 0)
  }, [tools, inUseOnly])

  useEffect(() => {
    if (searchParams.get('newTool') === '1') {
      setNewToolOpen(true)
      router.replace('/tools', { scroll: false })
    }
  }, [searchParams, router])

  return (
    <>
      <Header title={t('title')} />
      <div className="w-full space-y-6 px-4 py-6 sm:space-y-8 sm:px-6 lg:px-8">
        <PageHeader title={t('pageTitle')} subtitle={t('subtitle')} />

        <div className="flex flex-wrap items-center gap-3">
          <button
            type="button"
            onClick={() => setNewToolOpen(true)}
            className="inline-flex items-center gap-2 rounded-lg bg-accent px-4 py-2 text-sm font-semibold text-primary"
          >
            <Plus className="h-4 w-4 shrink-0" aria-hidden />
            {t('newTool')}
          </button>
          <Link
            href="/tools/categories"
            className="inline-flex items-center gap-2 rounded-lg border border-divider px-4 py-2 text-sm text-white"
          >
            <Tags className="h-4 w-4 shrink-0" aria-hidden />
            {t('categories')}
          </Link>
        </div>

        <div className="grid gap-8 xl:grid-cols-[1fr_minmax(260px,380px)] xl:items-start xl:gap-10">
          <div className="min-w-0 space-y-8">
            <section>
              <h2 className="mb-3 flex items-center gap-2 font-semibold text-white">
                <Hammer className="h-4 w-4 shrink-0 text-accent" aria-hidden />
                {t('activeCheckouts')}
              </h2>
              <ToolCheckoutTable
                rows={checkouts}
                isLoading={loadingCo}
                onForceReturn={(id) => forceReturn.mutate(id)}
                forcePending={forceReturn.isPending}
              />
            </section>

            <section className="flex flex-wrap items-end gap-4">
              <div>
                <label className="mb-1 block text-xs text-text-secondary">{t('filterCategory')}</label>
                <select
                  value={categoryId}
                  onChange={(e) => setCategoryId(e.target.value)}
                  className="min-w-[min(100%,180px)] rounded-lg border border-divider bg-primary px-3 py-2 text-sm text-white"
                >
                  <option value="">{t('allCategories')}</option>
                  {categories?.map((c) => (
                    <option key={c.id} value={c.id}>
                      {c.name}
                    </option>
                  ))}
                </select>
              </div>
              <label className="flex cursor-pointer items-center gap-2 text-sm text-text-secondary">
                <input
                  type="checkbox"
                  checked={inUseOnly}
                  onChange={(e) => setInUseOnly(e.target.checked)}
                />
                {t('filterInUse')}
              </label>
            </section>

            {isLoading ? (
              <p className="text-sm text-text-secondary">{t('loading')}</p>
            ) : filtered.length === 0 ? (
              <p className="text-sm text-text-secondary">{t('empty')}</p>
            ) : (
              <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 xl:grid-cols-2 2xl:grid-cols-3">
                {filtered.map((tool) => (
                  <ToolCard key={tool.id} tool={tool} />
                ))}
              </div>
            )}
          </div>

          <aside
            id="tool-categories"
            className="min-w-0 space-y-3 xl:sticky xl:top-6 xl:max-h-[calc(100vh-6rem)] xl:overflow-y-auto"
          >
            <div className="flex flex-wrap items-end justify-between gap-2 border-b border-divider pb-2">
              <div>
                <h2 className="font-semibold text-white">{t('categoriesTitle')}</h2>
                <p className="text-xs text-text-secondary">{t('categoriesSubtitle')}</p>
              </div>
              <Link
                href="/tools/categories"
                className="text-xs text-accent hover:underline"
              >
                {t('categoriesFullPage')}
              </Link>
            </div>
            <ToolCategoriesManager />
          </aside>
        </div>
      </div>

      <NewToolModal isOpen={newToolOpen} onClose={() => setNewToolOpen(false)} />
    </>
  )
}
