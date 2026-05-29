'use client';

import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import { getCart, updateCartItem, removeCartItem, clearCart } from '@/lib/api';
import { Button } from '@/components/ui/button';
import { Minus, Plus, Trash, ShoppingBag } from '@phosphor-icons/react';
import Image from 'next/image';
import Link from 'next/link';
import { toast } from 'sonner';
import { Separator } from '@/components/ui/separator';

export default function CarrinhoPage() {
  const qc = useQueryClient();
  const { data: cart, isLoading } = useQuery({ queryKey: ['cart'], queryFn: getCart });

  const updateMutation = useMutation({
    mutationFn: ({ id, quantity }: { id: string; quantity: number }) => updateCartItem(id, quantity),
    onSuccess: () => qc.invalidateQueries({ queryKey: ['cart'] }),
    onError: (err: any) => toast.error(err?.response?.data?.message ?? 'Erro'),
  });

  const removeMutation = useMutation({
    mutationFn: (id: string) => removeCartItem(id),
    onSuccess: () => qc.invalidateQueries({ queryKey: ['cart'] }),
  });

  const clearMutation = useMutation({
    mutationFn: clearCart,
    onSuccess: () => qc.invalidateQueries({ queryKey: ['cart'] }),
  });

  if (isLoading) return <div className="py-16 text-center text-muted-foreground">Carregando carrinho...</div>;

  const items = cart?.items ?? [];
  const subtotal = items.reduce((s: number, i: any) => s + i.unitPrice * i.quantity, 0);

  if (items.length === 0) {
    return (
      <div className="py-16 text-center space-y-4">
        <ShoppingBag weight="duotone" className="h-12 w-12 mx-auto text-muted-foreground" />
        <p className="text-muted-foreground">Seu carrinho está vazio.</p>
        <Button asChild>
          <Link href="/produtos">Ver catálogo</Link>
        </Button>
      </div>
    );
  }

  return (
    <div className="max-w-2xl mx-auto space-y-6">
      <div className="flex items-center justify-between">
        <h1 className="text-2xl font-bold">Carrinho ({items.length} itens)</h1>
        <Button variant="ghost" size="sm" onClick={() => clearMutation.mutate()} className="text-destructive">
          Limpar tudo
        </Button>
      </div>

      <div className="space-y-4">
        {items.map((item: any) => (
          <div key={item.id} className="flex gap-4 p-4 border rounded-lg">
            <div className="relative h-20 w-20 flex-shrink-0 rounded-md overflow-hidden bg-muted">
              {item.material.images?.[0] && (
                <Image src={item.material.images[0]} alt={item.material.name} fill className="object-cover" sizes="80px" />
              )}
            </div>
            <div className="flex-1 min-w-0">
              <Link href={`/produtos/${item.material.id}`} className="font-medium text-sm hover:underline line-clamp-2">
                {item.material.name}
              </Link>
              <p className="text-xs text-muted-foreground mt-1">{item.material.supplier.companyName}</p>
              <div className="flex items-center justify-between mt-2">
                <div className="flex items-center gap-2">
                  <Button
                    variant="outline" size="icon" className="h-7 w-7"
                    onClick={() => updateMutation.mutate({ id: item.id, quantity: item.quantity - 1 })}
                    disabled={item.quantity <= 1}
                  >
                    <Minus weight="bold" className="h-3 w-3" />
                  </Button>
                  <span className="text-sm w-6 text-center">{item.quantity}</span>
                  <Button
                    variant="outline" size="icon" className="h-7 w-7"
                    onClick={() => updateMutation.mutate({ id: item.id, quantity: item.quantity + 1 })}
                    disabled={item.quantity >= item.material.stock}
                  >
                    <Plus weight="bold" className="h-3 w-3" />
                  </Button>
                </div>
                <div className="flex items-center gap-3">
                  <span className="font-bold">€{(item.unitPrice * item.quantity).toFixed(2)}</span>
                  <Button variant="ghost" size="icon" className="h-7 w-7 text-destructive" onClick={() => removeMutation.mutate(item.id)}>
                    <Trash weight="duotone" className="h-4 w-4" />
                  </Button>
                </div>
              </div>
            </div>
          </div>
        ))}
      </div>

      <Separator />

      <div className="space-y-2">
        <div className="flex justify-between text-sm">
          <span>Subtotal</span>
          <span>€{subtotal.toFixed(2)}</span>
        </div>
        <div className="flex justify-between text-sm text-muted-foreground">
          <span>Entrega</span>
          <span>Calculada no checkout</span>
        </div>
      </div>

      <Button size="lg" className="w-full" asChild>
        <Link href="/conta/checkout">Finalizar compra</Link>
      </Button>
    </div>
  );
}
