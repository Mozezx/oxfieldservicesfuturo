'use client'

import { useCallback, useEffect, useMemo, useState } from 'react'
import { loadStripe } from '@stripe/stripe-js'
import { Elements, PaymentElement, useElements, useStripe } from '@stripe/react-stripe-js'
import { motion } from 'framer-motion'
import { Building2, CheckCircle2, Lock, Shield } from 'lucide-react'
import toast from 'react-hot-toast'
import { Button } from '@/components/ui/Button'

const API_BASE = process.env.NEXT_PUBLIC_API_URL ?? 'http://localhost:3000'
const DISPLAY_CURRENCY =
  (process.env.NEXT_PUBLIC_STRIPE_DISPLAY_CURRENCY ?? 'EUR').toUpperCase()

export type PublicInvoicePayload = {
  id: string
  number: string
  status: string
  clientName: string
  projectTitle: string
  items: Array<{
    description: string
    quantity: number
    unitPrice: number
    total: number
  }>
  subtotal: number
  feePercent: number
  feeAmount: number
  totalAmount: number
  feeModel: 'PASS_THROUGH' | 'ABSORBED'
  dueDate: string | null
  paidAt: string | null
  stripePaymentLinkUrl: string | null
}

type IntentPayload = {
  clientSecret: string | null
  paymentIntentId: string
  amount: number
  currency: string
  publishableKey: string
}

function apiHeaders(): Record<string, string> {
  const h: Record<string, string> = {}
  if (/ngrok/i.test(API_BASE)) {
    h['ngrok-skip-browser-warning'] = 'true'
  }
  return h
}

function formatMoney(amount: number, currencyCode: string) {
  try {
    return new Intl.NumberFormat('pt-PT', {
      style: 'currency',
      currency: currencyCode.toUpperCase(),
    }).format(amount)
  } catch {
    return `${amount.toFixed(2)} ${currencyCode}`
  }
}

function PaymentForm({
  invoiceId,
  onPaid,
}: {
  invoiceId: string
  onPaid: () => void
}) {
  const stripe = useStripe()
  const elements = useElements()
  const [busy, setBusy] = useState(false)

  const handlePay = async () => {
    if (!stripe || !elements) return
    setBusy(true)
    const returnUrl = `${window.location.origin}/pay/${invoiceId}/success`
    const { error } = await stripe.confirmPayment({
      elements,
      redirect: 'if_required',
      confirmParams: { return_url: returnUrl },
    })
    setBusy(false)
    if (error) {
      toast.error(error.message ?? 'Pagamento não concluído')
      return
    }
    onPaid()
  }

  return (
    <div className="space-y-4">
      <PaymentElement />
      <Button type="button" className="w-full" size="lg" isLoading={busy} onClick={handlePay}>
        Pagar agora
      </Button>
    </div>
  )
}

function PaymentSection({
  invoiceId,
  intent,
  onPaid,
}: {
  invoiceId: string
  intent: IntentPayload
  onPaid: () => void
}) {
  const stripePromise = useMemo(
    () => loadStripe(intent.publishableKey),
    [intent.publishableKey],
  )

  const appearance = useMemo(
    () => ({
      theme: 'stripe' as const,
      variables: {
        colorPrimary: '#2563EB',
        borderRadius: '8px',
        fontFamily: 'Inter, system-ui, sans-serif',
      },
    }),
    [],
  )

  if (!intent.clientSecret) {
    return (
      <p className="text-sm text-error">
        Não foi possível preparar o pagamento. Tente mais tarde ou use o link do Stripe enviado por
        e-mail.
      </p>
    )
  }

  return (
    <Elements stripe={stripePromise} options={{ clientSecret: intent.clientSecret, appearance }}>
      <PaymentForm invoiceId={invoiceId} onPaid={onPaid} />
    </Elements>
  )
}

