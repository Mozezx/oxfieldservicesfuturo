'use client'

import { useEffect, useMemo, useState } from 'react'
import { useTranslations } from 'next-intl'
import { AlertTriangle, Eye, EyeOff, RefreshCw } from 'lucide-react'
import { Button } from '@/components/ui/Button'
import { Input } from '@/components/ui/Input'
import {
  WEBHOOK_EVENTS,
  type WebhookEvent,
  type CreateWebhookPayload,
} from '@/lib/queries/useWebhooks'

interface Props {
  onSubmit: (payload: CreateWebhookPayload) => Promise<void>
  onCancel: () => void
  isSubmitting: boolean
}

export function WebhookForm({ onSubmit, onCancel, isSubmitting }: Props) {
  const t = useTranslations('webhooks')
  const [url, setUrl] = useState('')
  const [secret, setSecret] = useState('')
  const [showSecret, setShowSecret] = useState(false)
  const [selectedEvents, setSelectedEvents] = useState<WebhookEvent[]>([
    'project.created',
    'phase.evidence_uploaded',
    'payment.released',
  ])
  const [error, setError] = useState<string | null>(null)

  useEffect(() => {
    if (!showSecret) return
    const timeoutId = window.setTimeout(() => setShowSecret(false), 5000)
    return () => window.clearTimeout(timeoutId)
  }, [showSecret])

  const canSubmit = useMemo(() => {
    return url.trim().length > 0 && secret.trim().length > 0 && selectedEvents.length > 0
  }, [url, secret, selectedEvents.length])

  const toggleEvent = (event: WebhookEvent) => {
    setSelectedEvents((current) => {
      if (current.includes(event)) {
        return current.filter((item) => item !== event)
      }
      return [...current, event]
    })
  }

  const generateSecret = () => {
    const random = crypto.randomUUID()
    setSecret(random)
    setShowSecret(true)
  }

  const submit = async () => {
    setError(null)
    try {
      await onSubmit({
        url: url.trim(),
        secret: secret.trim(),
        events: selectedEvents,
      })
    } catch {
      setError(t('createError'))
    }
  }

  return (
    <div className="space-y-4">
      <Input
        label={t('urlLabel')}
        value={url}
        onChange={(e) => setUrl(e.target.value)}
        placeholder="https://api.example.com/webhooks"
      />

      <div className="space-y-2">
        <label className="text-sm font-medium text-text-primary">{t('secretLabel')}</label>
        <div className="flex gap-2">
          <div className="relative flex-1">
            <input
              value={secret}
              onChange={(e) => setSecret(e.target.value)}
              type={showSecret ? 'text' : 'password'}
              placeholder="••••••••••••••"
              className="w-full rounded-input border border-border bg-surface px-4 py-2.5 pr-10 text-text-primary placeholder:text-text-disabled"
            />
            <button
              type="button"
              onClick={() => setShowSecret((value) => !value)}
              className="absolute right-3 top-1/2 -translate-y-1/2 text-text-muted hover:text-text-primary"
              aria-label={showSecret ? t('hideSecret') : t('showSecret')}
            >
              {showSecret ? <EyeOff className="h-4 w-4" /> : <Eye className="h-4 w-4" />}
            </button>
          </div>
          <Button type="button" variant="secondary" onClick={generateSecret}>
            <RefreshCw className="h-4 w-4" />
            {t('generateRandom')}
          </Button>
        </div>
        <p className="inline-flex items-center gap-1 text-xs text-warning">
          <AlertTriangle className="h-3.5 w-3.5" />
          {t('secretHint')}
        </p>
      </div>

      <div>
        <p className="mb-2 text-sm font-medium text-text-primary">{t('eventsLabel')}</p>
        <div className="grid grid-cols-1 gap-2 sm:grid-cols-2">
          {WEBHOOK_EVENTS.map((event) => (
            <label key={event} className="inline-flex items-center gap-2 text-sm text-text-primary">
              <input
                type="checkbox"
                checked={selectedEvents.includes(event)}
                onChange={() => toggleEvent(event)}
              />
              {event}
            </label>
          ))}
        </div>
      </div>

      {error ? <p className="text-sm text-error">{error}</p> : null}

      <div className="flex justify-end gap-2">
        <Button variant="secondary" onClick={onCancel}>
          {t('cancel')}
        </Button>
        <Button variant="primary" onClick={submit} isLoading={isSubmitting} disabled={!canSubmit}>
          {t('save')}
        </Button>
      </div>
    </div>
  )
}
