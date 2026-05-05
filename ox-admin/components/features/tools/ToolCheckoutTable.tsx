'use client'

import { useTranslations } from 'next-intl'
import type { ToolCheckoutActive } from '@/lib/queries/useTools'

type Props = {
  rows: ToolCheckoutActive[] | undefined
  isLoading: boolean
  onForceReturn?: (checkoutId: string) => void
  forcePending?: boolean
}

export function ToolCheckoutTable({
  rows,
  isLoading,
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

  return (
    <div className="overflow-x-auto rounded-lg border border-divider">
      <table className="w-full text-sm">
        <thead>
          <tr className="bg-primary text-left text-text-secondary">
            <th className="px-4 py-2 font-medium">{t('nameLabel')}</th>
            <th className="px-4 py-2 font-medium">{t('worker')}</th>
            <th className="px-4 py-2 font-medium">{t('since')}</th>
            {onForceReturn && <th className="px-4 py-2 font-medium w-32"> </th>}
          </tr>
        </thead>
        <tbody className="divide-y divide-divider">
          {rows.map((r) => (
            <tr key={r.id} className="bg-surface/30">
              <td className="px-4 py-2 text-white">{r.tool.name}</td>
              <td className="px-4 py-2 text-text-secondary">{r.worker.user.name}</td>
              <td className="px-4 py-2 text-text-secondary">
                {new Date(r.checkedOutAt).toLocaleString()}
              </td>
              {onForceReturn && (
                <td className="px-4 py-2">
                  <button
                    type="button"
                    disabled={forcePending}
                    onClick={() => {
                      if (window.confirm(t('forceReturnConfirm'))) onForceReturn(r.id)
                    }}
                    className="text-xs font-medium text-accent hover:underline disabled:opacity-40"
                  >
                    {t('forceReturn')}
                  </button>
                </td>
              )}
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  )
}
