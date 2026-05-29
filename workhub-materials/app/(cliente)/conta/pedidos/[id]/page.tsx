'use client';

import { use, Suspense } from 'react';
import { useQuery } from '@tanstack/react-query';
import { getOrder } from '@/lib/api';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Separator } from '@/components/ui/separator';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import {
  ArrowLeft,
  Package,
  MapPin,
  Storefront,
  CheckCircle,
  Circle,
  Clock,
  Truck,
  Checks,
  XCircle,
} from '@phosphor-icons/react/dist/ssr';
import Image from 'next/image';
import Link from 'next/link';
import { useSearchParams } from 'next/navigation';

const STATUS_COLORS: Record<string, 'default' | 'secondary' | 'destructive' | 'outline'> = {
  PENDING_PAYMENT: 'outline',
  PAID: 'default',
  CONFIRMED: 'default',
  PREPARING: 'default',
  DISPATCHED: 'default',
  DELIVERED: 'secondary',
  CANCELLED: 'destructive',
  REFUNDED: 'secondary',
};

const STATUS_LABELS: Record<string, string> = {
  PENDING_PAYMENT: 'Aguardando pagamento',
  PAID: 'Pago',
  CONFIRMED: 'Confirmado',
  PREPARING: 'Em preparação',
  DISPATCHED: 'A caminho',
  DELIVERED: 'Entregue',
  CANCELLED: 'Cancelado',
  REFUNDED: 'Reembolsado',
};

const TIMELINE_STEPS = [
  { key: 'PENDING_PAYMENT', label: 'Pedido criado', icon: Clock },
  { key: 'PAID', label: 'Pagamento confirmado', icon: CheckCircle },
  { key: 'CONFIRMED', label: 'Confirmado pelo fornecedor', icon: Storefront },
  { key: 'PREPARING', label: 'Em preparação', icon: Package },
  { key: 'DISPATCHED', label: 'Despachado', icon: Truck },
  { key: 'DELIVERED', label: 'Entregue', icon: Checks },
];

const STEP_ORDER = TIMELINE_STEPS.map(s => s.key);

function PaidBanner() {
  const params = useSearchParams();
  if (params.get('paid') !== '1') return null;
  return (
    <div className="bg-green-50 dark:bg-green-950/30 border border-green-200 dark:border-green-800 rounded-lg px-4 py-3 flex items-center gap-3">
      <CheckCircle weight="duotone" className="h-5 w-5 text-green-600 flex-shrink-0" />
      <p className="text-sm text-green-700 dark:text-green-400 font-medium">
        Pagamento realizado com sucesso! O fornecedor receberá uma notificação.
      </p>
    </div>
  );
}

