'use client';

import { useQuery } from '@tanstack/react-query';
import { getMyOrders } from '@/lib/api';
import { Card, CardContent } from '@/components/ui/card';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import Link from 'next/link';
import { Package } from '@phosphor-icons/react';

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

export default function MeusPedidosPage() {
  const { data, isLoading } = useQuery({ queryKey: ['my-orders'], queryFn: () => getMyOrders() });

  if (isLoading) return <p className="text-muted-foreground">Carregando pedidos...</p>;

  const orders = data?.items ?? [];

  return (
    <div className="max-w-2xl mx-auto space-y-4">
      <h1 className="text-2xl font-bold">Meus pedidos</h1>

      {orders.length === 0 && (
        <div className="py-16 text-center space-y-4">
          <Package weight="duotone" className="h-12 w-12 mx-auto text-muted-foreground" />
          <p className="text-muted-foreground">Você ainda não fez nenhum pedido.</p>
          <Button asChild>
            <Link href="/produtos">Ver catálogo</Link>
          </Button>
        </div>
      )}

      {orders.map((order: any) => (
        <Link key={order.id} href={`/conta/pedidos/${order.id}`} className="block hover:opacity-90 transition-opacity">
          <Card>
            <CardContent className="p-4 space-y-3">
              <div className="flex items-start justify-between">
                <div>
                  <div className="flex items-center gap-2">
                    <span className="font-mono text-xs text-muted-foreground">
                      #{order.id.slice(-8).toUpperCase()}
                    </span>
                    <Badge variant={STATUS_COLORS[order.status] ?? 'outline'}>
                      {STATUS_LABELS[order.status] ?? order.status}
                    </Badge>
                  </div>
                  <p className="text-sm mt-1">{order.supplier.companyName}</p>
                  <p className="text-xs text-muted-foreground">
                    {new Date(order.createdAt).toLocaleDateString('pt-PT')}
                  </p>
                </div>
                <div className="text-right">
                  <p className="font-bold">€{order.total.toFixed(2)}</p>
                  <p className="text-xs text-muted-foreground">{order.items?.length} produto(s)</p>
                </div>
              </div>
            </CardContent>
          </Card>
        </Link>
      ))}
    </div>
  );
}
