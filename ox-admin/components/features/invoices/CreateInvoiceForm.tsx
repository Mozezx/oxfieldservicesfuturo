'use client'

import { useEffect, useMemo, useState } from 'react'
import { useRouter } from '@/i18n/navigation'
import { useTranslations } from 'next-intl'
import toast from 'react-hot-toast'
import { Plus, Trash2 } from 'lucide-react'
import { Button } from '@/components/ui/Button'
import { Card } from '@/components/ui/Card'
import { Input } from '@/components/ui/Input'
import { useProjects, useProject } from '@/lib/queries/useProjects'
import {
  useCreateInvoice,
  useInvoice,
  useUpdateInvoiceDraft,
  type CreateInvoicePayload,
  type InvoiceFeeModel,
} from '@/lib/queries/useInvoices'
import { cn } from '@/lib/utils/cn'
import { formatCurrency } from '@/lib/utils/formatCurrency'

function defaultFeePercentFromEnv(): number {
  const raw = process.env.NEXT_PUBLIC_OX_PLATFORM_FEE_PERCENT
  const n =
    raw != null && raw !== '' ? parseFloat(raw.replace(',', '.')) : 2.5
  return Number.isFinite(n) && n >= 0 ? n : 2.5
}

function defaultFeeModelFromEnv(): InvoiceFeeModel {
  const raw = (
    process.env.NEXT_PUBLIC_OX_FEE_MODEL ?? 'pass-through'
  ).toLowerCase()
  return raw === 'absorbed' ? 'ABSORBED' : 'PASS_THROUGH'
}

function calculateInvoiceTotals(
  subtotal: number,
  feePercent: number,
  feeModel: InvoiceFeeModel,
) {
  const feeAmount =
    Math.round(((subtotal * feePercent) / 100 + Number.EPSILON) * 100) / 100
  if (feeModel === 'ABSORBED') {
    return {
      feeAmount,
      totalAmount: Math.round((subtotal + Number.EPSILON) * 100) / 100,
    }
  }
  return {
    feeAmount,
    totalAmount:
      Math.round((subtotal + feeAmount + Number.EPSILON) * 100) / 100,
  }
}

type Line = { description: string; quantity: string; unitPrice: string }

type Props = {
  invoiceId?: string
  defaultProjectId?: string
  defaultPhaseId?: string
}

