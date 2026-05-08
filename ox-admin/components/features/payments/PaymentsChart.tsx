'use client'

import {
  ComposedChart,
  Bar,
  Line,
  XAxis,
  YAxis,
  CartesianGrid,
  Tooltip,
  Legend,
  ResponsiveContainer,
} from 'recharts'
import { useTranslations } from 'next-intl'
import { formatCurrency } from '@/lib/utils/formatCurrency'

export interface InvoiceWeeklyDatum {
  week: string
  paid: number
  pending: number
}

interface PaymentsChartProps {
  data: InvoiceWeeklyDatum[]
}

const COLORS = {
  paid: '#16A34A',
  pending: '#2563EB',
  total: '#8B5CF6',
}

function CustomTooltip({
  active,
  payload,
  label,
  labels,
}: {
  active?: boolean
  payload?: { dataKey: string; value: number; color: string }[]
  label?: string
  labels: { paid: string; pending: string; total: string }
}) {
  if (!active || !payload?.length) return null
  const totalVal = (payload[0]?.value ?? 0) + (payload[1]?.value ?? 0)
  return (
    <div className="rounded-lg border border-border bg-surface shadow-lg p-3 text-xs min-w-[160px]">
      <p className="font-semibold text-text-primary mb-2">{label}</p>
      {payload.map((entry) => (
        <div key={entry.dataKey} className="flex items-center justify-between gap-4 mb-1">
          <span className="flex items-center gap-1.5 text-text-secondary">
            <span
              className="w-2.5 h-2.5 rounded-sm inline-block"
              style={{ background: entry.color }}
            />
            {entry.dataKey === 'paid' ? labels.paid : labels.pending}
          </span>
          <span className="font-medium text-text-primary">{formatCurrency(entry.value)}</span>
        </div>
      ))}
      <div className="border-t border-border mt-2 pt-2 flex items-center justify-between">
        <span className="text-text-secondary">{labels.total}</span>
        <span className="font-bold text-text-primary">{formatCurrency(totalVal)}</span>
      </div>
    </div>
  )
}

export function PaymentsChart({ data }: PaymentsChartProps) {
  const t = useTranslations('payments')
  const labels = {
    paid: t('chartSeriesPaid'),
    pending: t('chartSeriesPending'),
    total: t('chartTotal'),
  }

  const chartData = data.map((d) => ({
    ...d,
    total: d.paid + d.pending,
  }))

  const hasRealData = data.length > 0 && chartData.some((d) => d.paid > 0 || d.pending > 0)

  return (
    <div>
      {!hasRealData && (
        <p className="text-xs text-text-disabled mb-3 italic">{t('chartIllustrative')}</p>
      )}
      <ResponsiveContainer width="100%" height={300}>
        <ComposedChart data={hasRealData ? chartData : MOCK_WEEKS} margin={{ top: 8, right: 16, left: 0, bottom: 4 }}>
          <defs>
            <linearGradient id="gradPaid" x1="0" y1="0" x2="0" y2="1">
              <stop offset="5%" stopColor={COLORS.paid} stopOpacity={0.2} />
              <stop offset="95%" stopColor={COLORS.paid} stopOpacity={0} />
            </linearGradient>
            <linearGradient id="gradPending" x1="0" y1="0" x2="0" y2="1">
              <stop offset="5%" stopColor={COLORS.pending} stopOpacity={0.15} />
              <stop offset="95%" stopColor={COLORS.pending} stopOpacity={0} />
            </linearGradient>
          </defs>
          <CartesianGrid strokeDasharray="3 3" stroke="#E2E8F0" vertical={false} />
          <XAxis
            dataKey="week"
            tick={{ fill: '#64748B', fontSize: 12 }}
            axisLine={false}
            tickLine={false}
          />
          <YAxis
            tick={{ fill: '#64748B', fontSize: 11 }}
            axisLine={false}
            tickLine={false}
            tickFormatter={(v) => `€${(v / 1000).toFixed(0)}k`}
            width={44}
          />
          <Tooltip
            content={<CustomTooltip labels={labels} />}
            cursor={{ fill: '#F1F5F9' }}
          />
          <Legend
            wrapperStyle={{ fontSize: 12, color: '#64748B', paddingTop: 12 }}
            iconType="circle"
            iconSize={8}
            formatter={(value) =>
              value === 'paid' ? labels.paid : value === 'pending' ? labels.pending : t('chartTotalLine')
            }
          />
          <Bar
            dataKey="paid"
            name="paid"
            fill={COLORS.paid}
            radius={[4, 4, 0, 0]}
            maxBarSize={40}
            opacity={0.9}
          />
          <Bar
            dataKey="pending"
            name="pending"
            fill={COLORS.pending}
            radius={[4, 4, 0, 0]}
            maxBarSize={40}
            opacity={0.85}
          />
          <Line
            type="monotone"
            dataKey="total"
            name={t('chartTotalLine')}
            stroke={COLORS.total}
            strokeWidth={2}
            dot={{ fill: COLORS.total, r: 3, strokeWidth: 0 }}
            activeDot={{ r: 5, strokeWidth: 2, stroke: '#fff' }}
          />
        </ComposedChart>
      </ResponsiveContainer>

      <div className="flex gap-6 mt-4 pt-4 border-t border-border flex-wrap">
        {[
          { color: COLORS.paid, label: labels.paid, desc: t('chartLegendPaidDesc') },
          { color: COLORS.pending, label: labels.pending, desc: t('chartLegendPendingDesc') },
          { color: COLORS.total, label: t('chartTotalLine'), desc: t('chartLegendTotalDesc') },
        ].map(({ color, label, desc }) => (
          <div key={label} className="flex items-start gap-2">
            <div className="w-3 h-3 rounded-full mt-0.5 shrink-0" style={{ background: color }} />
            <div>
              <p className="text-xs font-medium text-text-primary">{label}</p>
              <p className="text-xs text-text-disabled">{desc}</p>
            </div>
          </div>
        ))}
      </div>
    </div>
  )
}

const MOCK_WEEKS = [
  { week: 'Sem 1', paid: 1200, pending: 800 },
  { week: 'Sem 2', paid: 2100, pending: 1400 },
  { week: 'Sem 3', paid: 900, pending: 2200 },
  { week: 'Sem 4', paid: 2800, pending: 600 },
].map((d) => ({ ...d, total: d.paid + d.pending }))
