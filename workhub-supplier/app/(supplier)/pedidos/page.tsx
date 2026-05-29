'use client';

import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import { getMySupplier, getSupplierOrders, updateOrderStatus } from '@/lib/api';
import {
  Select,
  SelectContent,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from '@/components/ui/select';
import { ShoppingBag } from 'lucide-react';
import { toast } from 'sonner';

const STATUS_LABELS: Record<string, string> = {
  PENDING_PAYMENT: 'Aguardando pagamento',
  PAID: 'Pago',
  CONFIRMED: 'Confirmado',
  PREPARING: 'Em preparação',
  DISPATCHED: 'Enviado',
  DELIVERED: 'Entregue',
  CANCELLED: 'Cancelado',
  REFUNDED: 'Reembolsado',
};

// Inline styles for status pills — prevents Tailwind from purging dynamic classes
const STATUS_PILL: Record<string, React.CSSProperties> = {
  PENDING_PAYMENT: { color: '#9CA3AF', background: 'rgba(156,163,175,0.12)' },
  PAID:            { color: '#60A5FA', background: 'rgba(96,165,250,0.12)' },
  CONFIRMED:       { color: '#34D399', background: 'rgba(52,211,153,0.12)' },
  PREPARING:       { color: '#FBBF24', background: 'rgba(251,191,36,0.12)' },
  DISPATCHED:      { color: '#F59E0B', background: 'rgba(245,158,11,0.14)' },
  DELIVERED:       { color: '#34D399', background: 'rgba(52,211,153,0.15)' },
  CANCELLED:       { color: '#F87171', background: 'rgba(248,113,113,0.12)' },
  REFUNDED:        { color: '#60A5FA', background: 'rgba(96,165,250,0.12)' },
};

// Left border color per status
const STATUS_BORDER_COLOR: Record<string, string> = {
  PENDING_PAYMENT: '#4B5563',
  PAID:            '#3B82F6',
  CONFIRMED:       '#10B981',
  PREPARING:       '#F59E0B',
  DISPATCHED:      '#F59E0B',
  DELIVERED:       '#10B981',
  CANCELLED:       '#EF4444',
  REFUNDED:        '#3B82F6',
};

const NEXT_STATUS: Record<string, string[]> = {
  PAID:       ['CONFIRMED', 'CANCELLED'],
  CONFIRMED:  ['PREPARING', 'CANCELLED'],
  PREPARING:  ['DISPATCHED'],
  DISPATCHED: ['DELIVERED'],
};

export default function PedidosPage() {
  const qc = useQueryClient();
  const { data: supplier } = useQuery({ queryKey: ['my-supplier'], queryFn: getMySupplier });

  const { data: orders, isLoading } = useQuery({
    queryKey: ['supplier-orders', supplier?.id],
    queryFn: () => getSupplierOrders(supplier!.id),
    enabled: !!supplier?.id,
  });

  const statusMutation = useMutation({
    mutationFn: ({ id, status }: { id: string; status: string }) =>
      updateOrderStatus(id, status),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['supplier-orders'] });
      toast.success('Status atualizado');
    },
    onError: (err: any) => toast.error(err?.response?.data?.message ?? 'Erro'),
  });

  if (isLoading) {
    return (
      <div className="p-8 space-y-3">
        {[...Array(5)].map((_, i) => (
          <div key={i} className="h-[76px] rounded-lg bg-card animate-pulse" />
        ))}
      </div>
    );
  }

  const items = orders?.items ?? [];

  return (
    <div className="min-h-screen bg-forge-grid">
      <div className="p-8 space-y-7 max-w-4xl">

        {/* Header */}
        <div>
          <p
            className="text-[10px] font-bold tracking-[0.2em] uppercase mb-1.5"
            style={{ color: 'var(--color-muted-foreground)', fontFamily: 'var(--font-dm-mono), monospace' }}
          >
            Operações
          </p>
          <h1 className="text-[2rem] leading-tight font-display">Pedidos Recebidos</h1>
          {items.length > 0 && (
            <p className="text-sm text-muted-foreground mt-1">
              {items.length} pedido{items.length !== 1 ? 's' : ''}
            </p>
          )}
        </div>

        {/* Empty state */}
        {items.length === 0 && (
          <div className="flex flex-col items-center justify-center py-28 space-y-5">
            <div
              className="w-16 h-16 rounded-full flex items-center justify-center"
              style={{ background: 'var(--color-muted)' }}
            >
              <ShoppingBag className="h-7 w-7 text-muted-foreground" />
            </div>
            <div className="text-center">
              <h3 className="font-medium">Nenhum pedido ainda</h3>
              <p className="text-sm text-muted-foreground mt-1">
                Quando um cliente fizer um pedido, ele aparecerá aqui.
              </p>
            </div>
          </div>
        )}

        {/* Order list */}
        {items.length > 0 && (
          <div className="space-y-2">
            {items.map((order: any) => (
              <div
                key={order.id}
                className="rounded-lg border border-border bg-card overflow-hidden"
                style={{
                  borderLeft: `3px solid ${STATUS_BORDER_COLOR[order.status] ?? '#4B5563'}`,
                }}
              >
                <div className="px-4 py-3.5 flex items-center justify-between gap-4">
                  <div className="space-y-1.5 min-w-0">
                    {/* Order ID + Status */}
                    <div className="flex items-center gap-2.5 flex-wrap">
                      <span
                        className="text-[11px] tracking-widest"
                        style={{
                          color: 'var(--color-muted-foreground)',
                          fontFamily: 'var(--font-dm-mono), monospace',
                        }}
                      >
                        #{order.id.slice(-8).toUpperCase()}
                      </span>
                      <span
                        className="text-[11px] px-2 py-0.5 rounded-full font-medium"
                        style={STATUS_PILL[order.status] ?? STATUS_PILL.PENDING_PAYMENT}
                      >
                        {STATUS_LABELS[order.status] ?? order.status}
                      </span>
                    </div>

                    {/* Amount + items */}
                    <p className="text-[13px]">
                      {order.items?.length} produto{order.items?.length !== 1 ? 's' : ''}{' '}
                      <span className="text-muted-foreground">·</span>{' '}
                      <span
                        className="font-bold"
                        style={{ color: 'var(--color-primary)', fontFamily: 'var(--font-dm-mono), monospace' }}
                      >
                        €{order.total.toFixed(2)}
                      </span>
                    </p>

                    {/* Meta */}
                    <div className="flex items-center gap-3">
                      {order.address && (
                        <p className="text-[11px] text-muted-foreground truncate max-w-[240px]">
                          {order.address}
                        </p>
                      )}
                      <p
                        className="text-[11px] text-muted-foreground flex-shrink-0"
                        style={{ fontFamily: 'var(--font-dm-mono), monospace' }}
                      >
                        {new Date(order.createdAt).toLocaleDateString('pt-PT', {
                          day: '2-digit',
                          month: 'short',
                          year: 'numeric',
                        })}
                      </p>
                    </div>
                  </div>

                  {/* Status updater */}
                  {NEXT_STATUS[order.status] && (
                    <div className="flex-shrink-0">
                      <Select
                        onValueChange={(status: string | null) =>
                          status && statusMutation.mutate({ id: order.id, status })
                        }
                      >
                        <SelectTrigger className="w-[158px] h-8 text-xs bg-muted border-border">
                          <SelectValue placeholder="Atualizar status..." />
                        </SelectTrigger>
                        <SelectContent>
                          {NEXT_STATUS[order.status].map((s: string) => (
                            <SelectItem key={s} value={s} className="text-xs">
                              {STATUS_LABELS[s] ?? s}
                            </SelectItem>
                          ))}
                        </SelectContent>
                      </Select>
                    </div>
                  )}
                </div>
              </div>
            ))}
          </div>
        )}
      </div>
    </div>
  );
}
