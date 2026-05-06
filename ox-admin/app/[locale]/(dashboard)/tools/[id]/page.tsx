'use client'

import { useTranslations } from 'next-intl'
import Image from 'next/image'
import { Link, useRouter } from '@/i18n/navigation'
import { Header } from '@/components/layout/Header'
import { PageHeader } from '@/components/layout/PageHeader'
import { Card } from '@/components/ui/Card'
import { ToolForm } from '@/components/features/tools/ToolForm'
import {
  useTool,
  useToolCategories,
  useToolCheckoutHistory,
  useUpdateTool,
  useDeleteTool,
  useForceReturnCheckout,
} from '@/lib/queries/useTools'
import { Trash2, Loader2 } from 'lucide-react'
import { useParams } from 'next/navigation'
import { useState } from 'react'
import { shouldOptimizeRemoteImage } from '@/lib/utils/remoteImage'

export default function ToolDetailPage() {
  const t = useTranslations('toolsPage')
  const tCommon = useTranslations('common')
  const router = useRouter()
  const params = useParams()
  const id = String(params.id ?? '')
  const { data: tool, isLoading } = useTool(id)
  const { data: categories } = useToolCategories()
  const { data: history, isLoading: loadingHist } = useToolCheckoutHistory(id)
  const updateTool = useUpdateTool()
  const deleteTool = useDeleteTool()
  const forceReturn = useForceReturnCheckout()
  const [err, setErr] = useState('')

  const active = tool?.checkouts?.[0]

  return (
    <>
      <Header title={tool?.name ?? t('detailTitle')} />
      <div className="p-6 space-y-8 max-w-3xl">
        <Link href="/tools" className="text-sm text-accent hover:underline">
          ← {t('back')}
        </Link>
        {isLoading || !tool ? (
          <p className="text-text-secondary text-sm">{t('loading')}</p>
        ) : (
          <>
            <PageHeader title={tool.name} subtitle={tool.category.name} />
            <div className="flex flex-col md:flex-row gap-6">
              <div className="w-full md:w-72 aspect-square relative rounded-xl overflow-hidden bg-primary border border-divider">
                {tool.imageUrl ? (
                  <Image
                    src={tool.imageUrl}
                    alt=""
                    fill
                    className="object-cover"
                    sizes="288px"
                    unoptimized={!shouldOptimizeRemoteImage(tool.imageUrl)}
                  />
                ) : (
                  <div className="absolute inset-0 flex items-center justify-center text-text-secondary">—</div>
                )}
              </div>
              <div className="flex-1 space-y-2 text-sm">
                <p className="text-text-secondary">
                  {active
                    ? t('by', { name: active.worker.user.name })
                    : t('free')}
                </p>
                {active && (
                  <button
                    type="button"
                    disabled={forceReturn.isPending}
                    onClick={() => {
                      if (window.confirm(t('forceReturnConfirm'))) {
                        forceReturn.mutate(active.id)
                      }
                    }}
                    className="text-accent text-sm font-medium hover:underline disabled:opacity-40"
                  >
                    {t('forceReturn')}
                  </button>
                )}
              </div>
            </div>

            <Card>
              <h3 className="text-white font-semibold mb-4">{t('submitUpdate')}</h3>
              {err && <p className="text-error text-sm mb-2">{err}</p>}
              {categories && (
                <ToolForm
                  categories={categories}
                  initial={tool}
                  submitLabel={t('submitUpdate')}
                  isPending={updateTool.isPending}
                  onSubmit={async (payload) => {
                    setErr('')
                    try {
                      await updateTool.mutateAsync({
                        id: tool.id,
                        name: payload.name,
                        categoryId: payload.categoryId,
                        image: payload.image,
                      })
                    } catch (e: unknown) {
                      const ax = e as { response?: { data?: { message?: string } } }
                      setErr(ax?.response?.data?.message ?? t('errorSave'))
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
                  if (!window.confirm(t('deleteToolConfirm'))) return
                  try {
                    await deleteTool.mutateAsync(tool.id)
                    router.push('/tools')
                  } catch (e: unknown) {
                    const ax = e as { response?: { data?: { message?: string } } }
                    setErr(ax?.response?.data?.message ?? t('errorDelete'))
                  }
                }}
                className="inline-flex items-center gap-2 px-3 py-2 rounded-lg border border-error/50 text-error text-sm hover:bg-error/10 disabled:opacity-40"
              >
                {deleteTool.isPending ? <Loader2 className="w-4 h-4 animate-spin" /> : <Trash2 className="w-4 h-4" />}
                {t('deleteTool')}
              </button>
            </div>

            <section>
              <h2 className="text-white font-semibold mb-3">{t('history')}</h2>
              {loadingHist ? (
                <p className="text-text-secondary text-sm">{t('loading')}</p>
              ) : !history?.length ? (
                <p className="text-text-secondary text-sm">{t('noHistory')}</p>
              ) : (
                <div className="overflow-x-auto rounded-lg border border-divider">
                  <table className="w-full text-sm">
                    <thead>
                      <tr className="bg-primary text-left text-text-secondary">
                        <th className="px-4 py-2 font-medium">{t('worker')}</th>
                        <th className="px-4 py-2 font-medium">{t('since')}</th>
                        <th className="px-4 py-2 font-medium">{t('returned')}</th>
                        <th className="px-4 py-2 font-medium">{tCommon('status')}</th>
                      </tr>
                    </thead>
                    <tbody className="divide-y divide-divider">
                      {history.map((row) => (
                        <tr key={row.id} className="bg-surface/30">
                          <td className="px-4 py-2 text-white">{row.worker.user.name}</td>
                          <td className="px-4 py-2 text-text-secondary">
                            {new Date(row.checkedOutAt).toLocaleString()}
                          </td>
                          <td className="px-4 py-2 text-text-secondary">
                            {row.returnedAt ? new Date(row.returnedAt).toLocaleString() : '—'}
                          </td>
                          <td className="px-4 py-2 text-text-secondary">
                            {row.status === 'CHECKED_OUT' ? t('statusOut') : t('statusReturned')}
                          </td>
                        </tr>
                      ))}
                    </tbody>
                  </table>
                </div>
              )}
            </section>
          </>
        )}
      </div>
    </>
  )
}
