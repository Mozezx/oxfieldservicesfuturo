'use client';

import { useState } from 'react';
import { useParams } from 'next/navigation';
import { useQuery } from '@tanstack/react-query';
import Image from 'next/image';
import Link from 'next/link';
import {
  ArrowLeft,
  CaretRight,
  Star,
  Truck,
  ShieldCheck,
  ArrowCounterClockwise,
  Package,
  Storefront,
  SealPercent,
} from '@phosphor-icons/react';
import { AddToCartButton } from './AddToCartButton';
import { MOCK_PRODUCTS } from '@/lib/mock-products';

async function fetchProduct(id: string) {
  const res = await fetch(
    `${process.env.NEXT_PUBLIC_API_URL ?? 'http://localhost:3000'}/workhub/materials/${id}`,
    { cache: 'no-store' },
  );
  if (!res.ok) return null;
  return res.json();
}

export default function ProductPage() {
  const { id } = useParams() as { id: string };
  const [activeImg, setActiveImg] = useState(0);
  const [activeTab, setActiveTab] = useState<'descricao' | 'specs'>('descricao');

  const { data: apiProduct, isLoading } = useQuery({
    queryKey: ['material', id],
    queryFn: () => fetchProduct(id),
    retry: false,
  });

  const mockProduct = MOCK_PRODUCTS.find(p => p.id === id);
  const product = apiProduct ?? mockProduct;

  if (isLoading) {
    return (
      <div className="min-h-screen">
        <div className="max-w-[1200px] mx-auto px-6 py-10">
          <div className="grid md:grid-cols-[1fr_440px] gap-10 animate-pulse">
            <div className="space-y-3">
              <div className="aspect-[4/3] rounded-2xl bg-muted" />
              <div className="flex gap-2">
                {[0,1,2].map(i => <div key={i} className="h-16 w-16 rounded-xl bg-muted" />)}
              </div>
            </div>
            <div className="space-y-4 pt-2">
              <div className="h-3 bg-muted rounded w-1/4" />
              <div className="h-8 bg-muted rounded w-3/4" />
              <div className="h-10 bg-muted rounded w-1/3" />
            </div>
          </div>
        </div>
      </div>
    );
  }

  if (!product) {
    return (
      <div className="min-h-screen flex items-center justify-center">
        <div className="text-center space-y-4">
          <p
            className="text-foreground"
            style={{ fontFamily: 'var(--font-barlow-condensed)', fontWeight: 900, fontStyle: 'italic', fontSize: '5rem', letterSpacing: '-0.03em' }}
          >
            404
          </p>
          <p className="text-muted-foreground text-sm">Produto não encontrado.</p>
          <Link
            href="/produtos"
            className="inline-flex items-center gap-2 text-primary hover:underline text-sm"
          >
            <ArrowLeft className="h-4 w-4" /> Ver todos os produtos
          </Link>
        </div>
      </div>
    );
  }

  const images: string[] = product.images ?? [];
  const hasDiscount = product.priceOld && product.priceOld > product.price;
  const discountPct = hasDiscount
    ? Math.round(((product.priceOld - product.price) / product.priceOld) * 100)
    : 0;
  const specs = product.specs ? Object.entries(product.specs as Record<string, unknown>) : [];

  return (
    <div className="min-h-screen">

      {/* Breadcrumb */}
      <div className="border-b border-border bg-background">
        <div className="max-w-[1200px] mx-auto px-6 py-2.5 flex items-center gap-1.5 overflow-x-auto whitespace-nowrap">
          <Link
            href="/"
            className="text-muted-foreground hover:text-primary transition-colors"
            style={{ fontFamily: 'var(--font-dm-mono)', fontSize: '0.65rem', letterSpacing: '0.06em' }}
          >
            Início
          </Link>
          <CaretRight weight="bold" className="h-2.5 w-2.5 flex-shrink-0 text-muted-foreground/40" />
          <Link
            href="/produtos"
            className="text-muted-foreground hover:text-primary transition-colors"
            style={{ fontFamily: 'var(--font-dm-mono)', fontSize: '0.65rem', letterSpacing: '0.06em' }}
          >
            Produtos
          </Link>
          {product.category && (
            <>
              <CaretRight weight="bold" className="h-2.5 w-2.5 flex-shrink-0 text-muted-foreground/40" />
              <Link
                href={`/categoria/${product.category.slug ?? ''}`}
                className="text-muted-foreground hover:text-primary transition-colors"
                style={{ fontFamily: 'var(--font-dm-mono)', fontSize: '0.65rem', letterSpacing: '0.06em' }}
              >
                {product.category.name}
              </Link>
            </>
          )}
          <CaretRight weight="bold" className="h-2.5 w-2.5 flex-shrink-0 text-muted-foreground/40" />
          <span
            className="text-foreground truncate max-w-[220px]"
            style={{ fontFamily: 'var(--font-dm-mono)', fontSize: '0.65rem', letterSpacing: '0.06em' }}
          >
            {product.name}
          </span>
        </div>
      </div>

      <div className="max-w-[1200px] mx-auto px-6 py-8">
        <div className="grid md:grid-cols-[1fr_440px] gap-10">

          {/* ── GALERIA ─────────────────────────────────────── */}
          <div className="space-y-3">
            <div
              className="relative aspect-[16/9] overflow-hidden border border-border bg-muted"
              style={{ borderRadius: 'var(--radius-lg)' }}
            >
              {images[activeImg] ? (
                <Image
                  src={images[activeImg]}
                  alt={product.name}
                  fill
                  className="object-cover"
                  sizes="(max-width: 768px) 100vw, 55vw"
                  priority
                />
              ) : (
                <div className="w-full h-full flex items-center justify-center">
                  <Package className="h-16 w-16 text-muted-foreground/20" />
                </div>
              )}

              {hasDiscount && (
                <span
                  className="absolute top-4 left-4 bg-destructive text-white flex items-center gap-1 px-3 py-1.5"
                  style={{
                    borderRadius: 'var(--radius-sm)',
                    fontFamily: 'var(--font-dm-mono)',
                    fontSize: '0.7rem',
                    fontWeight: 500,
                    letterSpacing: '0.06em',
                  }}
                >
                  <SealPercent weight="fill" className="h-3.5 w-3.5" />
                  -{discountPct}%
                </span>
              )}
            </div>

            {images.length > 1 && (
              <div className="flex gap-2 overflow-x-auto pb-1">
                {images.map((img, i) => (
                  <button
                    key={i}
                    onClick={() => setActiveImg(i)}
                    className="relative h-16 w-16 flex-shrink-0 overflow-hidden border-2 bg-muted transition-all duration-150"
                    style={{
                      borderRadius: 'var(--radius-sm)',
                      borderColor: activeImg === i ? 'var(--color-primary)' : 'var(--color-border)',
                    }}
                  >
                    <Image src={img} alt={`${product.name} ${i + 1}`} fill className="object-cover" sizes="64px" />
                  </button>
                ))}
              </div>
            )}
          </div>

          {/* ── INFO ────────────────────────────────────────── */}
          <div className="space-y-5 pt-1">

            {/* Brand + category */}
            <div className="flex items-center gap-2 flex-wrap">
              {product.brand && (
                <span
                  className="text-primary"
                  style={{ fontFamily: 'var(--font-dm-mono)', fontSize: '0.65rem', fontWeight: 500, letterSpacing: '0.18em', textTransform: 'uppercase' }}
                >
                  {product.brand}
                </span>
              )}
              {product.brand && product.category && (
                <span className="text-muted-foreground/40">·</span>
              )}
              {product.category && (
                <Link
                  href={`/categoria/${product.category.slug ?? ''}`}
                  className="text-muted-foreground hover:text-primary transition-colors"
                  style={{ fontFamily: 'var(--font-dm-mono)', fontSize: '0.65rem', letterSpacing: '0.06em' }}
                >
                  {product.category.name}
                </Link>
              )}
            </div>

            {/* Title */}
            <h1
              className="text-foreground leading-tight"
              style={{ fontFamily: 'var(--font-barlow-condensed)', fontWeight: 900, fontSize: 'clamp(1.6rem, 3vw, 2.2rem)', letterSpacing: '-0.02em', textTransform: 'uppercase' }}
            >
              {product.name}
            </h1>

            {/* Rating */}
            <div className="flex items-center gap-2">
              <div className="flex">
                {[1,2,3,4,5].map(s => (
                  <Star
                    key={s}
                    weight={s <= 4 ? 'fill' : 'regular'}
                    className="h-3.5 w-3.5"
                    style={{ color: s <= 4 ? 'var(--color-warning)' : 'var(--color-muted-foreground)' }}
                  />
                ))}
              </div>
              <span
                className="text-muted-foreground"
                style={{ fontFamily: 'var(--font-dm-mono)', fontSize: '0.62rem', letterSpacing: '0.06em' }}
              >
                4.0 · 12 avaliações
              </span>
            </div>

            {/* Price block */}
            <div className="border border-border bg-card p-5 space-y-2" style={{ borderRadius: 'var(--radius-lg)' }}>
              <div className="flex items-end gap-2">
                <span
                  className="text-primary"
                  style={{ fontFamily: 'var(--font-dm-mono)', fontSize: '2.6rem', fontWeight: 500, letterSpacing: '-0.04em', lineHeight: 1 }}
                >
                  €{product.price.toFixed(2)}
                </span>
                <span
                  className="text-muted-foreground mb-1"
                  style={{ fontFamily: 'var(--font-dm-mono)', fontSize: '0.65rem', letterSpacing: '0.05em' }}
                >
                  /{product.unit}
                </span>
              </div>
              {hasDiscount && (
                <div className="flex items-center gap-2.5">
                  <span
                    className="text-muted-foreground line-through"
                    style={{ fontFamily: 'var(--font-dm-mono)', fontSize: '0.75rem', letterSpacing: '-0.01em' }}
                  >
                    €{product.priceOld.toFixed(2)}
                  </span>
                  <span
                    className="text-success border border-success/30 px-2 py-0.5 bg-success/8"
                    style={{
                      fontFamily: 'var(--font-dm-mono)',
                      fontSize: '0.6rem',
                      letterSpacing: '0.08em',
                      borderRadius: 'var(--radius-sm)',
                    }}
                  >
                    Poupa €{(product.priceOld - product.price).toFixed(2)}
                  </span>
                </div>
              )}
            </div>

            {/* Stock status */}
            <div>
              {product.stock === 0 ? (
                <span className="inline-flex items-center gap-2 text-destructive" style={{ fontFamily: 'var(--font-dm-mono)', fontSize: '0.65rem', letterSpacing: '0.08em' }}>
                  <span className="h-1.5 w-1.5 rounded-full bg-destructive" />
                  Esgotado
                </span>
              ) : product.stock <= 5 ? (
                <span className="inline-flex items-center gap-2 text-warning" style={{ fontFamily: 'var(--font-dm-mono)', fontSize: '0.65rem', letterSpacing: '0.08em' }}>
                  <span className="h-1.5 w-1.5 rounded-full bg-warning" />
                  Apenas {product.stock} em stock
                </span>
              ) : (
                <span className="inline-flex items-center gap-2 text-success" style={{ fontFamily: 'var(--font-dm-mono)', fontSize: '0.65rem', letterSpacing: '0.08em' }}>
                  <span className="h-1.5 w-1.5 rounded-full bg-success" />
                  Em stock ({product.stock} disponíveis)
                </span>
              )}
            </div>

            {/* Add to cart */}
            <AddToCartButton product={product} />

            {/* Trust grid */}
            <div className="grid grid-cols-2 gap-2 pt-1 border-t border-border">
              {[
                { Icon: Truck,                 text: 'Entrega em obra',   sub: 'Prazo por fornecedor' },
                { Icon: ShieldCheck,           text: 'Pagamento seguro',  sub: 'SSL · Stripe' },
                { Icon: ArrowCounterClockwise, text: 'Devoluções',        sub: '14 dias — sem questões' },
                { Icon: Package,               text: 'Embalagem cuidada', sub: 'Material protegido' },
              ].map(({ Icon, text, sub }) => (
                <div
                  key={text}
                  className="flex items-start gap-2.5 p-3 bg-card border border-border hover:border-foreground/10 transition-colors"
                  style={{ borderRadius: 'var(--radius-md)' }}
                >
                  <div className="h-7 w-7 flex items-center justify-center flex-shrink-0 mt-0.5 bg-muted" style={{ borderRadius: 'var(--radius-sm)' }}>
                    <Icon weight="duotone" className="h-3.5 w-3.5 text-primary" />
                  </div>
                  <div>
                    <p className="text-foreground text-xs font-semibold leading-none mb-1">{text}</p>
                    <p
                      className="text-muted-foreground"
                      style={{ fontFamily: 'var(--font-dm-mono)', fontSize: '0.58rem', letterSpacing: '0.04em' }}
                    >
                      {sub}
                    </p>
                  </div>
                </div>
              ))}
            </div>

            {/* Supplier + SKU */}
            <div
              className="flex items-center gap-2 border-t border-border pt-3 text-muted-foreground"
              style={{ fontFamily: 'var(--font-dm-mono)', fontSize: '0.62rem', letterSpacing: '0.06em' }}
            >
              <Storefront weight="duotone" className="h-3.5 w-3.5 text-primary" />
              {product.supplier && (
                <span>
                  Vendido por{' '}
                  <span className="text-foreground">{product.supplier.companyName}</span>
                </span>
              )}
              {product.sku && (
                <span className="ml-auto text-muted-foreground/60">Ref: {product.sku}</span>
              )}
            </div>
          </div>
        </div>

        {/* ── TABS: Descrição / Especificações ─────────────── */}
        {(product.description || specs.length > 0) && (
          <div className="mt-10 border border-border bg-card overflow-hidden" style={{ borderRadius: 'var(--radius-lg)' }}>
            {/* Tab bar */}
            <div className="flex border-b border-border">
              {[
                { key: 'descricao', label: 'Descrição' },
                ...(specs.length > 0 ? [{ key: 'specs', label: 'Especificações técnicas' }] : []),
              ].map(tab => (
                <button
                  key={tab.key}
                  onClick={() => setActiveTab(tab.key as 'descricao' | 'specs')}
                  className="relative px-6 py-4 transition-colors border-b-2 -mb-px"
                  style={{
                    fontFamily: 'var(--font-barlow-condensed)',
                    fontWeight: 700,
                    fontSize: '0.8rem',
                    letterSpacing: '0.08em',
                    textTransform: 'uppercase',
                    borderColor: activeTab === tab.key ? 'var(--color-primary)' : 'transparent',
                    color: activeTab === tab.key ? 'var(--color-primary)' : 'var(--color-muted-foreground)',
                  }}
                >
                  {tab.label}
                </button>
              ))}
            </div>

            <div className="p-6">
              {activeTab === 'descricao' && (
                <p className="text-muted-foreground text-sm leading-relaxed">
                  {product.description || 'Sem descrição disponível.'}
                </p>
              )}

              {activeTab === 'specs' && specs.length > 0 && (
                <table className="w-full text-sm">
                  <tbody>
                    {specs.map(([key, val], i) => (
                      <tr
                        key={key}
                        className={i % 2 !== 0 ? 'bg-muted/40' : ''}
                      >
                        <td
                          className="px-4 py-2.5 capitalize text-muted-foreground"
                          style={{
                            fontFamily: 'var(--font-dm-mono)',
                            fontSize: '0.65rem',
                            letterSpacing: '0.06em',
                            width: '35%',
                            borderRadius: '8px 0 0 8px',
                          }}
                        >
                          {key.replace(/_/g, ' ')}
                        </td>
                        <td
                          className="px-4 py-2.5 text-foreground"
                          style={{
                            fontFamily: 'var(--font-dm-mono)',
                            fontSize: '0.65rem',
                            letterSpacing: '0.04em',
                          }}
                        >
                          {String(val)}
                        </td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              )}
            </div>
          </div>
        )}
      </div>
    </div>
  );
}
