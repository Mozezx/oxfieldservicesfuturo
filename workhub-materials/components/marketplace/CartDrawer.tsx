'use client';

import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import { ShoppingCart, X, Minus, Plus, Trash } from '@phosphor-icons/react';
import { Sheet, SheetContent, SheetHeader, SheetTitle, SheetTrigger } from '@/components/ui/sheet';
import { Button } from '@/components/ui/button';
import { Badge } from '@/components/ui/badge';
import { Separator } from '@/components/ui/separator';
import { getCart, updateCartItem, removeCartItem } from '@/lib/api';
import Image from 'next/image';
import Link from 'next/link';

export function CartDrawer() {
  const qc = useQueryClient();
  const hasToken = typeof window !== 'undefined' && !!localStorage.getItem('wh_token');
  const { data: cart } = useQuery({ queryKey: ['cart'], queryFn: getCart, enabled: hasToken });

  const updateMutation = useMutation({
    mutationFn: ({ id, quantity }: { id: string; quantity: number }) =>
      updateCartItem(id, quantity),
    onSuccess: () => qc.invalidateQueries({ queryKey: ['cart'] }),
  });

  const removeMutation = useMutation({
    mutationFn: (id: string) => removeCartItem(id),
    onSuccess: () => qc.invalidateQueries({ queryKey: ['cart'] }),
  });

  const itemCount = cart?.items?.reduce((s: number, i: any) => s + i.quantity, 0) ?? 0;
  const subtotal = cart?.items?.reduce((s: number, i: any) => s + i.unitPrice * i.quantity, 0) ?? 0;

  return (
    <Sheet>
      <SheetTrigger className="relative inline-flex h-9 w-9 items-center justify-center rounded-lg border border-border bg-background hover:bg-muted">
        <ShoppingCart weight="regular" className="h-5 w-5" />
        {itemCount > 0 && (
          <span className="absolute -top-2 -right-2 h-5 w-5 rounded-full bg-primary text-primary-foreground text-xs flex items-center justify-center font-medium">
            {itemCount}
          </span>
        )}
      </SheetTrigger>

      <SheetContent className="flex flex-col w-full sm:max-w-lg">
        <SheetHeader>
          <SheetTitle>Carrinho ({itemCount} itens)</SheetTitle>
        </SheetHeader>

        {itemCount === 0 ? (
          <div className="flex-1 flex items-center justify-center text-muted-foreground">
            Carrinho vazio
          </div>
        ) : (
          <>
            <div className="flex-1 overflow-y-auto space-y-4 py-4">
              {cart?.items?.map((item: any) => (
                <div key={item.id} className="flex gap-3">
                  <div className="relative h-16 w-16 flex-shrink-0 rounded-md overflow-hidden bg-muted">
                    {item.material.images?.[0] && (
                      <Image src={item.material.images[0]} alt={item.material.name} fill className="object-cover" />
                    )}
                  </div>
                  <div className="flex-1 min-w-0">
                    <p className="text-sm font-medium line-clamp-2">{item.material.name}</p>
                    <p className="text-xs text-muted-foreground">{item.material.supplier.companyName}</p>
                    <p className="text-sm font-bold mt-1">€{(item.unitPrice * item.quantity).toFixed(2)}</p>
                  </div>
                  <div className="flex flex-col items-end gap-2">
                    <Button
                      variant="ghost"
                      size="icon"
                      className="h-6 w-6"
                      onClick={() => removeMutation.mutate(item.id)}
                    >
                      <Trash weight="duotone" className="h-3 w-3" />
                    </Button>
                    <div className="flex items-center gap-1">
                      <Button
                        variant="outline"
                        size="icon"
                        className="h-7 w-7"
                        onClick={() => updateMutation.mutate({ id: item.id, quantity: item.quantity - 1 })}
                        disabled={item.quantity <= 1}
                      >
                        <Minus weight="bold" className="h-3 w-3" />
                      </Button>
                      <span className="text-sm w-6 text-center">{item.quantity}</span>
                      <Button
                        variant="outline"
                        size="icon"
                        className="h-7 w-7"
                        onClick={() => updateMutation.mutate({ id: item.id, quantity: item.quantity + 1 })}
                        disabled={item.quantity >= item.material.stock}
                      >
                        <Plus weight="bold" className="h-3 w-3" />
                      </Button>
                    </div>
                  </div>
                </div>
              ))}
            </div>

            <div className="border-t pt-4 space-y-3">
              <div className="flex justify-between text-sm">
                <span>Subtotal</span>
                <span className="font-medium">€{subtotal.toFixed(2)}</span>
              </div>
              <Separator />
              <Button className="w-full" asChild>
                <Link href="/conta/checkout">Finalizar compra</Link>
              </Button>
            </div>
          </>
        )}
      </SheetContent>
    </Sheet>
  );
}
