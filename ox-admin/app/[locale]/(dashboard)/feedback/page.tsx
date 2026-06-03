'use client'

import { useMemo, useState } from 'react'
import { useLocale, useTranslations } from 'next-intl'
import {
  MessageSquareHeart,
  Trash2,
  ExternalLink,
  Pencil,
  Check,
  X,
  ImageOff,
  Loader2,
  Code2,
  Copy,
} from 'lucide-react'
import { Header } from '@/components/layout/Header'
import { cn } from '@/lib/utils/cn'
import {
  useFeedbackList,
  useUpdateFeedback,
  useDeleteFeedback,
  type FeedbackItem,
  type FeedbackStatus,
} from '@/lib/queries/useFeedback'

const STATUSES: FeedbackStatus[] = ['open', 'planned', 'done', 'dismissed']

/** Distingue um caminho de ficheiro de código (.tsx/.dart) de um seletor CSS. */
function isCodePath(s: string): boolean {
  return /\.(tsx?|dart)$/.test(s)
}

const STATUS_STYLE: Record<FeedbackStatus, string> = {
  open: 'border-accent/30 bg-accent/10 text-accent',
  planned: 'border-warning/30 bg-warning/10 text-warning',
  done: 'border-success/30 bg-success/10 text-success',
  dismissed: 'border-border bg-surface text-text-muted',
}

export default function FeedbackPage() {
  const t = useTranslations('feedback')
  const [statusFilter, setStatusFilter] = useState<FeedbackStatus | ''>('')
  const { data, isLoading } = useFeedbackList(
    statusFilter ? { status: statusFilter } : undefined,
  )

  // Agrupa por tema mantendo a ordem cronológica (a API já ordena tema↑, data↓).
  const groups = useMemo(() => {
    const map = new Map<string, FeedbackItem[]>()
    for (const item of data ?? []) {
      const arr = map.get(item.theme) ?? []
      arr.push(item)
      map.set(item.theme, arr)
    }
    return Array.from(map.entries()).sort((a, b) => a[0].localeCompare(b[0]))
  }, [data])

  const total = data?.length ?? 0

  return (
    <>
      <Header
        title={t('pageTitle')}
        trailing={
          <div className="flex items-center gap-2">
            <StatusFilter value={statusFilter} onChange={setStatusFilter} t={t} />
          </div>
        }
      />
      <div className="p-6">
        <p className="mb-5 max-w-2xl text-sm text-text-secondary">{t('pageSubtitle')}</p>

        {isLoading ? (
          <div className="flex items-center gap-2 py-20 text-sm text-text-muted">
            <Loader2 className="h-4 w-4 animate-spin" /> {t('loading')}
          </div>
        ) : total === 0 ? (
          <EmptyState t={t} filtered={!!statusFilter} />
        ) : (
          <div className="space-y-9">
            {groups.map(([theme, items]) => (
              <section key={theme}>
                <div className="mb-3 flex items-center gap-3">
                  <span className="h-1.5 w-1.5 rounded-full bg-accent" />
                  <h2 className="text-sm font-semibold text-text-primary">{theme}</h2>
                  <span className="rounded-full bg-surface px-2 py-0.5 text-[11px] font-medium text-text-muted">
                    {t('count', { count: items.length })}
                  </span>
                  <span className="h-px flex-1 bg-border" />
                </div>
                <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 xl:grid-cols-3">
                  {items.map((item) => (
                    <FeedbackCard key={item.id} item={item} t={t} />
                  ))}
                </div>
              </section>
            ))}
          </div>
        )}
      </div>
    </>
  )
}

function StatusFilter({
  value,
  onChange,
  t,
}: {
  value: FeedbackStatus | ''
  onChange: (v: FeedbackStatus | '') => void
  t: ReturnType<typeof useTranslations>
}) {
  return (
    <div className="flex flex-wrap items-center gap-1 rounded-full border border-border bg-surface p-0.5">
      <FilterPill active={value === ''} onClick={() => onChange('')}>
        {t('filterAllStatus')}
      </FilterPill>
      {STATUSES.map((s) => (
        <FilterPill key={s} active={value === s} onClick={() => onChange(s)}>
          {t(`status${s.charAt(0).toUpperCase()}${s.slice(1)}` as 'statusOpen')}
        </FilterPill>
      ))}
    </div>
  )
}

