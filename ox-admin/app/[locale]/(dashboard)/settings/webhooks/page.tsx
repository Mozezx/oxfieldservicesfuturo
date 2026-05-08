'use client'

import { useMemo, useState } from 'react'
import { useTranslations } from 'next-intl'
import toast from 'react-hot-toast'
import { Send, Trash2, Zap } from 'lucide-react'
import { Header } from '@/components/layout/Header'
import { PageHeader } from '@/components/layout/PageHeader'
import { Button } from '@/components/ui/Button'
import { Card } from '@/components/ui/Card'
import { Modal } from '@/components/ui/Modal'
import { Skeleton } from '@/components/ui/Skeleton'
import { WebhookForm } from '@/components/features/settings/WebhookForm'
import {
  useCreateWebhook,
  useDeleteWebhook,
  useTestWebhook,
  useWebhooks,
  type WebhookItem,
  type WebhookTestResult,
} from '@/lib/queries/useWebhooks'

type TestResultById = Record<string, WebhookTestResult | null>

function truncateUrl(url: string): string {
  return url.length > 30 ? `${url.slice(0, 30)}...` : url
}

function testResultBadgeClass(success: boolean): string {
  return success
    ? 'bg-green-50 text-green-700 border border-green-200'
    : 'bg-red-50 text-red-700 border border-red-200'
}

export default function WebhooksSettingsPage() {
  const t = useTranslations('webhooks')
  const tNav = useTranslations('nav')
  const { data: webhooks = [], isLoading } = useWebhooks()
  const createMut = useCreateWebhook()
  const deleteMut = useDeleteWebhook()
  const testMut = useTestWebhook()

  const [showCreate, setShowCreate] = useState(false)
  const [toDelete, setToDelete] = useState<WebhookItem | null>(null)
  const [testResults, setTestResults] = useState<TestResultById>({})

  const ordered = useMemo(() => [...webhooks], [webhooks])

  const saveWebhook = async (payload: { url: string; secret: string; events: WebhookItem['events'] }) => {
    await createMut.mutateAsync(payload)
    setShowCreate(false)
    toast.success(t('created'))
  }

  const handleDelete = async () => {
    if (!toDelete) return
    try {
      await deleteMut.mutateAsync(toDelete.id)
      toast.success(t('deleted'))
      setToDelete(null)
    } catch {
      toast.error(t('deleteError'))
    }
  }

  const handleTest = async (id: string) => {
    try {
      const result = await testMut.mutateAsync(id)
      setTestResults((current) => ({ ...current, [id]: result }))
      window.setTimeout(() => {
        setTestResults((current) => ({ ...current, [id]: null }))
      }, 5000)
    } catch {
      const fallback: WebhookTestResult = { success: false, statusCode: 500, message: 'Failed' }
      setTestResults((current) => ({ ...current, [id]: fallback }))
      window.setTimeout(() => {
        setTestResults((current) => ({ ...current, [id]: null }))
      }, 5000)
    }
  }

  return (
    <>
      <Header title={tNav('webhooks')} />
      <div className="mx-auto max-w-6xl space-y-6 p-6">
        <PageHeader
          title={t('title')}
          subtitle={t('subtitle')}
          actions={
            <Button variant="primary" onClick={() => setShowCreate(true)}>
              <Zap className="h-4 w-4" />
              {t('newWebhook')}
            </Button>
          }
        />

        <Card>
          {isLoading ? (
            <div className="space-y-3">
              <Skeleton className="h-10 w-full" />
              <Skeleton className="h-10 w-full" />
              <Skeleton className="h-10 w-full" />
            </div>
          ) : ordered.length === 0 ? (
            <div className="py-12 text-center">
              <Zap className="mx-auto mb-3 h-12 w-12 text-text-disabled" />
              <p className="text-sm text-text-secondary">{t('empty')}</p>
            </div>
          ) : (
            <div className="space-y-3">
              <div className="hidden grid-cols-[1.5fr_1fr_120px_200px] gap-3 px-2 text-xs font-semibold uppercase tracking-wide text-text-secondary md:grid">
                <span>{t('columns.url')}</span>
                <span>{t('columns.events')}</span>
                <span>{t('columns.status')}</span>
                <span>{t('columns.actions')}</span>
              </div>

              {ordered.map((webhook) => {
                const result = testResults[webhook.id]
                const isActive = webhook.active !== false
                return (
                  <div
                    key={webhook.id}
                    className="grid gap-3 rounded-lg border border-border p-3 md:grid-cols-[1.5fr_1fr_120px_200px] md:items-center"
                  >
                    <div className="text-sm text-text-primary">
                      <span className="md:hidden text-xs text-text-secondary">{t('columns.url')}: </span>
                      <span
                        className="inline-block max-w-[220px] truncate align-bottom sm:max-w-[320px] md:max-w-none"
                        title={webhook.url}
                      >
                        {truncateUrl(webhook.url)}
                      </span>
                    </div>
                    <div className="flex flex-wrap gap-1">
                      {webhook.events.map((event) => (
                        <span
                          key={event}
                          className="rounded-full bg-surface-hover px-2 py-0.5 text-xs text-text-secondary"
                        >
                          {event}
                        </span>
                      ))}
                    </div>
                    <p
                      className={`text-sm font-medium ${isActive ? 'text-green-600' : 'text-slate-500'}`}
                    >
                      {isActive ? `● ${t('active')}` : `● ${t('inactive')}`}
                    </p>
                    <div className="flex flex-wrap items-center gap-2">
                      <Button
                        variant="secondary"
                        size="sm"
                        onClick={() => void handleTest(webhook.id)}
                        isLoading={testMut.isPending}
                      >
                        <Send className="h-4 w-4" />
                        {t('test')}
                      </Button>
                      <Button
                        variant="ghost"
                        size="sm"
                        className="text-error hover:text-error"
                        onClick={() => setToDelete(webhook)}
                      >
                        <Trash2 className="h-4 w-4" />
                      </Button>
                      {result && (
                        <span
                          className={`inline-flex items-center rounded-full px-2 py-0.5 text-xs font-medium ${testResultBadgeClass(result.success)}`}
                          title={result.message ?? undefined}
                        >
                          {result.success ? '✓' : '✗'} {result.statusCode ?? 0}
                          {result.latencyMs ? ` · ${result.latencyMs}ms` : ''}
                        </span>
                      )}
                    </div>
                  </div>
                )
              })}
            </div>
          )}
        </Card>
      </div>

      <Modal isOpen={showCreate} onClose={() => setShowCreate(false)} title={t('modalTitle')} className="max-w-2xl">
        <WebhookForm
          onSubmit={saveWebhook}
          onCancel={() => setShowCreate(false)}
          isSubmitting={createMut.isPending}
        />
      </Modal>

      <Modal
        isOpen={!!toDelete}
        onClose={() => setToDelete(null)}
        title={t('confirmDeleteTitle')}
      >
        <p className="mb-4 text-sm text-text-secondary">{t('confirmDeleteBody')}</p>
        <div className="flex justify-end gap-2">
          <Button variant="secondary" onClick={() => setToDelete(null)}>
            {t('cancel')}
          </Button>
          <Button variant="danger" onClick={() => void handleDelete()} isLoading={deleteMut.isPending}>
            {t('delete')}
          </Button>
        </div>
      </Modal>
    </>
  )
}
