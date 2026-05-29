'use client';

import { useQuery, useMutation } from '@tanstack/react-query';
import { getMySupplier, getSupplierEarnings, startStripeOnboarding } from '@/lib/api';
import { Button } from '@/components/ui/button';
import { CreditCard, TrendingUp, DollarSign, ArrowUpRight } from 'lucide-react';
import { toast } from 'sonner';

const STATUS_LABELS: Record<string, string> = {
  PAID: 'Pago',
  CONFIRMED: 'Confirmado',
  PREPARING: 'Preparando',
  DISPATCHED: 'Enviado',
  DELIVERED: 'Entregue',
};

const STATUS_COLOR: Record<string, string> = {
  PAID:      '#60A5FA',
  CONFIRMED: '#34D399',
  PREPARING: '#FBBF24',
  DISPATCHED:'#F59E0B',
  DELIVERED: '#34D399',
};

export default function FinanceiroPage() {
  const { data: supplier } = useQuery({ queryKey: ['my-supplier'], queryFn: getMySupplier });

  const { data: earnings } = useQuery({
    queryKey: ['supplier-earnings', supplier?.id],
    queryFn: () => getSupplierEarnings(supplier!.id),
    enabled: !!supplier?.id,
  });

  const stripeMutation = useMutation({
    mutationFn: startStripeOnboarding,
    onSuccess: (data: any) => { window.location.href = data.url; },
    onError: (err: any) => toast.error(err?.response?.data?.message ?? 'Erro'),
  });

  return (
    <div className="min-h-screen bg-forge-grid">
      <div className="p-8 space-y-8 max-w-4xl">

        {/* Header */}
        <div>
          <p
            className="text-[10px] font-bold tracking-[0.2em] uppercase mb-1.5"
            style={{ color: 'var(--color-muted-foreground)', fontFamily: 'var(--font-dm-mono), monospace' }}
          >
            Gestão
          </p>
          <h1 className="text-[2rem] leading-tight font-display">Financeiro</h1>
        </div>

        {/* Stripe CTA */}
        {supplier && !supplier.stripeOnboarded && (
          <div
            className="p-5 rounded-lg border flex items-center justify-between gap-4"
            style={{
              background: 'var(--color-card)',
              borderColor: 'color-mix(in oklch, var(--color-info) 28%, var(--color-border))',
            }}
          >
            <div className="flex items-center gap-4">
              <div
                className="w-10 h-10 rounded-md flex items-center justify-center flex-shrink-0"
                style={{ background: 'color-mix(in oklch, var(--color-info) 12%, transparent)' }}
              >
                <CreditCard className="h-5 w-5" style={{ color: 'var(--color-info)' }} />
              </div>
              <div>
                <p className="font-medium text-sm">Conecte sua conta bancária</p>
                <p className="text-xs text-muted-foreground mt-0.5">
                  Para receber repasses automáticos, conecte via Stripe Connect.
                </p>
              </div>
            </div>
            <Button
              size="sm"
              onClick={() => stripeMutation.mutate()}
              disabled={stripeMutation.isPending}
            >
              {stripeMutation.isPending ? 'Aguarde...' : 'Conectar conta'}
            </Button>
          </div>
        )}

        {/* KPI Cards */}
        <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">
          <div className="p-6 rounded-lg border border-border bg-card">
            <div className="flex items-center justify-between mb-5">
              <span
                className="text-[9px] font-bold tracking-[0.18em] uppercase"
                style={{ color: 'var(--color-muted-foreground)', fontFamily: 'var(--font-dm-mono), monospace' }}
              >
                Total Recebido
              </span>
              <DollarSign className="h-3.5 w-3.5 text-muted-foreground/40" />
            </div>
            <div
              className="text-[2.5rem] font-bold leading-none tracking-tight"
              style={{ color: 'var(--color-primary)', fontFamily: 'var(--font-dm-mono), monospace' }}
            >
              €{(earnings?.totalReceived ?? 0).toFixed(2)}
            </div>
            <p className="text-xs text-muted-foreground mt-2.5">após comissão OXHUB</p>
          </div>

          <div className="p-6 rounded-lg border border-border bg-card">
            <div className="flex items-center justify-between mb-5">
              <span
                className="text-[9px] font-bold tracking-[0.18em] uppercase"
                style={{ color: 'var(--color-muted-foreground)', fontFamily: 'var(--font-dm-mono), monospace' }}
              >
                Comissão Paga
              </span>
              <TrendingUp className="h-3.5 w-3.5 text-muted-foreground/40" />
            </div>
            <div
              className="text-[2.5rem] font-bold leading-none tracking-tight"
              style={{ fontFamily: 'var(--font-dm-mono), monospace' }}
            >
              €{(earnings?.totalCommission ?? 0).toFixed(2)}
            </div>
            <p className="text-xs text-muted-foreground mt-2.5">
              {supplier?.commissionPct}% por venda
            </p>
          </div>

          <div className="p-6 rounded-lg border border-border bg-card">
            <div className="flex items-center justify-between mb-5">
              <span
                className="text-[9px] font-bold tracking-[0.18em] uppercase"
                style={{ color: 'var(--color-muted-foreground)', fontFamily: 'var(--font-dm-mono), monospace' }}
              >
                Pedidos Pagos
              </span>
              <ArrowUpRight className="h-3.5 w-3.5 text-muted-foreground/40" />
            </div>
            <div
              className="text-[2.5rem] font-bold leading-none tracking-tight"
              style={{ fontFamily: 'var(--font-dm-mono), monospace' }}
            >
              {earnings?.orderCount ?? 0}
            </div>
            <p className="text-xs text-muted-foreground mt-2.5">transações concluídas</p>
          </div>
        </div>

        {/* Transaction table */}
        <div>
          <p
            className="text-[10px] font-bold tracking-[0.2em] uppercase mb-4"
            style={{ color: 'var(--color-muted-foreground)', fontFamily: 'var(--font-dm-mono), monospace' }}
          >
            Extrato de Pedidos
          </p>

          <div className="rounded-lg border border-border overflow-hidden bg-card">
            {earnings?.orders?.length ? (
              <div>
                {/* Table header */}
                <div
                  className="grid px-4 py-2.5 text-[10px] font-bold tracking-[0.14em] uppercase border-b border-border"
                  style={{
                    color: 'var(--color-muted-foreground)',
                    background: 'var(--color-muted)',
                    fontFamily: 'var(--font-dm-mono), monospace',
                    gridTemplateColumns: '1fr 120px 100px 1fr',
                  }}
                >
                  <span>Pedido</span>
                  <span>Status</span>
                  <span>Data</span>
                  <span className="text-right">Valor</span>
                </div>

                {earnings.orders.map((order: any, i: number) => (
                  <div
                    key={order.id}
                    className="grid items-center px-4 py-3 text-sm border-b border-border last:border-b-0"
                    style={{
                      gridTemplateColumns: '1fr 120px 100px 1fr',
                      background:
                        i % 2 === 0
                          ? 'var(--color-card)'
                          : 'color-mix(in oklch, var(--color-muted) 40%, var(--color-card))',
                    }}
                  >
                    <span
                      className="text-[11px] tracking-widest"
                      style={{ color: 'var(--color-muted-foreground)', fontFamily: 'var(--font-dm-mono), monospace' }}
                    >
                      #{order.id.slice(-8).toUpperCase()}
                    </span>
                    <span
                      className="text-[11px] font-medium"
                      style={{ color: STATUS_COLOR[order.status] ?? '#9CA3AF' }}
                    >
                      {STATUS_LABELS[order.status] ?? order.status}
                    </span>
                    <span
                      className="text-[11px]"
                      style={{ color: 'var(--color-muted-foreground)', fontFamily: 'var(--font-dm-mono), monospace' }}
                    >
                      {new Date(order.createdAt).toLocaleDateString('pt-PT')}
                    </span>
                    <div className="text-right">
                      <p
                        className="font-bold text-[13px]"
                        style={{ color: 'var(--color-primary)', fontFamily: 'var(--font-dm-mono), monospace' }}
                      >
                        €{order.supplierReceives.toFixed(2)}
                      </p>
                      <p
                        className="text-[10px]"
                        style={{ color: 'var(--color-muted-foreground)', fontFamily: 'var(--font-dm-mono), monospace' }}
                      >
                        −€{order.commissionAmt.toFixed(2)} comissão
                      </p>
                    </div>
                  </div>
                ))}
              </div>
            ) : (
              <div className="text-center text-muted-foreground py-12 text-sm">
                Nenhuma transação ainda.
              </div>
            )}
          </div>
        </div>
      </div>
    </div>
  );
}
