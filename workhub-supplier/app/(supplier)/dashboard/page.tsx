'use client';

import { useQuery, useMutation } from '@tanstack/react-query';
import {
  getMySupplier,
  getSupplierOrders,
  getSupplierEarnings,
  startStripeOnboarding,
} from '@/lib/api';
import { Button } from '@/components/ui/button';
import {
  ShoppingBag,
  DollarSign,
  Percent,
  AlertCircle,
  ArrowRight,
  Plus,
  CreditCard,
  Store,
} from 'lucide-react';
import Link from 'next/link';
import { toast } from 'sonner';

const STATUS_CONFIG = {
  APPROVED: {
    label: 'Aprovado',
    style: { color: 'var(--color-success)', background: 'color-mix(in oklch, var(--color-success) 12%, transparent)', border: '1px solid color-mix(in oklch, var(--color-success) 25%, transparent)' },
  },
  PENDING: {
    label: 'Em análise',
    style: { color: 'var(--color-warning)', background: 'color-mix(in oklch, var(--color-warning) 12%, transparent)', border: '1px solid color-mix(in oklch, var(--color-warning) 25%, transparent)' },
  },
  REJECTED: {
    label: 'Rejeitado',
    style: { color: 'var(--color-destructive)', background: 'color-mix(in oklch, var(--color-destructive) 12%, transparent)', border: '1px solid color-mix(in oklch, var(--color-destructive) 25%, transparent)' },
  },
} as const;