export function InvoicePublicPayPage({
  invoiceId,
  token,
}: {
  invoiceId: string
  token: string
}) {
  const [invoice, setInvoice] = useState<PublicInvoicePayload | null>(null)
  const [loadError, setLoadError] = useState<string | null>(null)
  const [intent, setIntent] = useState<IntentPayload | null>(null)
  const [intentError, setIntentError] = useState<string | null>(null)
  const [loading, setLoading] = useState(true)
  const [loadingIntent, setLoadingIntent] = useState(false)
  const [paidLocal, setPaidLocal] = useState(false)

  const currency = intent?.currency?.toUpperCase() ?? DISPLAY_CURRENCY

  const loadInvoice = useCallback(async () => {
    if (!token) {
      setLoadError('Link incompleto: falta o token de acesso.')
      setLoading(false)
      return
    }
    setLoading(true)
    setLoadError(null)
    try {
      const res = await fetch(
        `${API_BASE}/invoices/${encodeURIComponent(invoiceId)}/public?token=${encodeURIComponent(token)}`,
        { headers: apiHeaders(), cache: 'no-store' },
      )
      if (!res.ok) {
        setLoadError(
          res.status === 403
            ? 'Acesso negado. Use o link completo enviado pela equipa.'
            : 'Não foi possível carregar esta cobrança.',
        )
        setInvoice(null)
        return
      }
      const data = (await res.json()) as PublicInvoicePayload
      setInvoice(data)
      if (data.status === 'paid') {
        setPaidLocal(true)
      }
    } catch {
      setLoadError('Erro de rede ao carregar a cobrança.')
      setInvoice(null)
    } finally {
      setLoading(false)
    }
  }, [invoiceId, token])

  useEffect(() => {
    void loadInvoice()
  }, [loadInvoice])

  const startIntent = useCallback(async () => {
    if (!token || !invoice || invoice.status === 'paid') return
    setLoadingIntent(true)
    setIntentError(null)
    try {
      const res = await fetch(
        `${API_BASE}/invoices/${encodeURIComponent(invoiceId)}/intent?token=${encodeURIComponent(token)}`,
        { method: 'POST', headers: { ...apiHeaders(), Accept: 'application/json' } },
      )
      if (!res.ok) {
        const msg =
          res.status === 403
            ? 'Token inválido.'
            : 'Não foi possível iniciar o pagamento.'
        setIntentError(msg)
        setIntent(null)
        return
      }
      const data = (await res.json()) as IntentPayload
      setIntent(data)
    } catch {
      setIntentError('Erro de rede.')
      setIntent(null)
    } finally {
      setLoadingIntent(false)
    }
  }, [invoice, invoiceId, token])

  useEffect(() => {
    if (
      invoice &&
      invoice.status !== 'paid' &&
      !paidLocal &&
      !intent &&
      !loadingIntent &&
      !intentError
    ) {
      void startIntent()
    }
  }, [invoice, paidLocal, intent, loadingIntent, intentError, startIntent])

  const showPaid = paidLocal || invoice?.status === 'paid'

  if (loading) {
    return (
      <div className="min-h-screen flex items-center justify-center bg-content-bg text-text-secondary text-sm">
        A carregar…
      </div>
    )
  }

  if (loadError || !invoice) {
    return (
      <div className="min-h-screen flex flex-col items-center justify-center bg-content-bg px-4">
        <p className="text-text-primary font-medium text-center max-w-md">{loadError}</p>
      </div>
    )
  }

  return (
    <div className="min-h-screen bg-content-bg text-text-primary">
      <header className="border-b border-border bg-surface">
        <div className="max-w-lg mx-auto px-4 py-6 flex items-center gap-3">
          <div className="h-10 w-10 rounded-card bg-accent-muted flex items-center justify-center">
            <Building2 className="h-5 w-5 text-accent" aria-hidden />
          </div>
          <div>
            <p className="text-xs text-text-secondary uppercase tracking-wide">OX — Pagamento</p>
            <h1 className="text-lg font-semibold">Cobrança #{invoice.number}</h1>
            <p className="text-sm text-text-secondary">{invoice.projectTitle}</p>
          </div>
        </div>
      </header>

      <main className="max-w-lg mx-auto px-4 py-8 space-y-8">
        {showPaid ? (
          <motion.div
            initial={{ opacity: 0, y: 8 }}
            animate={{ opacity: 1, y: 0 }}
            className="rounded-card border border-success/30 bg-success-muted p-6 text-center space-y-3"
          >
            <CheckCircle2 className="h-14 w-14 text-success mx-auto" />
            <h2 className="text-lg font-semibold text-text-primary">Pagamento recebido</h2>
            <p className="text-sm text-text-secondary">
              Obrigado, {invoice.clientName}. A equipa foi notificada.
            </p>
            {invoice.paidAt && (
              <p className="text-xs text-text-muted">
                {new Date(invoice.paidAt).toLocaleString('pt-PT')}
              </p>
            )}
          </motion.div>
        ) : (
          <>
            <section className="rounded-card border border-border bg-surface overflow-hidden">
              <table className="w-full text-sm">
                <thead>
                  <tr className="border-b border-border bg-surface-hover text-left text-text-secondary">
                    <th className="px-4 py-2 font-medium">Descrição</th>
                    <th className="px-4 py-2 font-medium text-right">Qtd</th>
                    <th className="px-4 py-2 font-medium text-right">Total</th>
                  </tr>
                </thead>
                <tbody>
                  {invoice.items.map((row, i) => (
                    <tr key={i} className="border-b border-divider last:border-0">
                      <td className="px-4 py-3">{row.description}</td>
                      <td className="px-4 py-3 text-right text-text-secondary">
                        {row.quantity}
                      </td>
                      <td className="px-4 py-3 text-right tabular-nums">
                        {formatMoney(row.total, currency)}
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </section>

            <section className="rounded-card border border-border bg-surface p-4 space-y-2 text-sm">
              <div className="flex justify-between text-text-secondary">
                <span>Subtotal</span>
                <span className="tabular-nums text-text-primary">
                  {formatMoney(invoice.subtotal, currency)}
                </span>
              </div>
              {invoice.feeModel === 'ABSORBED' ? (
                <div className="flex justify-between text-text-secondary">
                  <span className="pr-4">
                    Taxa da plataforma ({invoice.feePercent}%) — deduzida ao prestador
                  </span>
                  <span className="tabular-nums text-text-primary shrink-0">
                    {formatMoney(invoice.feeAmount, currency)}
                  </span>
                </div>
              ) : (
                <div className="flex justify-between text-text-secondary">
                  <span>Taxa de processamento ({invoice.feePercent}%)</span>
                  <span className="tabular-nums text-text-primary">
                    {formatMoney(invoice.feeAmount, currency)}
                  </span>
                </div>
              )}
              {invoice.feeModel === 'ABSORBED' && (
                <p className="text-xs text-text-muted">
                  O total a pagar corresponde ao subtotal; a taxa não é cobrada em sede adicional ao
                  cliente final.
                </p>
              )}
              <div className="flex justify-between text-base font-semibold pt-2 border-t border-border">
                <span>Total</span>
                <span className="tabular-nums text-accent">
                  {formatMoney(invoice.totalAmount, currency)}
                </span>
              </div>
              {invoice.dueDate && (
                <p className="text-xs text-text-muted pt-2">
                  Vencimento:{' '}
                  {new Date(invoice.dueDate).toLocaleDateString('pt-PT', {
                    day: '2-digit',
                    month: 'long',
                    year: 'numeric',
                  })}
                </p>
              )}
            </section>

            <section className="rounded-card border border-border bg-surface p-4 space-y-4">
              <h2 className="text-sm font-semibold flex items-center gap-2">
                <Lock className="h-4 w-4 text-text-secondary" />
                Pagamento seguro
              </h2>
              {loadingIntent && (
                <p className="text-sm text-text-secondary">A preparar formulário de pagamento…</p>
              )}
              {intentError && (
                <p className="text-sm text-error">{intentError}</p>
              )}
              {intent && !showPaid && (
                <PaymentSection
                  invoiceId={invoiceId}
                  intent={intent}
                  onPaid={() => {
                    setPaidLocal(true)
                    void loadInvoice()
                  }}
                />
              )}
              {invoice.stripePaymentLinkUrl && (
                <p className="text-xs text-text-muted text-center">
                  Problemas aqui?{' '}
                  <a
                    href={invoice.stripePaymentLinkUrl}
                    className="text-accent underline underline-offset-2"
                    target="_blank"
                    rel="noopener noreferrer"
                  >
                    Abrir página de pagamento Stripe
                  </a>
                </p>
              )}
            </section>
          </>
        )}

        <footer className="flex items-center justify-center gap-2 text-xs text-text-muted pb-8">
          <Shield className="h-3.5 w-3.5" />
          <span>Pagamentos processados por Stripe · ligação encriptada</span>
        </footer>
      </main>
    </div>
  )
}
