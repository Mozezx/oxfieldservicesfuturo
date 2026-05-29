import type { CSSProperties } from 'react';
import Link from 'next/link';
import Image from 'next/image';
import { PromoCarousel } from '@/components/marketplace/PromoCarousel';
import {
  ArrowRight,
  CaretRight,
  Truck,
  ShieldCheck,
  Headset,
  Tag,
  Star,
  PaintBrush,
  GridFour,
  Lightning,
  Drop,
  Wrench,
  Nut,
  HouseSimple,
  DoorOpen,
  Lightbulb,
  Plant,
  Package,
  ChartLineUp,
} from '@phosphor-icons/react/dist/ssr';
import { MOCK_CATEGORIES, MOCK_PRODUCTS } from '@/lib/mock-products';
import { ProductCard } from '@/components/marketplace/ProductCard';

const CATEGORY_CONFIG: Record<
  string,
  { Icon: React.ElementType; num: string; color: string; image: string }
> = {
  'tinta-revestimento': { Icon: PaintBrush,  num: '01', color: '#22C55E', image: 'https://picsum.photos/seed/paint-wall-roll/400/200' },
  'pavimento-ceramica': { Icon: GridFour,    num: '02', color: '#9CA3AF', image: 'https://picsum.photos/seed/tile-floor-pattern/400/200' },
  'eletrica':           { Icon: Lightning,   num: '03', color: '#F59E0B', image: 'https://picsum.photos/seed/electrical-cable/400/200' },
  'hidraulica':         { Icon: Drop,        num: '04', color: '#3B82F6', image: 'https://picsum.photos/seed/water-pipe-plumb/400/200' },
  'ferramentas':        { Icon: Wrench,      num: '05', color: '#14B8C8', image: 'https://picsum.photos/seed/power-drill-site/400/200' },
  'fixacao-parafusos':  { Icon: Nut,         num: '06', color: '#9CA3AF', image: 'https://picsum.photos/seed/metal-screws-bolts/400/200' },
  'isolamento':         { Icon: HouseSimple, num: '07', color: '#22C55E', image: 'https://picsum.photos/seed/insulation-foam/400/200' },
  'portas-janelas':     { Icon: DoorOpen,    num: '08', color: '#3B82F6', image: 'https://picsum.photos/seed/wooden-door-arch/400/200' },
  'iluminacao':         { Icon: Lightbulb,   num: '09', color: '#F59E0B', image: 'https://picsum.photos/seed/ceiling-lamp-led/400/200' },
  'jardim-exterior':    { Icon: Plant,       num: '10', color: '#22C55E', image: 'https://picsum.photos/seed/garden-patio/400/200' },
};

const monoStyle = (extra?: CSSProperties): CSSProperties => ({
  fontFamily: 'var(--font-dm-mono)',
  ...extra,
});

const headingStyle = (extra?: CSSProperties): CSSProperties => ({
  fontFamily: 'var(--font-barlow-condensed)',
  fontWeight: 900,
  fontStyle: 'italic',
  textTransform: 'uppercase',
  letterSpacing: '-0.02em',
  ...extra,
});

