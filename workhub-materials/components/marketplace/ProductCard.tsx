'use client';

import Image from 'next/image';
import Link from 'next/link';
import { ShoppingCart, Heart, Warning } from '@phosphor-icons/react';

/* OX Design System colors:
 * primary teal: #14B8C8
 * dark surface: #111827
 * surface-2: #1A2235
 * error: #EF4444
 * warning: #F59E0B
 */

interface ProductCardProps {
  product: {
    id: string;
    name: string;
    slug: string;
    price: number;
    priceOld?: number;
    images: string[];
    stock: number;
    brand?: string;
    unit: string;
    supplier: { id: string; companyName: string };
    category: { name: string };
  };
}

export function ProductCard({ product }: ProductCardProps) {
  const hasDiscount = product.priceOld && product.priceOld > product.price;
  const discountPct = hasDiscount
    ? Math.round(((product.priceOld! - product.price) / product.priceOld!) * 100)
    : 0;
  const isOutOfStock = product.stock === 0;
  const isLowStock = product.stock > 0 && product.stock <= 5;

  return (
    <Link
      href={`/produtos/${product.id}`}
      className="group relative flex flex-col border border-white/[0.07] hover:border-[#14B8C8]/40 bg-card transition-all duration-200 overflow-hidden rounded-2xl hover:shadow-md"
    >
      {/* Teal left accent on hover */}
      <span
        className="absolute left-0 top-0 bottom-0 w-[2px] bg-[#14B8C8] origin-top z-20 transition-transform duration-200 scale-y-0 group-hover:scale-y-100"
        aria-hidden="true"
      />

      {/* Image */}
      <div
        className={`relative aspect-[4/3] overflow-hidden bg-muted ${
          isOutOfStock ? 'opacity-40' : ''
        }`}
      >
        {product.images[0] ? (
          <Image
            src={product.images[0]}
            alt={product.name}
            fill
            className="object-cover group-hover:scale-[1.04] transition-transform duration-500"
            sizes="(max-width: 640px) 50vw, (max-width: 1024px) 33vw, 25vw"
          />
        ) : (
          <div className="w-full h-full flex items-center justify-center">
            <ShoppingCart weight="regular" className="h-10 w-10 text-accent-foreground/20" />
          </div>
        )}

        {/* Bottom gradient */}
        <div className="absolute inset-x-0 bottom-0 h-16 bg-gradient-to-t from-black/50 to-transparent opacity-0 group-hover:opacity-100 transition-opacity duration-300" />

        {/* Discount badge — error red (design system) */}
        {hasDiscount && (
          <div className="absolute top-0 left-0 bg-[#EF4444] text-white px-2 py-1 z-10 rounded-br-xl">
            <span
              style={{
                fontFamily: 'var(--font-dm-mono)',
                fontSize: '0.65rem',
                fontWeight: 500,
                letterSpacing: '0.05em',
              }}
            >
              -{discountPct}%
            </span>
          </div>
        )}

        {/* Low stock — warning amber (design system) */}
        {isLowStock && (
          <div className="absolute top-0 right-0 bg-[#F59E0B] text-white px-2 py-1 z-10 rounded-bl-xl flex items-center gap-1">
            <Warning weight="fill" className="h-2.5 w-2.5" />
            <span
              style={{
                fontFamily: 'var(--font-dm-mono)',
                fontSize: '0.6rem',
                letterSpacing: '0.05em',
              }}
            >
              {product.stock} un.
            </span>
          </div>
        )}

        {/* Wishlist */}
        <button
          onClick={e => e.preventDefault()}
          className="absolute bottom-2.5 right-2.5 h-7 w-7 rounded-lg bg-black/60 backdrop-blur-sm flex items-center justify-center opacity-0 group-hover:opacity-100 translate-y-1 group-hover:translate-y-0 transition-all duration-200 hover:bg-black/80"
          aria-label="Guardar"
        >
          <Heart weight="regular" className="h-3.5 w-3.5 text-white/70" />
        </button>

        {/* Quick-add */}
        {!isOutOfStock && (
          <div className="absolute inset-x-2.5 bottom-2.5 translate-y-2 opacity-0 group-hover:translate-y-0 group-hover:opacity-100 transition-all duration-200">
            <button
              onClick={e => e.preventDefault()}
              className="w-full h-8 bg-primary hover:bg-primary/90 text-white flex items-center justify-center gap-2 transition-colors duration-150 rounded-xl"
            >
              <ShoppingCart weight="fill" className="h-3.5 w-3.5" />
              <span
                style={{
                  fontFamily: 'var(--font-dm-mono)',
                  fontSize: '0.6rem',
                  letterSpacing: '0.1em',
                  fontWeight: 500,
                }}
              >
                ADICIONAR
              </span>
            </button>
          </div>
        )}
      </div>

      {/* Content */}
      <div className="p-3.5 flex flex-col flex-1 gap-1.5">

        {/* Supplier · Brand */}
        <div
          className="text-muted-foreground truncate"
          style={{
            fontFamily: 'var(--font-dm-mono)',
            fontSize: '0.62rem',
            letterSpacing: '0.08em',
          }}
        >
          {product.supplier.companyName}
          {product.brand && (
            <span className="text-primary/70"> · {product.brand.toUpperCase()}</span>
          )}
        </div>

        {/* Name */}
        <h3
          className="text-sm font-medium text-foreground line-clamp-2 leading-snug group-hover:text-primary transition-colors duration-150 flex-1"
          style={{ minHeight: '2.5rem' }}
        >
          {product.name}
        </h3>

        {/* Price */}
        <div className="pt-2.5 border-t border-white/[0.06]" style={{ marginTop: 'auto' }}>
          {isOutOfStock ? (
            <span
              className="text-muted-foreground tracking-widest"
              style={{
                fontFamily: 'var(--font-dm-mono)',
                fontSize: '0.65rem',
                letterSpacing: '0.15em',
              }}
            >
              SEM STOCK
            </span>
          ) : (
            <div>
              <div className="flex items-baseline gap-1">
                <span
                  className="text-primary"
                  style={{
                    fontFamily: 'var(--font-dm-mono)',
                    fontSize: '1.2rem',
                    fontWeight: 500,
                    letterSpacing: '-0.03em',
                  }}
                >
                  €{product.price.toFixed(2)}
                </span>
                <span
                  className="text-muted-foreground"
                  style={{
                    fontFamily: 'var(--font-dm-mono)',
                    fontSize: '0.6rem',
                    letterSpacing: '0.05em',
                  }}
                >
                  /{product.unit}
                </span>
              </div>
              {hasDiscount && (
                <span
                  className="text-muted-foreground line-through"
                  style={{
                    fontFamily: 'var(--font-dm-mono)',
                    fontSize: '0.65rem',
                    letterSpacing: '-0.01em',
                  }}
                >
                  €{product.priceOld!.toFixed(2)}
                </span>
              )}
            </div>
          )}
        </div>
      </div>
    </Link>
  );
}
