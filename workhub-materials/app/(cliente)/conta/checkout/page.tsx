'use client';

import { useState } from 'react';
import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import { getCart, createOrder } from '@/lib/api';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Separator } from '@/components/ui/separator';
import { toast } from 'sonner';
import { useRouter } from 'next/navigation';
import Image from 'next/image';
import Link from 'next/link';

export default function CheckoutPage() {
  const router = useRouter();
  const qc = useQueryClient();
  const { data: cart, isLoading } = useQuery({ queryKey: ['cart'], queryFn: getCart });

  const [address, setAddress] = useState('');
  const [notes, setNotes] = useState('');

  const supplierId = cart?.items?.[0]?.material?.supplier?.id;

  const orderMutation = useMutation({
    mutationFn: () => createOrder({ supplierId, address, notes }),
    onSuccess: (data: any) => {
      qc.invalidateQueries({ queryKey: ['cart'] });
      qc.invalidateQueries({ queryKey: ['my-orders'] });
      if (data.clientSecret) {
        router.push(`/conta/checkout/pagamento?secret=${encodeURIComponent(data.clientSecret)}&orderId=${data.order.id}`);
      } else {
        toast.success('Pedido criado!');
        router.push('/conta/pedidos');
      }
    },
    onError: (err: any) => toast.error(err?.response?.data?.message ?? 'Erro ao criar pedido'),
  });

  const itemCount = cart?.items?.reduce((s: number, i: any) => s + i.quantity, 0) ?? 0;
  const subtotal = cart?.items?.reduce((s: number, i: any) => s + i.unitPrice * i.quantity, 0) ?? 0;
  const commission = subtotal * 0.12;
  const total = subtotal + commission;

  if (isLoading) return <p className="text-muted-foreground p-4">Carregando...</p>;

  if (itemCount === 0) {
    return (
      <div className="max-w-xl mx-auto py-16 text-center space-y-4">
        <p className="text-muted-foreground">Seu carrinho está vazio.</p>
        <Button asChild>
          <Link href="/produtos">Ver produtos</Link>
        </Button>
      </div>
    );
  }

  return (
    <div className="max-w-2xl mx-auto py-8 px-4 space-y-6">
      <h1 className="text-2xl font-bold">Finalizar compra</h1>

      <div className="space-y-3">
        {cart?.items?.map((item: any) => (
          <div key={item.id} className="flex gap-3 items-center">
            <div className="relative h-12 w-12 flex-shrink-0 rounded-md overflow-hidden bg-muted">
              {item.material.images?.[0] && (
                <Image src={item.material.images[0]} alt={item.material.name} fill className="object-cover" sizes="48px" />
              )}
            </div>
            <div className="flex-1 min-w-0">
              <p className="text-sm font-medium line-clamp-1">{item.material.name}</p>
              <p className="text-xs text-muted-foreground">{item.material.supplier.companyName} · x{item.quantity}</p>
            </div>
            <p className="text-sm font-medium">€{(item.unitPrice * item.quantity).toFixed(2)}</p>
          </div>
        ))}
      </div>

      <Separator />

      <Card>
        <CardHeader>
          <CardTitle className="text-base">Endereço de entrega</CardTitle>
        </CardHeader>
        <CardContent className="space-y-3">
          <Input
            placeholder="Rua, número, código postal, cidade"
            value={address}
            onChange={e => setAddress(e.target.value)}
          />
          <Input
            placeholder="Notas para o fornecedor (opcional)"
            value={notes}
            onChange={e => setNotes(e.target.value)}
          />
        </CardContent>
      </Card>

      <Card>
        <CardContent className="pt-4 space-y-2">
          <div className="flex justify-between text-sm">
            <span className="text-muted-foreground">Subtotal</span>
            <span>€{subtotal.toFixed(2)}</span>
          </div>
          <div className="flex justify-between text-sm">
            <span className="text-muted-foreground">Taxa de serviço (12%)</span>
            <span>€{commission.toFixed(2)}</span>
          </div>
          <Separator />
          <div className="flex justify-between font-bold">
            <span>Total</span>
            <span>€{total.toFixed(2)}</span>
          </div>
        </CardContent>
      </Card>

      <Button
        className="w-full"
        size="lg"
        onClick={() => orderMutation.mutate()}
        disabled={orderMutation.isPending || !address.trim()}
      >
        {orderMutation.isPending ? 'Processando...' : 'Confirmar e pagar'}
      </Button>
    </div>
  );
}
