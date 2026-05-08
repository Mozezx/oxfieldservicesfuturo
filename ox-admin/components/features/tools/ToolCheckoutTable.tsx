'use client'

import { useTranslations } from 'next-intl'
import type { ToolCheckoutActive } from '@/lib/queries/useTools'

type Props = {
  rows: ToolCheckoutActive[] | undefined
  isLoading: boolean
  onConfirmReturn?: (checkoutId: string) => void
  confirmPending?: boolean
  onForceReturn?: (checkoutId: string) => void
  forcePending?: boolean
}

function checkoutStatusLabel(status: string, t: ReturnType<typeof useTranslations<'toolsPage'>>) {
  switch (status) {
    case 'CHECKED_OUT':
      return t('statusOut')
    case 'RETURN_PENDING':
      return t('statusReturnPending')
    default:
      return status
  }
}

export function ToolCheckoutTable({
  rows,
  isLoading,
  onConfirmReturn,
  confirmPending,
  onForceReturn,
  forcePending,
}: Props) {
  const t = useTranslations('toolsPage')

  if (isLoading) {
    return <p className="text-text-secondary text-sm">{t('loading')}</p>
  }
  if (!rows?.length) {
    return <p className="text-text-secondary text-sm">—</p>
  }

  const showActions = onConfirmReturn || onForceReturn

  return (
    <div className="overflow-x-auto rounded-lg border border-border">
      <table className="w-full text-sm">
        <thead>
          <tr className="bg-surface-hover border-b border-border text-left text-text-secondary">
            <th className="px-4 py-2 font-medium">{t('nameLabel')}</th>
            <th className="px-4 py-2 font-medium">{t('worker')}</th>
            <th className="px-4 py-2 font-medium">{t('statusColumn')}</th>
            <th className="px-4 py-2 font-medium">{t('since')}</th>
            {showActions && <th className="px-4 py-2 font-medium w-48"> </th>}
          </tr>
        </thead>
        <tbody className="divide-y divide-border">
          {rows.map((r) => (
            <tr key={r.id} className="hover:bg-surface-hover">
              <td className="px-4 py-2 text-text-primary">{r.tool.name}</td>
              <td className="px-4 py-2 text-text-secondary">{r.worker.user.name}</td>
              <td className="px-4 py-2 text-text-secondary">
                <span
                  className={
                    r.status === 'RETURN_PENDING'
                      ? 'text-warning font-medium'
                      : ''
                  }
                >
                  {checkoutStatusLabel(r.status, t)}
                </span>
              </td>
              <td className="px-4 py-2 text-text-secondary">
                {r.status === 'RETURN_PENDING' && r.returnRequestedAt
                  ? new Date(r.returnRequestedAt).toLocaleString()
                  : new Date(r.checkedOutAt).toLocaleString()}
              </td>
              {showActions && (
                <td className="px-4 py-2">
                  <div className="flex flex-col gap-1.5 sm:flex-row sm:flex-wrap sm:justify-end">
                    {r.status === 'RETURN_PENDING' && onConfirmReturn && (
                      <button
                        type="button"
                        disabled={confirmPending}
                        onClick={() => {
                          if (window.confirm(t('confirmReceiptConfirm'))) onConfirmReturn(r.id)
                        }}
                        className="text-xs font-semibold text-accent hover:underline disabled:opacity-40"
                      >
                        {t('confirmReceipt')}
                      </button>
                    )}
                    {onForceReturn && (
                      <button
                        type="button"
                        disabled={forcePending}
                        onClick={() => {
                          if (window.confirm(t('forceReturnConfirm'))) onForceReturn(r.id)
                        }}
                        className="text-xs font-medium text-text-secondary hover:underline disabled:opacity-40"
                      >
                        {t('forceReturn')}
                      </button>
                    )}
                  </div>
                </td>
              )}
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  )
}