export default function HomePage() {
  const featured = MOCK_PRODUCTS.filter(p => p.featured);
  const discounted = MOCK_PRODUCTS.filter(p => p.priceOld);

  return (
    <div>

      {/* ── PROMO CAROUSEL ──────────────────────────────────────────────── */}
      <section className="border-b border-border">
        <div className="max-w-[1400px] mx-auto px-6 py-6">
          <PromoCarousel />
        </div>
      </section>

      {/* ── TRUST BAR ───────────────────────────────────────────────────── */}
      <div className="border-b border-border">
        <div className="max-w-[1400px] mx-auto px-6 py-3 grid grid-cols-2 md:grid-cols-4">
          {[
            { Icon: Truck,       label: 'Entrega em obra',  sub: 'Calculado por fornecedor' },
            { Icon: ShieldCheck, label: 'Pagamento seguro', sub: 'Stripe · SSL 256-bit' },
            { Icon: Tag,         label: 'Melhores preços',  sub: 'Comparação direta' },
            { Icon: Headset,     label: 'Suporte seg–sex',  sub: '9h–18h' },
          ].map(({ Icon, label, sub }) => (
            <div
              key={label}
              className="flex items-center gap-3 px-4 py-3 border-r border-border last:border-r-0 first:pl-0"
            >
              <Icon weight="regular" className="h-5 w-5 text-primary flex-shrink-0" />
              <div>
                <p className="text-xs font-semibold text-foreground">{label}</p>
                <p
                  className="text-muted-foreground"
                  style={monoStyle({ fontSize: '0.6rem', letterSpacing: '0.08em' })}
                >
                  {sub}
                </p>
              </div>
            </div>
          ))}
        </div>
      </div>

      <div className="max-w-[1400px] mx-auto px-6 py-14 space-y-16">

        {/* ── DEPARTAMENTOS ──────────────────────────────────────────────── */}
        <section>

          {/* Header */}
          <div className="flex items-end justify-between mb-6 pb-5 border-b border-border">
            <div className="flex items-end gap-4">
              <h2
                className="text-foreground leading-none"
                style={headingStyle({ fontSize: 'clamp(1.6rem, 3vw, 2.2rem)' })}
              >
                DEPARTAMENTOS
              </h2>
              <span
                className="mb-0.5 text-primary"
                style={monoStyle({ fontSize: '0.58rem', letterSpacing: '0.2em', textTransform: 'uppercase' })}
              >
                10 categorias
              </span>
            </div>
            <Link
              href="/produtos"
              className="flex items-center gap-1.5 text-muted-foreground hover:text-primary transition-colors duration-150 mb-0.5"
              style={monoStyle({ fontSize: '0.65rem', letterSpacing: '0.12em' })}
            >
              VER TODOS <ArrowRight weight="bold" className="h-3 w-3" />
            </Link>
          </div>

          {/* Grid — 5 × 2 */}
          <div className="grid grid-cols-2 sm:grid-cols-3 lg:grid-cols-5 gap-3">
            {MOCK_CATEGORIES.map(cat => {
              const cfg = CATEGORY_CONFIG[cat.slug] ?? { Icon: Package, num: '—', color: '#9CA3AF', image: '' };
              return (
                <Link
                  key={cat.id}
                  href={`/categoria/${cat.slug}`}
                  className="group relative overflow-hidden flex flex-col bg-card border border-border hover:border-foreground/20 rounded-2xl transition-all duration-300 cursor-pointer"
                >
                  {/* Accent top bar on hover */}
                  <div
                    className="absolute top-0 left-0 right-0 h-[2px] z-10 origin-left scale-x-0 group-hover:scale-x-100 transition-transform duration-300 rounded-t-2xl"
                    style={{ background: cfg.color }}
                  />

                  {/* Image — taller than before */}
                  <div className="relative h-[130px] overflow-hidden flex-shrink-0">
                    <Image
                      src={cfg.image}
                      alt={cat.name}
                      fill
                      className="object-cover group-hover:scale-[1.06] transition-transform duration-500"
                      sizes="(max-width: 640px) 50vw, (max-width: 1024px) 33vw, 20vw"
                      draggable={false}
                    />
                    {/* Soft fade into card bg */}
                    <div
                      className="absolute inset-x-0 bottom-0 h-2 pointer-events-none"
                      style={{ background: 'linear-gradient(to bottom, transparent, var(--color-card))' }}
                    />
                  </div>

                  {/* Content — compact row: name left, icon right */}
                  <div className="flex items-center justify-between px-3.5 py-3">
                    <p
                      className="text-foreground leading-tight"
                      style={{
                        fontFamily: 'var(--font-barlow-condensed)',
                        fontWeight: 700,
                        fontSize: '0.82rem',
                        letterSpacing: '-0.01em',
                        textTransform: 'uppercase',
                      }}
                    >
                      {cat.name}
                    </p>
                    <div
                      className="flex-shrink-0 h-6 w-6 flex items-center justify-center rounded-md bg-muted group-hover:scale-110 transition-transform duration-200"
                    >
                      <cfg.Icon weight="regular" className="h-3 w-3" style={{ color: cfg.color }} />
                    </div>
                  </div>
                </Link>
              );
            })}
          </div>
        </section>

        {/* ── OFERTAS DA SEMANA ───────────────────────────────────────────── */}
        <section>
          <div className="flex items-end justify-between mb-6">
            <div>
              <p
                className="text-destructive mb-1"
                style={monoStyle({ fontSize: '0.6rem', letterSpacing: '0.3em', textTransform: 'uppercase' })}
              >
                Em promoção
              </p>
              <h2
                className="text-foreground"
                style={{
                  fontFamily: 'var(--font-barlow-condensed)',
                  fontWeight: 900,
                  fontSize: '1.5rem',
                  letterSpacing: '-0.01em',
                  textTransform: 'uppercase',
                }}
              >
                OFERTAS DA SEMANA
              </h2>
            </div>
            <Link
              href="/produtos"
              className="text-muted-foreground hover:text-primary transition-colors flex items-center gap-1"
              style={monoStyle({ fontSize: '0.65rem', letterSpacing: '0.12em' })}
            >
              VER TODAS <ArrowRight weight="bold" className="h-3 w-3" />
            </Link>
          </div>
          <div className="grid grid-cols-2 sm:grid-cols-3 lg:grid-cols-5 gap-3">
            {discounted.slice(0, 5).map(product => (
              <ProductCard key={product.id} product={product} />
            ))}
          </div>
        </section>

        {/* ── BANNERS SECUNDÁRIOS ─────────────────────────────────────────── */}
        <section className="grid grid-cols-1 sm:grid-cols-3 gap-3">
          {[
            { href: '/categoria/ferramentas', Icon: Wrench,      label: 'FERRAMENTAS', sub: 'Profissional',      color: '#14B8C8' },
            { href: '/categoria/hidraulica',  Icon: Drop,        label: 'HIDRÁULICA',  sub: 'Instalação',        color: '#3B82F6' },
            { href: '/fornecedor',            Icon: ChartLineUp, label: 'VENDA AQUI',  sub: 'Só 12% por venda',  color: '#14B8C8' },
          ].map(({ href, Icon, label, sub, color }) => (
            <Link
              key={href}
              href={href}
              className="group relative overflow-hidden flex flex-col justify-between min-h-[150px] p-6 bg-card border border-border hover:border-foreground/14 transition-all duration-200 rounded-[20px]"
            >
              <div className="absolute top-0 left-0 right-0 h-[2px]" style={{ background: color }} />
              <div className="absolute bottom-0 right-0 opacity-[0.07] group-hover:opacity-[0.11] group-hover:scale-105 origin-bottom-right transition-all duration-300">
                <Icon weight="fill" className="h-24 w-24" style={{ color }} />
              </div>
              <div>
                <p
                  className="mb-2"
                  style={{ color, ...monoStyle({ fontSize: '0.6rem', letterSpacing: '0.2em', textTransform: 'uppercase' }) }}
                >
                  {sub}
                </p>
                <p className="text-foreground" style={headingStyle({ fontSize: '1.5rem' })}>
                  {label}
                </p>
              </div>
              <span
                className="text-muted-foreground group-hover:text-foreground transition-colors flex items-center gap-1 mt-3"
                style={monoStyle({ fontSize: '0.62rem', letterSpacing: '0.12em' })}
              >
                VER CATÁLOGO
                <ArrowRight weight="bold" className="h-3 w-3 group-hover:translate-x-0.5 transition-transform" />
              </span>
            </Link>
          ))}
        </section>

        {/* ── MAIS VENDIDOS ──────────────────────────────────────────────── */}
        <section>
          <div className="flex items-end justify-between mb-6">
            <div>
              <p
                className="text-muted-foreground mb-1"
                style={monoStyle({ fontSize: '0.6rem', letterSpacing: '0.3em', textTransform: 'uppercase' })}
              >
                Destaque
              </p>
              <h2
                className="text-foreground flex items-center gap-3"
                style={{
                  fontFamily: 'var(--font-barlow-condensed)',
                  fontWeight: 900,
                  fontSize: '1.5rem',
                  letterSpacing: '-0.01em',
                  textTransform: 'uppercase',
                }}
              >
                MAIS VENDIDOS
                <Star weight="fill" className="h-5 w-5 text-warning inline-block" />
              </h2>
            </div>
            <Link
              href="/produtos"
              className="text-muted-foreground hover:text-primary transition-colors flex items-center gap-1"
              style={monoStyle({ fontSize: '0.65rem', letterSpacing: '0.12em' })}
            >
              VER TODOS <ArrowRight weight="bold" className="h-3 w-3" />
            </Link>
          </div>
          <div className="grid grid-cols-2 sm:grid-cols-3 lg:grid-cols-5 gap-3">
            {MOCK_PRODUCTS.slice(0, 10).map(product => (
              <ProductCard key={product.id} product={product} />
            ))}
          </div>
        </section>

        {/* ── NOVIDADES ──────────────────────────────────────────────────── */}
        <section>
          <div className="flex items-end justify-between mb-6">
            <div>
              <p
                className="text-muted-foreground mb-1"
                style={monoStyle({ fontSize: '0.6rem', letterSpacing: '0.3em', textTransform: 'uppercase' })}
              >
                Catálogo
              </p>
              <h2
                className="text-foreground"
                style={{
                  fontFamily: 'var(--font-barlow-condensed)',
                  fontWeight: 900,
                  fontSize: '1.5rem',
                  letterSpacing: '-0.01em',
                  textTransform: 'uppercase',
                }}
              >
                NOVIDADES
              </h2>
            </div>
          </div>
          <div className="grid grid-cols-2 sm:grid-cols-3 lg:grid-cols-5 gap-3">
            {MOCK_PRODUCTS.slice(0, 10).map(product => (
              <ProductCard key={product.id} product={product} />
            ))}
          </div>
          <div className="mt-10 text-center">
            <Link
              href="/produtos"
              className="inline-flex items-center gap-3 border-[1.5px] border-primary text-primary hover:bg-primary/10 transition-all duration-200 px-10"
              style={{
                height: '52px',
                borderRadius: '12px',
                fontFamily: 'var(--font-barlow-condensed)',
                fontWeight: 700,
                fontSize: '0.85rem',
                letterSpacing: '0.12em',
              }}
            >
              VER CATÁLOGO COMPLETO <ArrowRight weight="bold" className="h-4 w-4" />
            </Link>
          </div>
        </section>
      </div>

      {/* ── FOOTER ─────────────────────────────────────────────────────── */}
      <footer className="bg-card border-t border-border text-muted-foreground mt-6">
        <div className="max-w-[1400px] mx-auto px-6 pt-12 pb-8 grid grid-cols-2 md:grid-cols-4 gap-8">

          {/* Brand */}
          <div>
            <div className="mb-5">
              <p
                className="text-foreground"
                style={{
                  fontFamily: 'var(--font-barlow-condensed)',
                  fontWeight: 900,
                  fontSize: '1.4rem',
                  letterSpacing: '-0.02em',
                  textTransform: 'uppercase',
                }}
              >
                OXHUB
              </p>
              <p
                className="text-primary"
                style={monoStyle({ fontSize: '0.55rem', letterSpacing: '0.3em', textTransform: 'uppercase' })}
              >
                MATERIAIS
              </p>
            </div>
            <p className="text-xs text-muted-foreground max-w-[180px] leading-relaxed">
              Marketplace de materiais de construção para profissionais e obras na Bélgica.
            </p>
          </div>

          {[
            {
              title: 'COMPRAR',
              links: [
                { label: 'Todos os produtos', href: '/produtos' },
                { label: 'Ofertas',            href: '/produtos' },
                { label: 'Novidades',          href: '/produtos' },
                { label: 'Por categoria',      href: '/produtos' },
              ],
            },
            {
              title: 'FORNECEDORES',
              links: [
                { label: 'Cadastrar loja',       href: '/fornecedor' },
                { label: 'Portal do fornecedor', href: '/fornecedor' },
                { label: 'Como funciona',        href: '/fornecedor' },
                { label: 'Stripe Connect',       href: '/fornecedor' },
              ],
            },
            {
              title: 'AJUDA',
              links: [
                { label: 'Minha conta',  href: '/conta/perfil' },
                { label: 'Meus pedidos', href: '/conta/pedidos' },
                { label: 'Devoluções',   href: '/conta/pedidos' },
                { label: 'Contacto',     href: '/conta/pedidos' },
              ],
            },
          ].map(col => (
            <div key={col.title}>
              <p
                className="text-foreground mb-5"
                style={monoStyle({ fontSize: '0.6rem', letterSpacing: '0.25em', textTransform: 'uppercase' })}
              >
                {col.title}
              </p>
              <ul className="space-y-3">
                {col.links.map(l => (
                  <li key={l.label}>
                    <Link href={l.href} className="hover:text-foreground transition-colors text-xs flex items-center gap-1 group">
                      <CaretRight
                        weight="bold"
                        className="h-2.5 w-2.5 text-primary opacity-0 group-hover:opacity-100 transition-opacity"
                      />
                      {l.label}
                    </Link>
                  </li>
                ))}
              </ul>
            </div>
          ))}
        </div>

        <div className="border-t border-border max-w-[1400px] mx-auto px-6 py-5 flex flex-col sm:flex-row items-center justify-between gap-2">
          <span
            className="text-muted-foreground"
            style={monoStyle({ fontSize: '0.62rem', letterSpacing: '0.06em' })}
          >
            © 2026 OXHUB — Todos os direitos reservados · Bruxelas, Bélgica
          </span>
          <div className="flex items-center gap-2 text-muted-foreground">
            <ShieldCheck weight="regular" className="h-3.5 w-3.5 text-primary" />
            <span style={monoStyle({ fontSize: '0.62rem', letterSpacing: '0.06em' })}>
              Pagamentos via <strong className="text-foreground">Stripe</strong>
            </span>
          </div>
        </div>
      </footer>
    </div>
  );
}
