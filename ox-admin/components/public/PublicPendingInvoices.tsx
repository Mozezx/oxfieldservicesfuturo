'use client'

import { portalCopy } from './labels'

const DISPLAY_CURRENCY = (process.env.NEXT_PUBLIC_STRIPE_DISPLAY_CURRENCY ?? 'EUR').toUpperCase()

function formatMoney(amount: number) {
  try {
    return new Intl.NumberFormat('pt-PT', {
      style: 'currency',
      currency: DISPLAY_CURRENCY,
    }).format(amount)
  } catch {
    return `${amount.toFixed(2)} ${DISPLAY_CURRENCY}`
  }
}

export function PublicPendingInvoices({
  invoices,
}: {
  invoices: Array<{
    id: string
    number: string
    totalAmount: number
    dueDate: string | null
    status: string
    payToken: string
  }>
}) {
  if (invoices.length === 0) return null

  return (
    <>
      <hr className="mt-16 border-t border-slate-100" aria-hidden />
      <section className="rounded-xl bg-slate-50 p-5">
        <h2 className="text-lg font-semibold text-text-primary">{portalCopy.invoiceSection}</h2>
        <ul className="mt-4 space-y-3">
        {invoices.map((inv) => {
          const href = `/pay/${inv.id}?token=${encodeURIComponent(inv.payToken)}`
          const due =
            inv.dueDate &&
            new Date(inv.dueDate).toLocaleDateString(undefined, {
              day: 'numeric',
              month: 'short',
              year: 'numeric',
            })
          return (
            <li
              key={inv.id}
              className="flex flex-col gap-2 rounded-card border border-border bg-surface p-4 sm:flex-row sm:items-center sm:justify-between"
            >
              <div>
                <p className="font-medium text-text-primary">{inv.number}</p>
                <p className="text-sm text-text-secondary">
                  {formatMoney(inv.totalAmount)}
                  {due && (
                    <>
                      {' · '}
                      {portalCopy.due} {due}
                    </>
                  )}
                  {portalCopy.invoiceStatuses[inv.status] && (
                    <span className="ml-2 text-xs text-warning">{portalCopy.invoiceStatuses[inv.status]}</span>
                  )}
                </p>
              </div>
              <a
                href={href}
                className="inline-flex items-center justify-center rounded-btn bg-accent px-4 py-2 text-sm font-medium text-white hover:opacity-90"
              >
                {portalCopy.payNow}
              </a>
            </li>
          )
        })}
      </ul>
      </section>
    </>
  )
}
