'use client'

import { useEffect, useMemo, useState } from 'react'
import { useTranslations } from 'next-intl'
import { AlertCircle, ChevronDown, Download, FileText, Loader2 } from 'lucide-react'
import toast from 'react-hot-toast'
import api from '@/lib/api'
import {
  type ProjectReport,
  type ProjectReportType,
  useGenerateProjectReport,
  useProjectReports,
} from '@/lib/queries/useProjects'
import { Button } from '@/components/ui/Button'
import { Badge } from '@/components/ui/Badge'
import { Modal } from '@/components/ui/Modal'
import { formatDate } from '@/lib/utils/formatDate'

const REPORT_TYPES: ProjectReportType[] = ['FULL', 'DAILY_LOG', 'PHASE_SUMMARY', 'PAYMENT_SUMMARY']

/** Stable fallback — `data ?? []` would allocate a new [] every render while loading and break memo deps. */
const EMPTY_REPORTS: ProjectReport[] = []

type LocalProgressState = Record<string, number>

function normalizeStatus(status?: string): ProjectReport['status'] {
  if (status === 'COMPLETED' || status === 'FAILED' || status === 'PROCESSING') return status
  return 'PENDING'
}

export function ProjectReports({ projectId }: { projectId: string }) {
  const t = useTranslations('projectDetail.reports')
  const tCommon = useTranslations('common')
  const { data, refetch, isLoading } = useProjectReports(projectId)
  const reports = data ?? EMPTY_REPORTS
  const generateReport = useGenerateProjectReport(projectId)

  const [isOpen, setIsOpen] = useState(false)
  const [localProgress, setLocalProgress] = useState<LocalProgressState>({})
  const [pollingIds, setPollingIds] = useState<string[]>([])

  const activeIds = useMemo(
    () =>
      reports
        .filter((report) => {
          const status = normalizeStatus(report.status)
          return status === 'PENDING' || status === 'PROCESSING'
        })
        .map((report) => report.id),
    [reports],
  )

  useEffect(() => {
    setPollingIds((current) => {
      const next = Array.from(new Set([...current, ...activeIds]))
      if (
        next.length === current.length &&
        next.every((id, i) => id === current[i])
      ) {
        return current
      }
      return next
    })
  }, [activeIds])

  useEffect(() => {
    if (pollingIds.length === 0) return

    const intervalId = window.setInterval(async () => {
      const doneIds: string[] = []

      await Promise.all(
        pollingIds.map(async (reportId) => {
          try {
            const { data } = await api.get(`/projects/${projectId}/reports/${reportId}/status`)
            const normalized = normalizeStatus(data?.status)
            const backendProgress =
              typeof data?.progress === 'number'
                ? Math.max(0, Math.min(100, data.progress))
                : null

            setLocalProgress((current) => {
              const previous = current[reportId] ?? 0
              const nextSimulated = previous < 30 ? 30 : Math.min(previous + 10, 90)
              const nextValue =
                normalized === 'COMPLETED'
                  ? 100
                  : normalized === 'FAILED'
                    ? previous
                    : backendProgress ?? nextSimulated
              return { ...current, [reportId]: nextValue }
            })

            if (normalized === 'COMPLETED' || normalized === 'FAILED') {
              doneIds.push(reportId)
            }
          } catch {
            doneIds.push(reportId)
            toast.error(t('statusCheckError'))
          }
        }),
      )

      if (doneIds.length > 0) {
        setPollingIds((current) => current.filter((id) => !doneIds.includes(id)))
        void refetch()
      }
    }, 3000)

    return () => window.clearInterval(intervalId)
  }, [pollingIds, projectId, refetch, t])

  useEffect(() => {
    const onVisibilityChange = () => {
      if (document.visibilityState !== 'visible') return
      if (pollingIds.length > 0) void refetch()
    }
    document.addEventListener('visibilitychange', onVisibilityChange)
    return () => document.removeEventListener('visibilitychange', onVisibilityChange)
  }, [pollingIds.length, refetch])

  const handleGenerate = async (type: ProjectReportType) => {
    try {
      const created = await generateReport.mutateAsync(type)
      if (created?.id) {
        setLocalProgress((current) => ({ ...current, [created.id]: 30 }))
        setPollingIds((current) => (current.includes(created.id) ? current : [...current, created.id]))
      }
      setIsOpen(false)
      void refetch()
      toast.success(t('started'))
    } catch {
      toast.error(t('createError'))
    }
  }

  const handleRetry = (type: ProjectReportType) => {
    void handleGenerate(type)
  }

  const renderStatus = (report: ProjectReport) => {
    const status = normalizeStatus(report.status)

    if (status === 'FAILED') {
      return (
        <div className="flex items-center gap-2 text-sm text-error">
          <AlertCircle className="h-4 w-4" />
          <span>{report.errorMessage || t('failed')}</span>
          <Button
            variant="ghost"
            size="sm"
            onClick={() => handleRetry(report.type)}
            className="text-error hover:text-error"
          >
            {t('retry')}
          </Button>
        </div>
      )
    }

    if (status === 'PENDING' || status === 'PROCESSING') {
      const progress = Math.max(10, Math.min(localProgress[report.id] ?? 30, 95))
      return (
        <div className="w-full">
          <div className="mb-1 flex items-center gap-2 text-sm text-text-secondary">
            <Loader2 className="h-4 w-4 animate-spin" />
            <span>{t('generatingType', { type: t(`types.${report.type}`) })}</span>
            <span>{progress}%</span>
          </div>
          <div className="h-2 w-full overflow-hidden rounded-full bg-slate-200">
            <div
              className="h-full rounded-full bg-accent transition-all duration-300"
              style={{ width: `${progress}%` }}
            />
          </div>
        </div>
      )
    }

    return report.fileUrl ? (
      <a
        href={report.fileUrl}
        target="_blank"
        rel="noreferrer"
        className="inline-flex items-center gap-2 text-sm text-accent hover:underline"
      >
        <Download className="h-4 w-4" />
        {t('download')}
      </a>
    ) : (
      <span className="text-sm text-text-disabled">{tCommon('dash')}</span>
    )
  }

  return (
    <details className="rounded-card border border-border bg-surface p-4" open>
      <summary className="flex cursor-pointer list-none items-center justify-between">
        <span className="text-base font-semibold text-text-primary">{t('title')}</span>
        <ChevronDown className="h-4 w-4 text-text-secondary" />
      </summary>

      <div className="mt-4 space-y-4">
        <Button
          variant="secondary"
          size="sm"
          onClick={() => setIsOpen(true)}
          isLoading={generateReport.isPending}
        >
          <FileText className="h-4 w-4" />
          {t('generate')}
        </Button>

        {isLoading ? (
          <p className="text-sm text-text-secondary">{tCommon('loading')}</p>
        ) : reports.length === 0 ? (
          <p className="text-sm text-text-secondary">{t('empty')}</p>
        ) : (
          <div className="space-y-3">
            <div className="hidden grid-cols-[220px_140px_1fr_240px] gap-3 px-3 text-xs font-medium uppercase tracking-wide text-text-secondary md:grid">
              <span>{t('columns.type')}</span>
              <span>{t('columns.date')}</span>
              <span>{t('columns.generatedBy')}</span>
              <span>{t('columns.action')}</span>
            </div>

            {reports.map((report) => (
              <div
                key={report.id}
                className="grid gap-3 rounded-lg border border-border px-3 py-3 md:grid-cols-[220px_140px_1fr_240px] md:items-center"
              >
                <div>
                  <Badge status={reportTypeBadge(report.type)} />
                </div>
                <p className="text-sm text-text-secondary">{formatDate(report.generatedAt)}</p>
                <p className="text-sm text-text-primary">
                  {report.generatedBy?.name || report.generatedBy?.email || t('generatedByFallback')}
                </p>
                <div>{renderStatus(report)}</div>
              </div>
            ))}
          </div>
        )}
      </div>

      <Modal isOpen={isOpen} onClose={() => setIsOpen(false)} title={t('modalTitle')}>
        <p className="mb-4 text-sm text-text-secondary">{t('modalDescription')}</p>
        <div className="space-y-2">
          {REPORT_TYPES.map((type) => (
            <button
              key={type}
              type="button"
              className="w-full rounded-lg border border-border px-3 py-2 text-left text-sm text-text-primary transition-colors hover:bg-surface-hover"
              onClick={() => handleGenerate(type)}
              disabled={generateReport.isPending}
            >
              {t(`types.${type}`)}
            </button>
          ))}
        </div>
      </Modal>
    </details>
  )
}

function reportTypeBadge(type: ProjectReportType): string {
  const map: Record<ProjectReportType, string> = {
    FULL: 'report_full',
    DAILY_LOG: 'report_daily_log',
    PHASE_SUMMARY: 'report_phase_summary',
    PAYMENT_SUMMARY: 'report_payment_summary',
  }
  return map[type]
}
