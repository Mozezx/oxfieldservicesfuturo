'use client';

import { useState } from 'react';
import { useMutation, useQueryClient } from '@tanstack/react-query';
import { ShoppingCart, Minus, Plus } from '@phosphor-icons/react';
import { addCartItem } from '@/lib/api';
import { toast } from 'sonner';

interface AddToCartButtonProps {
  product: { id: string; stock: number; name: string };
}

export function AddToCartButton({ product }: AddToCartButtonProps) {
  const [quantity, setQuantity] = useState(1);
  const qc = useQueryClient();

  const mutation = useMutation({
    mutationFn: () => addCartItem({ materialId: product.id, quantity }),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['cart'] });
      toast.success(`${product.name} adicionado ao carrinho`);
    },
    onError: (err: any) => toast.error(err?.response?.data?.message ?? 'Erro ao adicionar'),
  });

  return (
    <div className="space-y-3">
      {/* Quantity */}
      <div className="flex items-center gap-3">
        <span
          className="text-muted-foreground"
          style={{ fontFamily: 'var(--font-dm-mono)', fontSize: '0.65rem', letterSpacing: '0.1em', textTransform: 'uppercase' }}
        >
          Quantidade:
        </span>
        <div
          className="flex items-center bg-muted border border-border overflow-hidden"
          style={{ borderRadius: 'var(--radius-sm)' }}
        >
          <button
            className="h-10 w-10 flex items-center justify-center text-muted-foreground hover:text-foreground hover:bg-foreground/5 disabled:opacity-30 transition-colors"
            onClick={() => setQuantity(q => Math.max(1, q - 1))}
            disabled={quantity <= 1}
          >
            <Minus weight="bold" className="h-3 w-3" />
          </button>
          <span
            className="w-10 text-center text-foreground"
            style={{ fontFamily: 'var(--font-dm-mono)', fontSize: '0.85rem', fontWeight: 500 }}
          >
            {quantity}
          </span>
          <button
            className="h-10 w-10 flex items-center justify-center text-muted-foreground hover:text-foreground hover:bg-foreground/5 disabled:opacity-30 transition-colors"
            onClick={() => setQuantity(q => Math.min(product.stock, q + 1))}
            disabled={quantity >= product.stock}
          >
            <Plus weight="bold" className="h-3 w-3" />
          </button>
        </div>
      </div>

      {/* CTA */}
      <button
        className="w-full h-13 flex items-center justify-center gap-2.5 transition-all duration-200 active:scale-[0.98]"
        style={{
          height: '52px',
          borderRadius: 'var(--radius-md)',
          background: product.stock === 0 ? 'var(--color-muted)' : mutation.isPending ? 'oklch(0.62 0.118 209)' : 'var(--color-primary)',
          color: product.stock === 0 ? 'var(--color-muted-foreground)' : '#ffffff',
          cursor: product.stock === 0 ? 'not-allowed' : mutation.isPending ? 'wait' : 'pointer',
          fontFamily: 'var(--font-barlow-condensed)',
          fontWeight: 700,
          fontSize: '0.88rem',
          letterSpacing: '0.12em',
          textTransform: 'uppercase',
          boxShadow: product.stock === 0 ? 'none' : '0 4px 20px rgba(20,184,200,0.28)',
        }}
        disabled={product.stock === 0 || mutation.isPending}
        onClick={() => mutation.mutate()}
      >
        <ShoppingCart weight="fill" className="h-4.5 w-4.5" style={{ height: '18px', width: '18px' }} />
        {mutation.isPending ? 'A adicionar...' : product.stock === 0 ? 'Esgotado' : 'Adicionar ao carrinho'}
      </button>
    </div>
  );
}
