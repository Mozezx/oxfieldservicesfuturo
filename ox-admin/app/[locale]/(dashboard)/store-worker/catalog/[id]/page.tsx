'use client'

import { useTranslations } from 'next-intl'
import { Link, useRouter } from '@/i18n/navigation'
import { Header } from '@/components/layout/Header'
import { PageHeader } from '@/components/layout/PageHeader'
import { Card } from '@/components/ui/Card'
import { ToolForm } from '@/components/features/tools/ToolForm'
import {
  useTool,
  useToolCategories,
  useUpdateTool,
  useDeleteTool,
  formatToolPrice,
} from '@/lib/queries/useTools'
import { Trash2, Loader2 } from 'lucide-react'
import { useParams } from 'next/navigation'
import { useState } from 'react'
import { useLocale } from 'next-intl'
import { ToolCatalogImage } from '@/components/features/tools/ToolCatalogImage'

export default function StoreWorkerProductDetailPage() {
  const t = useTranslations('storeWorkerPage')
  const tTools = useTranslations('toolsPage')
  const locale = useLocale()
  const router = useRouter()
  const params = useParams()
  const id = String(params.id ?? '')
  const { data: tool, isLoading } = useTool(id)
  const { data: categories } = useToolCategories()
  const updateTool = useUpdateTool()
  const deleteTool = useDeleteTool()
  const [err, setErr] = useState('')

  return (
    <>
      <Header title={tool?.name ?? t('catalogTitle')} />
      <div className="p-6 space-y-8 max-w-3xl">
        <Link href="/store-worker/catalog" className="text-sm text-accent hover:underline">
          ← {t('detailBack')}
        </Link>
        {isLoading || !tool ? (
          <p className="text-text-secondary text-sm">{tTools('loading')}</p>
        ) : (
          <>
            <PageHeader title={tool.name} subtitle={tool.category.name} />
            <div className="flex flex-col md:flex-row gap-6">
              <div className="w-full md:w-72 aspect-square relative rounded-xl overflow-hidden bg-surface-hover border border-border">
                {tool.imageUrl ? (
                  <ToolCatalogImage
                    src={tool.imageUrl}
                    alt=""
                    fill
                    className="object-cover"
                    sizes="288px"
                  />
                ) : (
                  <div className="absolute inset-0 flex items-center justify-center text-text-secondary">—</div>
                )}
              </div>
              <div className="flex-1 space-y-2 text-sm">
                {tool.brand ? (
                  <p>
                    <span className="text-text-secondary">{t('brandLabel')}: </span>
                    <span className="text-text-primary">{tool.brand}</span>
                  </p>
                ) : null}
                {tool.productCode ? (
                  <p>
                    <span className="text-text-secondary">{t('productCodeLabel')}: </span>
                    <span className="text-text-primary font-mono">{tool.productCode}</span>
                  </p>
                ) : null}
                <p>
                  <span className="text-text-secondary">{t('priceLabel')}: </span>
                  <span className="text-text-primary font-semibold">
                    {formatToolPrice(tool.price, locale)}
                  </span>
                </p>
                <p>
                  <span className="text-text-secondary">{t('stockLabel')}: </span>
                  <span className="text-text-primary">{tool.stock ?? 0}</span>
                </p>
                {tool.description ? (
                  <p className="text-text-secondary pt-2">{tool.description}</p>
                ) : null}
              </div>
            </div>

            <Card>
              <h3 className="text-text-primary font-semibold mb-4">{tTools('submitUpdate')}</h3>
              {err && <p className="text-error text-sm mb-2">{err}</p>}
              {categories && (
                <ToolForm
                  categories={categories}
                  initial={tool}
                  mode="store"
                  submitLabel={tTools('submitUpdate')}
                  isPending={updateTool.isPending}
                  onSubmit={async (payload) => {
                    setErr('')
                    try {
                      await updateTool.mutateAsync({
                        id: tool.id,
                        ...payload,
                      })
                    } catch (e: unknown) {
                      const ax = e as { response?: { data?: { message?: string } } }
                      setErr(ax?.response?.data?.message ?? tTools('errorSave'))
                    }
                  }}
                />
              )}
            </Card>

            <div className="flex justify-end">
              <button
                type="button"
                disabled={deleteTool.isPending}
                onClick={async () => {
                  if (!window.confirm(tTools('deleteToolConfirm'))) return
                  try {
                    await deleteTool.mutateAsync(tool.id)
                    router.push('/store-worker/catalog')
                  } catch (e: unknown) {
                    const ax = e as { response?: { data?: { message?: string } } }
                    setErr(ax?.response?.data?.message ?? tTools('errorDelete'))
                  }
                }}
                className="inline-flex items-center gap-2 px-3 py-2 rounded-lg border border-error/50 text-error text-sm hover:bg-error/10 disabled:opacity-40"
              >
                {deleteTool.isPending ? (
                  <Loader2 className="w-4 h-4 animate-spin" />
                ) : (
                  <Trash2 className="w-4 h-4" />
                )}
                {tTools('deleteTool')}
              </button>
            </div>
          </>
        )}
      </div>
    </>
  )
}