function FilterPill({
  active,
  onClick,
  children,
}: {
  active: boolean
  onClick: () => void
  children: React.ReactNode
}) {
  return (
    <button
      type="button"
      onClick={onClick}
      className={cn(
        'rounded-full px-3 py-1 text-xs font-medium transition-colors',
        active
          ? 'bg-accent text-white shadow-sm'
          : 'text-text-secondary hover:bg-surface-hover hover:text-text-primary',
      )}
    >
      {children}
    </button>
  )
}

function FeedbackCard({
  item,
  t,
}: {
  item: FeedbackItem
  t: ReturnType<typeof useTranslations>
}) {
  const locale = useLocale()
  const update = useUpdateFeedback()
  const del = useDeleteFeedback()
  const [editingTheme, setEditingTheme] = useState(false)
  const [themeDraft, setThemeDraft] = useState(item.theme)

  const shot = item.screenshotUrl ?? item.annotationUrl
  const dateStr = useMemo(() => {
    try {
      return new Intl.DateTimeFormat(locale, {
        dateStyle: 'medium',
        timeStyle: 'short',
      }).format(new Date(item.createdAt))
    } catch {
      return new Date(item.createdAt).toLocaleString()
    }
  }, [item.createdAt, locale])

  function saveTheme() {
    const next = themeDraft.trim()
    setEditingTheme(false)
    if (next && next !== item.theme) update.mutate({ id: item.id, theme: next })
    else setThemeDraft(item.theme)
  }

  return (
    <article
      className={cn(
        'group flex flex-col overflow-hidden rounded-card border border-border bg-content-bg transition-shadow hover:shadow-md',
        del.isPending && 'pointer-events-none opacity-50',
      )}
    >
      {/* Print */}
      <a
        href={shot ?? undefined}
        target="_blank"
        rel="noreferrer"
        className={cn(
          'relative block aspect-[16/10] overflow-hidden bg-surface',
          !shot && 'pointer-events-none',
        )}
      >
        {shot ? (
          // eslint-disable-next-line @next/next/no-img-element
          <img
            src={shot}
            alt={t('viewShot')}
            className="h-full w-full object-cover object-top transition-transform duration-300 group-hover:scale-[1.02]"
          />
        ) : (
          <div className="flex h-full items-center justify-center text-text-muted">
            <ImageOff className="h-6 w-6" />
          </div>
        )}
      </a>

      {/* Corpo */}
      <div className="flex flex-1 flex-col gap-3 p-4">
        <p className="text-sm leading-relaxed text-text-primary">{item.note}</p>

        {/* Tela em código (worker/admin): nome + caminho do ficheiro, copiável,
            para a IA/dev saltar direto ao sítio certo. Distingue-se de um seletor
            CSS pela extensão do ficheiro (.tsx/.dart). */}
        {item.elementSelector && isCodePath(item.elementSelector) ? (
          <ScreenCodeChip
            file={item.elementSelector}
            widget={item.elementLabel}
            t={t}
          />
        ) : item.elementLabel ? (
          <span className="inline-flex max-w-full items-center gap-1.5 truncate self-start rounded-full border border-border bg-surface px-2 py-0.5 text-[11px] text-text-secondary">
            <span className="font-mono text-text-muted">{t('elementLabel')}</span>
            <span className="truncate">{item.elementLabel}</span>
          </span>
        ) : null}

        {/* Tema editável + estado */}
        <div className="flex flex-wrap items-center gap-2">
          {editingTheme ? (
            <span className="inline-flex items-center gap-1">
              <input
                autoFocus
                value={themeDraft}
                onChange={(e) => setThemeDraft(e.target.value)}
                onKeyDown={(e) => {
                  if (e.key === 'Enter') saveTheme()
                  if (e.key === 'Escape') {
                    setThemeDraft(item.theme)
                    setEditingTheme(false)
                  }
                }}
                className="w-28 rounded-btn border border-accent/50 bg-surface px-2 py-0.5 text-xs text-text-primary focus:outline-none"
              />
              <button
                type="button"
                onClick={saveTheme}
                aria-label={t('themeSave')}
                className="grid h-6 w-6 place-items-center rounded text-accent hover:bg-accent/10"
              >
                <Check className="h-3.5 w-3.5" />
              </button>
              <button
                type="button"
                onClick={() => {
                  setThemeDraft(item.theme)
                  setEditingTheme(false)
                }}
                className="grid h-6 w-6 place-items-center rounded text-text-muted hover:bg-surface-hover"
              >
                <X className="h-3.5 w-3.5" />
              </button>
            </span>
          ) : (
            <button
              type="button"
              onClick={() => setEditingTheme(true)}
              title={t('themeEdit')}
              className="inline-flex items-center gap-1.5 rounded-full border border-border bg-surface px-2.5 py-0.5 text-[11px] font-medium text-text-secondary transition-colors hover:border-accent/40 hover:text-text-primary"
            >
              {item.theme}
              <Pencil className="h-3 w-3 opacity-0 transition-opacity group-hover:opacity-60" />
            </button>
          )}

          <StatusSelect
            value={item.status}
            onChange={(status) => update.mutate({ id: item.id, status })}
            t={t}
          />
        </div>

        {/* Rodapé */}
        <div className="mt-auto flex items-center justify-between gap-2 border-t border-border pt-3 text-[11px] text-text-muted">
          <span className="min-w-0 truncate">
            {item.user?.name ?? t('anonymous')} · {dateStr}
          </span>
          <div className="flex shrink-0 items-center gap-0.5">
            {item.pageUrl ? (
              <a
                href={item.pageUrl}
                title={t('viewOrigin')}
                className="grid h-7 w-7 place-items-center rounded-btn text-text-muted transition-colors hover:bg-surface-hover hover:text-text-primary"
              >
                <ExternalLink className="h-3.5 w-3.5" />
              </a>
            ) : null}
            <button
              type="button"
              onClick={() => {
                if (window.confirm(t('deleteConfirm'))) del.mutate(item.id)
              }}
              title={t('delete')}
              className="grid h-7 w-7 place-items-center rounded-btn text-text-muted transition-colors hover:bg-error-muted hover:text-error"
            >
              <Trash2 className="h-3.5 w-3.5" />
            </button>
          </div>
        </div>
      </div>
    </article>
  )
}