export function CreateInvoiceForm({
  invoiceId,
  defaultProjectId,
  defaultPhaseId,
}: Props) {
  const t = useTranslations('invoices.form')
  const router = useRouter()
  const { data: projects } = useProjects()
  const createMut = useCreateInvoice()
  const updateMut = useUpdateInvoiceDraft()
  const invoiceQuery = useInvoice(invoiceId ?? '')
  const existing = invoiceQuery.data
  const loadingInvoice = invoiceQuery.isLoading
  const loadError = invoiceQuery.isError

  const [projectId, setProjectId] = useState(defaultProjectId ?? '')
  const [phaseId, setPhaseId] = useState(defaultPhaseId ?? '')
  const [clientName, setClientName] = useState('')
  const [clientEmail, setClientEmail] = useState('')
  const [clientPhone, setClientPhone] = useState('')
  const [clientNif, setClientNif] = useState('')
  const [clientAddress, setClientAddress] = useState('')
  const [clientCountry, setClientCountry] = useState('PT')
  const [clientIsBusiness, setClientIsBusiness] = useState(true)
  const [dueDate, setDueDate] = useState('')
  const [notes, setNotes] = useState('')
  const [feePercent, setFeePercent] = useState(() =>
    String(defaultFeePercentFromEnv()),
  )
  const [feeModel, setFeeModel] = useState<InvoiceFeeModel>(() =>
    defaultFeeModelFromEnv(),
  )
  const [lines, setLines] = useState<Line[]>([
    { description: '', quantity: '1', unitPrice: '' },
  ])
  const [hydrated, setHydrated] = useState(!invoiceId)

  const { data: projectDetail } = useProject(projectId)

  useEffect(() => {
    if (!invoiceId || !existing) return
    if (existing.status !== 'draft') return
    setProjectId(existing.projectId)
    setPhaseId(existing.phaseId ?? '')
    setClientName(existing.clientName)
    setClientEmail(existing.clientEmail)
    setClientPhone(existing.clientPhone ?? '')
    setClientNif(existing.clientNif ?? '')
    setClientAddress(existing.clientAddress ?? '')
    setClientCountry(existing.clientCountry ?? 'PT')
    setClientIsBusiness(existing.clientIsBusiness ?? true)
    setDueDate(
      existing.dueDate ? existing.dueDate.slice(0, 10) : '',
    )
    setNotes(existing.notes ?? '')
    setFeePercent(String(existing.feePercent))
    setFeeModel(existing.feeModel)
    setLines(
      existing.items.length > 0
        ? existing.items.map((it) => ({
            description: it.description,
            quantity: String(it.quantity),
            unitPrice: String(it.unitPrice),
          }))
        : [{ description: '', quantity: '1', unitPrice: '' }],
    )
    setHydrated(true)
  }, [invoiceId, existing])

  useEffect(() => {
    if (invoiceId) return
    if (defaultProjectId) setProjectId(defaultProjectId)
    if (defaultPhaseId) setPhaseId(defaultPhaseId)
  }, [invoiceId, defaultProjectId, defaultPhaseId])

  useEffect(() => {
    if (invoiceId) return
    const c = projectDetail?.client
    if (!c || !projectId) return
    setClientName((prev) => (prev ? prev : c.name))
    setClientEmail((prev) => (prev ? prev : c.email))
  }, [invoiceId, projectId, projectDetail?.client])

  const subtotal = useMemo(() => {
    let s = 0
    for (const row of lines) {
      const q = parseFloat(row.quantity.replace(',', '.'))
      const p = parseFloat(row.unitPrice.replace(',', '.'))
      if (!Number.isFinite(q) || !Number.isFinite(p)) continue
      s += Math.round(q * p * 100 + Number.EPSILON) / 100
    }
    return Math.round((s + Number.EPSILON) * 100) / 100
  }, [lines])

  const feeN = parseFloat(feePercent.replace(',', '.'))
  const feeSafe = Number.isFinite(feeN) ? feeN : defaultFeePercentFromEnv()
  const { feeAmount, totalAmount } = calculateInvoiceTotals(
    subtotal,
    feeSafe,
    feeModel,
  )

  function updateLine(i: number, patch: Partial<Line>) {
    setLines((prev) =>
      prev.map((row, idx) => (idx === i ? { ...row, ...patch } : row)),
    )
  }

  function addLine() {
    setLines((prev) => [...prev, { description: '', quantity: '1', unitPrice: '' }])
  }

  function removeLine(i: number) {
    setLines((prev) => (prev.length <= 1 ? prev : prev.filter((_, idx) => idx !== i)))
  }

  async function onSubmit(e: React.FormEvent) {
    e.preventDefault()
    if (!projectId) {
      toast.error(t('errorProject'))
      return
    }
    const countryUpper = clientCountry.toUpperCase()
    const nifRequired = countryUpper === 'PT' || clientIsBusiness
    if (
      (nifRequired && !clientNif.trim()) ||
      !clientAddress.trim()
    ) {
      toast.error(t('errorFiscalFields'))
      return
    }
    const items = lines
      .map((row) => ({
        description: row.description.trim(),
        quantity: parseFloat(row.quantity.replace(',', '.')),
        unitPrice: parseFloat(row.unitPrice.replace(',', '.')),
      }))
      .filter((row) => row.description && row.quantity > 0 && row.unitPrice >= 0)

    if (items.length === 0) {
      toast.error(t('errorItems'))
      return
    }

    const payload: CreateInvoicePayload = {
      projectId,
      phaseId: phaseId || undefined,
      clientName: clientName.trim(),
      clientEmail: clientEmail.trim(),
      clientPhone: clientPhone.trim() || undefined,
      clientNif: clientNif.trim() || undefined,
      clientAddress: clientAddress.trim() || undefined,
      clientCountry: countryUpper,
      clientIsBusiness,
      dueDate: dueDate || undefined,
      notes: notes.trim() || undefined,
      feePercent: feeSafe,
      feeModel,
      items,
    }

    try {
      if (invoiceId) {
        await updateMut.mutateAsync({ id: invoiceId, payload })
        toast.success(t('toastUpdated'))
        router.push(`/invoices/${invoiceId}`)
      } else {
        const res = await createMut.mutateAsync(payload)
        toast.success(t('toastCreated'))
        router.push(`/invoices/${res.id}`)
      }
    } catch {
      toast.error(t('toastError'))
    }
  }

  if (invoiceId && loadError) {
    return (
      <Card className="p-8 text-center text-text-secondary">{t('loadError')}</Card>
    )
  }

  if (invoiceId && loadingInvoice && !hydrated) {
    return (
      <Card className="p-8 text-center text-text-secondary">{t('loading')}</Card>
    )
  }

  if (invoiceId && existing && existing.status !== 'draft') {
    return (
      <Card className="p-8 text-center text-text-secondary">
        {t('notDraft')}
      </Card>
    )
  }

  const busy = createMut.isPending || updateMut.isPending

  return (
    <form onSubmit={onSubmit} className="max-w-3xl space-y-6">
      <Card className="p-6 space-y-4">
        <h2 className="text-lg font-semibold text-text-primary">{t('sectionMeta')}</h2>

        <div>
          <label className="text-sm font-medium text-text-primary block mb-1.5">
            {t('project')}
          </label>
          <select
            value={projectId}
            onChange={(e) => {
              setProjectId(e.target.value)
              setPhaseId('')
            }}
            className={cn(
              'w-full bg-surface border border-border rounded-input px-4 py-2.5 text-text-primary',
              'focus:outline-none focus:border-accent focus:ring-1 focus:ring-accent/30',
            )}
            required
          >
            <option value="">{t('projectPlaceholder')}</option>
            {projects?.map((p) => (
              <option key={p.id} value={p.id}>
                {p.title}
              </option>
            ))}
          </select>
        </div>

        <div>
          <label className="text-sm font-medium text-text-primary block mb-1.5">
            {t('phase')}
          </label>
          <select
            value={phaseId}
            onChange={(e) => setPhaseId(e.target.value)}
            disabled={!projectId}
            className={cn(
              'w-full bg-surface border border-border rounded-input px-4 py-2.5 text-text-primary',
              'focus:outline-none focus:border-accent focus:ring-1 focus:ring-accent/30',
              !projectId && 'opacity-50 cursor-not-allowed',
            )}
          >
            <option value="">{t('phaseNone')}</option>
            {projectDetail?.phases
              ?.slice()
              .sort((a, b) => a.order - b.order)
              .map((ph) => (
                <option key={ph.id} value={ph.id}>
                  {ph.order}. {ph.name}
                </option>
              ))}
          </select>
        </div>

        <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
          <Input
            label={t('clientName')}
            value={clientName}
            onChange={(e) => setClientName(e.target.value)}
            required
          />
          <Input
            type="email"
            label={t('clientEmail')}
            value={clientEmail}
            onChange={(e) => setClientEmail(e.target.value)}
            required
          />
        </div>
        <Input
          label={t('clientPhone')}
          value={clientPhone}
          onChange={(e) => setClientPhone(e.target.value)}
        />
        <p className="text-xs text-text-muted">{t('fiscalFieldsHint')}</p>
        <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
          <div>
            <label className="text-sm font-medium text-text-primary block mb-1.5">
              {t('clientCountry')}
            </label>
            <select
              value={clientCountry}
              onChange={(e) => setClientCountry(e.target.value)}
              className={cn(
                'w-full bg-surface border border-border rounded-input px-4 py-2.5 text-text-primary',
                'focus:outline-none focus:border-accent focus:ring-1 focus:ring-accent/30',
              )}
            >
              {[
                'PT',
                'BE',
                'ES',
                'FR',
                'DE',
                'NL',
                'IT',
                'LU',
                'IE',
                'AT',
                'DK',
                'FI',
                'SE',
                'PL',
                'CZ',
                'GR',
                'HR',
                'HU',
                'RO',
                'BG',
                'EE',
                'LV',
                'LT',
                'SK',
                'SI',
                'CY',
                'MT',
              ].map((c) => (
                <option key={c} value={c}>
                  {c}
                </option>
              ))}
              <option value="GB">GB (UK)</option>
              <option value="CH">CH</option>
              <option value="US">US</option>
              <option value="BR">BR</option>
              <option value="OT">— Outro</option>
            </select>
          </div>
          <label className="flex items-center gap-2 pt-7 select-none">
            <input
              type="checkbox"
              checked={clientIsBusiness}
              onChange={(e) => setClientIsBusiness(e.target.checked)}
              className="w-4 h-4 rounded border-border accent-accent"
            />
            <span className="text-sm text-text-primary">
              {t('clientIsBusiness')}
            </span>
          </label>
        </div>
        <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
          <Input
            label={t(clientCountry === 'PT' ? 'clientNif' : 'clientVat')}
            value={clientNif}
            onChange={(e) => setClientNif(e.target.value)}
            required={clientCountry === 'PT' || clientIsBusiness}
          />
          <Input
            label={t('clientAddress')}
            value={clientAddress}
            onChange={(e) => setClientAddress(e.target.value)}
            required
          />
        </div>
        <RegimePreview country={clientCountry} isBusiness={clientIsBusiness} />


        <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
          <Input
            type="date"
            label={t('dueDate')}
            value={dueDate}
            onChange={(e) => setDueDate(e.target.value)}
          />
          <Input
            label={t('feePercent')}
            value={feePercent}
            onChange={(e) => setFeePercent(e.target.value)}
          />
        </div>

        <div>
          <label className="text-sm font-medium text-text-primary block mb-1.5">
            {t('feeModel')}
          </label>
          <select
            value={feeModel}
            onChange={(e) =>
              setFeeModel(e.target.value as InvoiceFeeModel)
            }
            className={cn(
              'w-full bg-surface border border-border rounded-input px-4 py-2.5 text-text-primary',
              'focus:outline-none focus:border-accent focus:ring-1 focus:ring-accent/30',
            )}
          >
            <option value="PASS_THROUGH">{t('feeModelPassThrough')}</option>
            <option value="ABSORBED">{t('feeModelAbsorbed')}</option>
          </select>
        </div>

        <div>
          <label className="text-sm font-medium text-text-primary block mb-1.5">
            {t('notes')}
          </label>
          <textarea
            value={notes}
            onChange={(e) => setNotes(e.target.value)}
            rows={3}
            className={cn(
              'w-full bg-surface border border-border rounded-input px-4 py-2.5 text-text-primary placeholder:text-text-disabled',
              'focus:outline-none focus:border-accent focus:ring-1 focus:ring-accent/30',
            )}
            placeholder={t('notesPlaceholder')}
          />
        </div>
      </Card>

      <Card className="p-6 space-y-4">
        <div className="flex items-center justify-between">
          <h2 className="text-lg font-semibold text-text-primary">{t('sectionLines')}</h2>
          <Button type="button" variant="secondary" size="sm" onClick={addLine}>
            <Plus className="w-4 h-4 mr-1" /> {t('addLine')}
          </Button>
        </div>

        <div className="space-y-3">
          {lines.map((row, i) => (
            <div
              key={i}
              className="flex flex-col sm:flex-row gap-2 sm:items-end border border-border rounded-lg p-3"
            >
              <div className="flex-1 min-w-0">
                <Input
                  label={i === 0 ? t('colDescription') : undefined}
                  value={row.description}
                  onChange={(e) => updateLine(i, { description: e.target.value })}
                  placeholder={t('descriptionPlaceholder')}
                />
              </div>
              <Input
                className="w-full sm:w-24"
                label={i === 0 ? t('colQty') : undefined}
                value={row.quantity}
                onChange={(e) => updateLine(i, { quantity: e.target.value })}
              />
              <Input
                className="w-full sm:w-32"
                label={i === 0 ? t('colUnit') : undefined}
                value={row.unitPrice}
                onChange={(e) => updateLine(i, { unitPrice: e.target.value })}
              />
              <Button
                type="button"
                variant="ghost"
                size="sm"
                className="shrink-0"
                onClick={() => removeLine(i)}
                aria-label={t('removeLine')}
              >
                <Trash2 className="w-4 h-4 text-text-secondary" />
              </Button>
            </div>
          ))}
        </div>
      </Card>

      <Card className="p-6 bg-surface-hover/30 border-accent/20">
        <h3 className="text-sm font-semibold text-text-primary mb-3">{t('preview')}</h3>
        <div className="space-y-2 text-sm">
          <div className="flex justify-between">
            <span className="text-text-secondary">{t('subtotal')}</span>
            <span>{formatCurrency(subtotal)}</span>
          </div>
          <div className="flex justify-between">
            <span className="text-text-secondary">
              {feeModel === 'ABSORBED'
                ? t('feeLineAbsorbed', { pct: feeSafe })
                : t('feeLine', { pct: feeSafe })}
            </span>
            <span>{formatCurrency(feeAmount)}</span>
          </div>
          {feeModel === 'ABSORBED' && (
            <p className="text-xs text-text-muted">{t('previewAbsorbedHint')}</p>
          )}
          <div className="flex justify-between text-base font-semibold pt-2 border-t border-border">
            <span>{t('total')}</span>
            <span className="text-accent">{formatCurrency(totalAmount)}</span>
          </div>
        </div>
      </Card>

      <div className="flex gap-3">
        <Button type="submit" isLoading={busy}>
          {invoiceId ? t('submitUpdate') : t('submitCreate')}
        </Button>
        <Button
          type="button"
          variant="secondary"
          onClick={() => router.push('/invoices')}
        >
          {t('cancel')}
        </Button>
      </div>
    </form>
  )
}

const EU_MEMBER_STATES_FRONT = new Set([
  'AT', 'BE', 'BG', 'CY', 'CZ', 'DE', 'DK', 'EE', 'ES', 'FI', 'FR',
  'GR', 'HR', 'HU', 'IE', 'IT', 'LT', 'LU', 'LV', 'MT', 'NL', 'PL',
  'PT', 'RO', 'SE', 'SI', 'SK',
])

function RegimePreview({
  country,
  isBusiness,
}: {
  country: string
  isBusiness: boolean
}) {
  const t = useTranslations('invoices.form')
  const c = country.toUpperCase()
  let key: 'regimePtNormal' | 'regimeReverseCharge' | 'regimeEuB2c' | 'regimeExport'
  if (c === 'PT') key = 'regimePtNormal'
  else if (EU_MEMBER_STATES_FRONT.has(c)) {
    key = isBusiness ? 'regimeReverseCharge' : 'regimeEuB2c'
  } else key = 'regimeExport'
  return (
    <div className="text-xs px-3 py-2 rounded-md bg-surface-hover/40 border border-border/60 text-text-secondary">
      <span className="font-medium text-text-primary">{t('regimeLabel')}: </span>
      {t(key)}
    </div>
  )
}