function OrderDetailContent({ id }: { id: string }) {
  const { data: order, isLoading, isError } = useQuery({
    queryKey: ['order', id],
    queryFn: () => getOrder(id),
  });

  if (isLoading) {
    return <p className="text-muted-foreground text-center py-16">Carregando pedido...</p>;
  }

  if (isError || !order) {
    return (
      <div className="text-center py-16 space-y-4">
        <p className="text-muted-foreground">Pedido não encontrado.</p>
        <Button asChild variant="outline">
          <Link href="/conta/pedidos">Voltar aos pedidos</Link>
        </Button>
      </div>
    );
  }

  const currentIdx = STEP_ORDER.indexOf(order.status);
  const isCancelled = order.status === 'CANCELLED' || order.status === 'REFUNDED';

  return (
    <div className="max-w-2xl mx-auto space-y-6">
      <Suspense fallback={null}>
        <PaidBanner />
      </Suspense>

      {/* Header */}
      <div className="flex items-center gap-3">
        <Button variant="ghost" size="icon" asChild>
          <Link href="/conta/pedidos">
            <ArrowLeft className="h-4 w-4" />
          </Link>
        </Button>
        <div className="flex-1 min-w-0">
          <div className="flex items-center gap-2 flex-wrap">
            <span className="font-mono text-sm text-muted-foreground">
              #{order.id.slice(-8).toUpperCase()}
            </span>
            <Badge variant={STATUS_COLORS[order.status] ?? 'outline'}>
              {STATUS_LABELS[order.status] ?? order.status}
            </Badge>
          </div>
          <p className="text-xs text-muted-foreground mt-0.5">
            {new Date(order.createdAt).toLocaleDateString('pt-PT', {
              year: 'numeric', month: 'long', day: 'numeric',
            })}
          </p>
        </div>
      </div>

      {/* Timeline */}
      {!isCancelled && (
        <Card>
          <CardHeader>
            <CardTitle className="text-base">Estado do pedido</CardTitle>
          </CardHeader>
          <CardContent>
            <div className="flex flex-col gap-0">
              {TIMELINE_STEPS.map((step, idx) => {
                const done = currentIdx >= idx;
                const active = currentIdx === idx;
                const Icon = step.icon;
                return (
                  <div key={step.key} className="flex items-start gap-3">
                    <div className="flex flex-col items-center">
                      <div
                        className={`rounded-full p-1 ${
                          done
                            ? 'bg-primary text-primary-foreground'
                            : 'bg-muted text-muted-foreground'
                        }`}
                      >
                        <Icon className="h-3.5 w-3.5" />
                      </div>
                      {idx < TIMELINE_STEPS.length - 1 && (
                        <div
                          className={`w-0.5 h-6 ${done && currentIdx > idx ? 'bg-primary' : 'bg-muted'}`}
                        />
                      )}
                    </div>
                    <p
                      className={`text-sm pt-0.5 pb-5 ${
                        active
                          ? 'font-semibold text-foreground'
                          : done
                          ? 'text-foreground'
                          : 'text-muted-foreground'
                      }`}
                    >
                      {step.label}
                    </p>
                  </div>
                );
              })}
            </div>
          </CardContent>
        </Card>
      )}

      {isCancelled && (
        <Card className="border-destructive/30">
          <CardContent className="p-4 flex items-center gap-3">
            <XCircle weight="duotone" className="h-5 w-5 text-destructive flex-shrink-0" />
            <div>
              <p className="font-medium text-destructive text-sm">
                {order.status === 'REFUNDED' ? 'Pedido reembolsado' : 'Pedido cancelado'}
              </p>
              <p className="text-xs text-muted-foreground mt-0.5">
                {order.status === 'REFUNDED'
                  ? 'O valor foi devolvido ao seu método de pagamento.'
                  : 'Este pedido foi cancelado.'}
              </p>
            </div>
          </CardContent>
        </Card>
      )}

      {/* Supplier */}
      <Card>
        <CardContent className="p-4 flex items-center gap-3">
          <Storefront weight="duotone" className="h-5 w-5 text-muted-foreground flex-shrink-0" />
          <div>
            <p className="text-xs text-muted-foreground">Fornecedor</p>
            <p className="font-medium text-sm">{order.supplier.companyName}</p>
          </div>
        </CardContent>
      </Card>

      {/* Items */}
      <Card>
        <CardHeader>
          <CardTitle className="text-base">Produtos</CardTitle>
        </CardHeader>
        <CardContent className="space-y-4">
          {order.items?.map((item: any) => (
            <div key={item.id} className="flex gap-3 items-center">
              <div className="relative h-14 w-14 flex-shrink-0 rounded-md overflow-hidden bg-muted">
                {item.material?.images?.[0] && (
                  <Image
                    src={item.material.images[0]}
                    alt={item.name}
                    fill
                    className="object-cover"
                    sizes="56px"
                  />
                )}
              </div>
              <div className="flex-1 min-w-0">
                <p className="text-sm font-medium line-clamp-2">{item.name}</p>
                <p className="text-xs text-muted-foreground">
                  x{item.quantity} · €{item.unitPrice.toFixed(2)} cada
                </p>
              </div>
              <p className="text-sm font-semibold">€{item.total.toFixed(2)}</p>
            </div>
          ))}
        </CardContent>
      </Card>

      {/* Delivery address */}
      {order.address && (
        <Card>
          <CardContent className="p-4 flex items-start gap-3">
            <MapPin className="h-5 w-5 text-muted-foreground flex-shrink-0 mt-0.5" />
            <div>
              <p className="text-xs text-muted-foreground">Endereço de entrega</p>
              <p className="text-sm font-medium">{order.address}</p>
              {order.addressDetail && (
                <p className="text-xs text-muted-foreground">{order.addressDetail}</p>
              )}
              {order.notes && (
                <p className="text-xs text-muted-foreground mt-1">Nota: {order.notes}</p>
              )}
            </div>
          </CardContent>
        </Card>
      )}

      {/* Financial summary */}
      <Card>
        <CardContent className="pt-4 space-y-2">
          <div className="flex justify-between text-sm">
            <span className="text-muted-foreground">Subtotal</span>
            <span>€{order.subtotal.toFixed(2)}</span>
          </div>
          <div className="flex justify-between text-sm">
            <span className="text-muted-foreground">Taxa de serviço</span>
            <span>€{order.commissionAmt.toFixed(2)}</span>
          </div>
          {order.deliveryFee > 0 && (
            <div className="flex justify-between text-sm">
              <span className="text-muted-foreground">Entrega</span>
              <span>€{order.deliveryFee.toFixed(2)}</span>
            </div>
          )}
          <Separator />
          <div className="flex justify-between font-bold">
            <span>Total</span>
            <span>€{order.total.toFixed(2)}</span>
          </div>
        </CardContent>
      </Card>
    </div>
  );
}

export default function OrderDetailPage({
  params,
}: {
  params: Promise<{ id: string }>;
}) {
  const { id } = use(params);
  return (
    <Suspense fallback={<p className="text-muted-foreground text-center py-16">Carregando...</p>}>
      <OrderDetailContent id={id} />
    </Suspense>
  );
}