function ScreenCodeChip({
  file,
  widget,
  t,
}: {
  file: string
  widget: string | null
  t: ReturnType<typeof useTranslations>
}) {
  const [copied, setCopied] = useState(false)

  function copy() {
    navigator.clipboard?.writeText(file).then(() => {
      setCopied(true)
      setTimeout(() => setCopied(false), 1500)
    })
  }

  return (
    <div className="flex items-start gap-1.5 self-start rounded-btn border border-accent/25 bg-accent/[0.06] px-2 py-1.5">
      <Code2 className="mt-0.5 h-3.5 w-3.5 shrink-0 text-accent" />
      <div className="min-w-0">
        <span className="block text-[11px] font-medium text-text-secondary">
          {widget ?? t('screenLabel')}
        </span>
        <code className="block break-all font-mono text-[11px] leading-tight text-text-muted">
          {file}
        </code>
      </div>
      <button
        type="button"
        onClick={copy}
        title={t('copyPath')}
        aria-label={t('copyPath')}
        className="ml-auto grid h-6 w-6 shrink-0 place-items-center rounded text-text-muted transition-colors hover:bg-surface-hover hover:text-text-primary"
      >
        {copied ? (
          <Check className="h-3.5 w-3.5 text-success" />
        ) : (
          <Copy className="h-3.5 w-3.5" />
        )}
      </button>
    </div>
  )
}

function StatusSelect({
  value,
  onChange,
  t,
}: {
  value: FeedbackStatus
  onChange: (s: FeedbackStatus) => void
  t: ReturnType<typeof useTranslations>
}) {
  return (
    <span className={cn('relative inline-flex items-center rounded-full border px-2 py-0.5', STATUS_STYLE[value])}>
      <span className="text-[11px] font-medium">
        {t(`status${value.charAt(0).toUpperCase()}${value.slice(1)}` as 'statusOpen')}
      </span>
      <select
        value={value}
        onChange={(e) => onChange(e.target.value as FeedbackStatus)}
        aria-label={t('statusLabel')}
        className="absolute inset-0 cursor-pointer opacity-0"
      >
        {STATUSES.map((s) => (
          <option key={s} value={s}>
            {t(`status${s.charAt(0).toUpperCase()}${s.slice(1)}` as 'statusOpen')}
          </option>
        ))}
      </select>
    </span>
  )
}

function EmptyState({
  t,
  filtered,
}: {
  t: ReturnType<typeof useTranslations>
  filtered: boolean
}) {
  return (
    <div className="flex flex-col items-center justify-center rounded-card border border-dashed border-border bg-surface/50 py-20 text-center">
      <div className="mb-3 grid h-12 w-12 place-items-center rounded-full bg-accent/10 text-accent">
        <MessageSquareHeart className="h-6 w-6" />
      </div>
      <p className="max-w-sm text-sm text-text-secondary">
        {filtered ? t('emptyFiltered') : t('empty')}
      </p>
    </div>
  )
}