export default function DashboardPage() {
  const { data: supplier, isLoading } = useQuery({
    queryKey: ['my-supplier'],
    queryFn: getMySupplier,
  });

  const stripeMutation = useMutation({
    mutationFn: startStripeOnboarding,
    onSuccess: (data: any) => { window.location.href = data.url; },
    onError: (err: any) => toast.error(err?.response?.data?.message ?? 'Erro'),
  });

  const { data: earnings } = useQuery({
    queryKey: ['supplier-earnings', supplier?.id],
    queryFn: () => getSupplierEarnings(supplier!.id),
    enabled: !!supplier?.id,
  });

  const { data: orders } = useQuery({
    queryKey: ['supplier-orders', supplier?.id],
    queryFn: () => getSupplierOrders(supplier!.id),
    enabled: !!supplier?.id,
  });

  if (isLoading) {
    return (
      <div className="p-8 space-y-4">
        {[...Array(3)].map((_, i) => (
          <div key={i} className="h-28 rounded-lg bg-card animate-pulse" />
        ))}
      </div>
    );
  }

  if (!supplier) {
    return (
      <div className="flex items-center justify-center min-h-screen p-8 bg-forge-grid">
        <div className="text-center space-y-5 max-w-sm">
          <div
            className="w-16 h-16 rounded-full flex items-center justify-center mx-auto"
            style={{ background: 'var(--color-muted)' }}
          >
            <Store className="h-7 w-7 text-muted-foreground" />
          </div>
          <div>
            <h2 className="text-2xl font-display">Sem loja cadastrada</h2>
            <p className="text-sm text-muted-foreground mt-1.5">
              Registe a sua loja para começar a vender na plataforma OXHUB.
            </p>
          </div>
          <Button asChild>
            <Link href="/cadastro">
              Registar minha loja
              <ArrowRight className="h-4 w-4 ml-2" />
            </Link>
          </Button>
        </div>
      </div>
    );
  }

  const sc = STATUS_CONFIG[supplier.status as keyof typeof STATUS_CONFIG] ?? STATUS_CONFIG.PENDING;

  return (
    <div className="min-h-screen bg-forge-grid">
      <div className="p-8 space-y-8 max-w-5xl">

        {/* Header */}
        <div className="flex items-start justify-between gap-6 animate-fade-in">
          <div>
            <p
              className="text-[10px] font-bold tracking-[0.2em] uppercase mb-2"
              style={{ color: 'var(--color-muted-foreground)', fontFamily: 'var(--font-dm-mono), monospace' }}
            >
              Portal do Fornecedor
            </p>
            <h1 className="text-[2rem] leading-tight font-display">{supplier.companyName}</h1>
            <div className="flex items-center gap-2.5 mt-3">
              <span
                className="text-[11px] px-2.5 py-1 rounded-full font-medium"
                style={sc.style}
              >
                {sc.label}
              </span>
              {supplier.status === 'APPROVED' && !supplier.stripeOnboarded && (
                <button
                  onClick={() => stripeMutation.mutate()}
                  disabled={stripeMutation.isPending}
                  className="text-[11px] px-2.5 py-1 rounded-full transition-colors"
                  style={{
                    color: 'var(--color-primary)',
                    border: '1px solid color-mix(in oklch, var(--color-primary) 30%, transparent)',
                  }}
                >
                  Conectar conta bancária →
                </button>
              )}
            </div>
          </div>

          <div className="flex gap-2 flex-shrink-0 pt-1">
            <Button asChild size="sm">
              <Link href="/produtos/novo">
                <Plus className="h-3.5 w-3.5 mr-1.5" />
                Novo produto
              </Link>
            </Button>
            <Button asChild size="sm" variant="outline">
              <Link href="/pedidos">Ver pedidos</Link>
            </Button>
          </div>
        </div>

        {/* Pending banner */}
        {supplier.status === 'PENDING' && (
          <div
            className="flex items-center gap-3 p-4 rounded-r-lg text-sm"
            style={{
              borderLeft: '3px solid var(--color-warning)',
              background: 'color-mix(in oklch, var(--color-warning) 6%, transparent)',
            }}
          >
            <AlertCircle className="h-4 w-4 flex-shrink-0" style={{ color: 'var(--color-warning)' }} />
            <span style={{ color: 'var(--color-warning)' }}>
              Cadastro em análise — aguarde aprovação do administrador OXHUB.
            </span>
          </div>
        )}

        {/* KPI Cards */}
        <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">
          {/* Revenue */}
          <div className="p-6 rounded-lg border border-border bg-card animate-slide-up" style={{ animationDelay: '0.1s' }}>
            <div className="flex items-center justify-between mb-5">
              <span
                className="text-[9px] font-bold tracking-[0.18em] uppercase"
                style={{ color: 'var(--color-muted-foreground)', fontFamily: 'var(--font-dm-mono), monospace' }}
              >
                Receita Total
              </span>
              <DollarSign className="h-3.5 w-3.5 text-muted-foreground/40" />
            </div>
            <div
              className="text-[2.5rem] font-bold leading-none tracking-tight"
              style={{ color: 'var(--color-primary)', fontFamily: 'var(--font-dm-mono), monospace' }}
            >
              €{(earnings?.totalReceived ?? 0).toFixed(2)}
            </div>
            <p className="text-xs text-muted-foreground mt-2.5">
              {earnings?.orderCount ?? 0} pedidos concluídos
            </p>
          </div>

          {/* Orders */}
          <div className="p-6 rounded-lg border border-border bg-card animate-slide-up" style={{ animationDelay: '0.2s' }}>
            <div className="flex items-center justify-between mb-5">
              <span
                className="text-[9px] font-bold tracking-[0.18em] uppercase"
                style={{ color: 'var(--color-muted-foreground)', fontFamily: 'var(--font-dm-mono), monospace' }}
              >
                Pedidos Recentes
              </span>
              <ShoppingBag className="h-3.5 w-3.5 text-muted-foreground/40" />
            </div>
            <div
              className="text-[2.5rem] font-bold leading-none tracking-tight"
              style={{ fontFamily: 'var(--font-dm-mono), monospace' }}
            >
              {orders?.total ?? 0}
            </div>
            <Link
              href="/pedidos"
              className="inline-flex items-center gap-1 text-xs mt-2.5 transition-opacity hover:opacity-80"
              style={{ color: 'var(--color-primary)' }}
            >
              Ver todos <ArrowRight className="h-3 w-3" />
            </Link>
          </div>

          {/* Commission */}
          <div className="p-6 rounded-lg border border-border bg-card animate-slide-up" style={{ animationDelay: '0.3s' }}>
            <div className="flex items-center justify-between mb-5">
              <span
                className="text-[9px] font-bold tracking-[0.18em] uppercase"
                style={{ color: 'var(--color-muted-foreground)', fontFamily: 'var(--font-dm-mono), monospace' }}
              >
                Comissão OXHUB
              </span>
              <Percent className="h-3.5 w-3.5 text-muted-foreground/40" />
            </div>
            <div
              className="text-[2.5rem] font-bold leading-none tracking-tight"
              style={{ fontFamily: 'var(--font-dm-mono), monospace' }}
            >
              {supplier.commissionPct}
              <span className="text-[1.5rem] text-muted-foreground">%</span>
            </div>
            <p className="text-xs text-muted-foreground mt-2.5">por venda realizada</p>
          </div>
        </div>

        {/* Stripe Connect CTA */}
        {supplier.status === 'APPROVED' && !supplier.stripeOnboarded && (
          <div
            className="p-5 rounded-lg border flex items-center justify-between gap-4 glass"
            style={{
              borderColor: 'color-mix(in oklch, var(--color-info) 25%, var(--color-border))',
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
                  Receba repasses automáticos das suas vendas via Stripe Connect.
                </p>
              </div>
            </div>
            <Button
              size="sm"
              onClick={() => stripeMutation.mutate()}
              disabled={stripeMutation.isPending}
            >
              {stripeMutation.isPending ? 'Aguarde...' : 'Conectar'}
            </Button>
          </div>
        )}
      </div>
    </div>
  );
}
