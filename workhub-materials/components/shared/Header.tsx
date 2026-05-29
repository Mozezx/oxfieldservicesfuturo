'use client';

import Link from 'next/link';
import {
  MagnifyingGlass,
  User,
  List,
  CaretRight,
  CaretDown,
  PaintBucket,
  SquaresFour,
  Lightning,
  Drop,
  Wrench,
  Lightbulb,
  Wind,
  Plant,
  ArrowRight,
  SealPercent,
  BookOpen,
  HardHat,
  X,
} from '@phosphor-icons/react';
import { CartDrawer } from '@/components/marketplace/CartDrawer';
import { ThemeToggle } from '@/components/shared/ThemeToggle';
import { useQuery } from '@tanstack/react-query';
import { getCart } from '@/lib/api';
import { useRouter, usePathname } from 'next/navigation';
import { useState, useEffect } from 'react';

const DEPARTMENTS = [
  { label: 'Tinta & Revestimento', slug: 'tinta-revestimento', Icon: PaintBucket,  color: '#EF4444' },
  { label: 'Pavimento & Cerâmica', slug: 'pavimento-ceramica',  Icon: SquaresFour,  color: '#F59E0B' },
  { label: 'Material Elétrico',    slug: 'eletrica',            Icon: Lightning,    color: '#FBBF24' },
  { label: 'Material Hidráulico',  slug: 'hidraulica',          Icon: Drop,         color: '#3B82F6' },
  { label: 'Ferramentas',          slug: 'ferramentas',         Icon: Wrench,       color: '#14B8C8' },
  { label: 'Iluminação',           slug: 'iluminacao',          Icon: Lightbulb,    color: '#A78BFA' },
  { label: 'Isolamento',           slug: 'isolamento',          Icon: Wind,         color: '#6EE7B7' },
  { label: 'Jardim & Exterior',    slug: 'jardim-exterior',     Icon: Plant,        color: '#22C55E' },
];

const TENDENCIAS_ITEMS = [
  { label: 'Design Minimalista',  href: '/tendencias/minimalista' },
  { label: 'Estilo Industrial',   href: '/tendencias/industrial' },
  { label: 'Biofílico & Natural', href: '/tendencias/biofilico' },
  { label: 'Rústico Moderno',     href: '/tendencias/rustico' },
  { label: 'Ver todas →',         href: '/tendencias', accent: true },
];

const SERVICOS_ITEMS = [
  { label: 'Entrega em Obra',        href: '/servicos/entrega' },
  { label: 'Orçamento Técnico',      href: '/servicos/orcamento' },
  { label: 'Consultoria OX',         href: '/servicos/consultoria' },
  { label: 'Gestão de Obra',         href: '/servicos/gestao' },
  { label: 'Instalação Profissional', href: '/servicos/instalacao' },
  { label: 'Financiamento de Obra',  href: '/servicos/financiamento' },
  { label: 'Suporte Técnico',        href: '/servicos/suporte' },
];

const MEGA_PROMOS = [
  { label: 'PROMOÇÕES',      sub: 'Até 30% esta semana',             href: '/produtos?sort=discount', accent: '#EF4444' },
  { label: 'MAIS VENDIDOS',  sub: 'Favoritos dos profissionais',      href: '/produtos?sort=popular',  accent: '#14B8C8' },
  { label: 'NOVIDADES',      sub: 'Últimas chegadas em stock',        href: '/produtos?sort=new',      accent: '#F59E0B' },
  { label: 'MARCAS PREMIUM', sub: 'Levis · DeWalt · Grohe · Hörmann', href: '/marcas',                accent: '#A78BFA' },
];

const NAV_LABEL_STYLE = {
  fontFamily: 'var(--font-barlow-condensed)',
  fontWeight: 700,
  fontSize: '0.68rem',
  letterSpacing: '0.12em',
} as const;

export function Header() {
  const [search, setSearch]               = useState('');
  const [scrolled, setScrolled]           = useState(false);
  const [megaOpen, setMegaOpen]           = useState(false);
  const [activeDropdown, setActiveDropdown] = useState<string | null>(null);

  const router   = useRouter();
  const pathname = usePathname();

  const hasToken = typeof window !== 'undefined' && !!localStorage.getItem('wh_token');
  const { data: cart } = useQuery({ queryKey: ['cart'], queryFn: getCart, enabled: hasToken });
  const itemCount = cart?.items?.reduce((s: number, i: any) => s + i.quantity, 0) ?? 0;

  useEffect(() => {
    const onScroll = () => setScrolled(window.scrollY > 8);
    window.addEventListener('scroll', onScroll, { passive: true });
    return () => window.removeEventListener('scroll', onScroll);
  }, []);

  useEffect(() => {
    setMegaOpen(false);
    setActiveDropdown(null);
  }, [pathname]);

  const closeAll = () => { setMegaOpen(false); setActiveDropdown(null); };

  const handleSearch = (e: React.FormEvent) => {
    e.preventDefault();
    if (search.trim()) router.push(`/produtos?q=${encodeURIComponent(search.trim())}`);
  };

  return (
    <header
      style={{ background: 'var(--header)' }}
      className={`site-header sticky top-0 z-50 w-full transition-all duration-300 border-b border-[var(--header-border)] ${
        scrolled ? 'backdrop-blur-xl' : ''
      }`}
    >
      {/* ── Top bar ─────────────────────────────────────────────────────── */}
      <div className="max-w-[1400px] mx-auto px-6 h-16 flex items-center gap-4">

        {/* Logo */}
        <Link href="/" className="flex-shrink-0 flex flex-col leading-none mr-2 group">
          <span
            className="text-foreground transition-colors group-hover:text-primary"
            style={{ fontFamily: 'var(--font-barlow-condensed)', fontWeight: 900, fontSize: '1.5rem', letterSpacing: '-0.02em', textTransform: 'uppercase' }}
          >
            OXHUB
          </span>
          <span
            className="text-[#14B8C8]"
            style={{ fontFamily: 'var(--font-dm-mono)', fontSize: '0.55rem', letterSpacing: '0.28em', textTransform: 'uppercase' }}
          >
            MATERIAIS
          </span>
        </Link>

        {/* Search */}
        <form onSubmit={handleSearch} className="flex-1 relative min-w-0">
          <input
            value={search}
            onChange={e => setSearch(e.target.value)}
            placeholder="Pesquisar produtos, marcas, referências..."
            className="w-full h-10 pl-4 pr-12 border border-border focus:border-primary focus:outline-none text-sm bg-muted focus:bg-accent text-foreground placeholder:text-muted-foreground transition-all duration-200 rounded-xl focus:shadow-[0_0_0_3px_oklch(0.72_0.128_209_/_0.15)]"
          />
          <button
            type="submit"
            className="absolute right-0 top-0 h-10 w-11 flex items-center justify-center bg-[#14B8C8] hover:bg-[#0E9DB0] rounded-r-xl transition-colors duration-200"
            aria-label="Pesquisar"
          >
            <MagnifyingGlass weight="bold" className="h-4 w-4 text-white" />
          </button>
        </form>

        {/* Actions */}
        <div className="flex-shrink-0 flex items-center gap-1 ml-1">
          <ThemeToggle />
          <Link
            href="/conta/perfil"
            className="hidden md:flex items-center justify-center h-10 w-10 rounded-xl text-muted-foreground hover:text-foreground hover:bg-muted transition-colors duration-200"
          >
            <User weight="regular" className="h-5 w-5" />
          </Link>
          <div className="relative flex-shrink-0">
            <CartDrawer />
            {itemCount > 0 && (
              <span
                className="pointer-events-none absolute -top-1 -right-1 h-4 min-w-[16px] px-1 bg-[#14B8C8] text-white flex items-center justify-center shadow-sm rounded-sm"
                style={{ fontSize: '9px', fontFamily: 'var(--font-dm-mono)', fontWeight: 500 }}
              >
                {itemCount}
              </span>
            )}
          </div>
        </div>
      </div>

      {/* ── Nav bar ─────────────────────────────────────────────────────── */}
      <nav
        className="border-t border-border relative"
        onMouseLeave={closeAll}
      >
        <div className="max-w-[1400px] mx-auto px-6 flex items-stretch">

          {/* DEPARTAMENTOS — mega menu trigger */}
          <button
            onMouseEnter={() => { setMegaOpen(true); setActiveDropdown(null); }}
            onClick={() => { setMegaOpen(v => !v); setActiveDropdown(null); }}
            className={`flex-shrink-0 flex items-center gap-2 px-4 py-2.5 relative whitespace-nowrap border-r border-border transition-colors duration-150 ${
              megaOpen ? 'text-primary' : 'text-foreground/70 hover:text-primary'
            }`}
            style={NAV_LABEL_STYLE}
          >
            <List weight="bold" className="h-3.5 w-3.5" />
            DEPARTAMENTOS
            <CaretDown
              weight="bold"
              className={`h-2.5 w-2.5 transition-transform duration-200 ${megaOpen ? 'rotate-180' : ''}`}
            />
            {megaOpen && <span className="absolute bottom-0 left-0 right-0 h-[2px] bg-primary" />}
          </button>

          {/* PROMOÇÕES */}
          <Link
            href="/produtos?sort=discount"
            onMouseEnter={() => closeAll()}
            className="flex-shrink-0 flex items-center gap-1.5 px-4 py-2.5 relative whitespace-nowrap text-foreground/70 hover:text-primary transition-colors duration-150"
            style={NAV_LABEL_STYLE}
          >
            <SealPercent weight="fill" className="h-3 w-3 text-[#EF4444]" />
            PROMOÇÕES
          </Link>

          {/* TENDÊNCIAS — dropdown */}
          <div
            className="relative flex-shrink-0"
            onMouseEnter={() => { setActiveDropdown('tendencias'); setMegaOpen(false); }}
          >
            <button
              className={`flex items-center gap-1.5 h-full px-4 py-2.5 whitespace-nowrap transition-colors duration-150 relative ${
                activeDropdown === 'tendencias' ? 'text-primary' : 'text-foreground/70 hover:text-primary'
              }`}
              style={NAV_LABEL_STYLE}
            >
              TENDÊNCIAS
              <CaretDown
                weight="bold"
                className={`h-2.5 w-2.5 transition-transform duration-200 ${activeDropdown === 'tendencias' ? 'rotate-180' : ''}`}
              />
              {activeDropdown === 'tendencias' && <span className="absolute bottom-0 left-0 right-0 h-[2px] bg-primary" />}
            </button>

            {activeDropdown === 'tendencias' && (
              <div className="absolute top-full left-0 pt-px z-50 min-w-[200px]">
                <div
                  className="bg-card border border-border shadow-lg overflow-hidden py-1"
                  style={{ borderRadius: 'var(--radius-md)' }}
                >
                  {TENDENCIAS_ITEMS.map(item => (
                    <Link
                      key={item.href}
                      href={item.href}
                      className={`block px-4 py-2.5 hover:bg-muted transition-colors duration-100 ${
                        item.accent ? 'text-primary' : 'text-foreground/80 hover:text-foreground'
                      }`}
                      style={{ fontFamily: 'var(--font-barlow-condensed)', fontWeight: 700, fontSize: '0.72rem', letterSpacing: '0.08em' }}
                    >
                      {item.label.toUpperCase()}
                    </Link>
                  ))}
                </div>
              </div>
            )}
          </div>

          {/* DICAS */}
          <Link
            href="/dicas"
            onMouseEnter={() => closeAll()}
            className="flex-shrink-0 flex items-center gap-1.5 px-4 py-2.5 whitespace-nowrap text-foreground/70 hover:text-primary transition-colors duration-150"
            style={NAV_LABEL_STYLE}
          >
            <BookOpen weight="fill" className="h-3 w-3" />
            DICAS
          </Link>

          {/* SERVIÇOS — dropdown */}
          <div
            className="relative flex-shrink-0"
            onMouseEnter={() => { setActiveDropdown('servicos'); setMegaOpen(false); }}
          >
            <button
              className={`flex items-center gap-1.5 h-full px-4 py-2.5 whitespace-nowrap transition-colors duration-150 relative ${
                activeDropdown === 'servicos' ? 'text-primary' : 'text-foreground/70 hover:text-primary'
              }`}
              style={NAV_LABEL_STYLE}
            >
              <HardHat weight="fill" className="h-3 w-3" />
              SERVIÇOS
              <CaretDown
                weight="bold"
                className={`h-2.5 w-2.5 transition-transform duration-200 ${activeDropdown === 'servicos' ? 'rotate-180' : ''}`}
              />
              {activeDropdown === 'servicos' && <span className="absolute bottom-0 left-0 right-0 h-[2px] bg-primary" />}
            </button>

            {activeDropdown === 'servicos' && (
              <div className="absolute top-full left-0 pt-px z-50 min-w-[240px]">
                <div
                  className="bg-card border border-border shadow-lg overflow-hidden py-1"
                  style={{ borderRadius: 'var(--radius-md)' }}
                >
                  {SERVICOS_ITEMS.map(item => (
                    <Link
                      key={item.href}
                      href={item.href}
                      className="block px-5 py-3 text-foreground/80 hover:text-primary hover:bg-muted transition-colors duration-100"
                      style={{ fontFamily: 'var(--font-sans)', fontSize: '0.875rem', fontWeight: 400 }}
                    >
                      {item.label}
                    </Link>
                  ))}
                </div>
              </div>
            )}
          </div>

        </div>

        {/* ── MEGA MENU — Departamentos ────────────────────────────────── */}
        {megaOpen && (
          <div
            className="absolute top-full left-0 right-0 z-40 border-t border-border"
            style={{
              boxShadow: '0 16px 48px oklch(0 0 0 / 0.18)',
            }}
          >
            <div className="max-w-[1400px] mx-auto bg-card flex">

              {/* ── Category list ────────────────────────────────────── */}
              <div className="w-[300px] flex-shrink-0 border-r border-border py-2">
                {DEPARTMENTS.map(dept => (
                  <Link
                    key={dept.slug}
                    href={`/categoria/${dept.slug}`}
                    className={`group flex items-center gap-3 px-5 py-2.5 hover:bg-muted transition-colors duration-100 ${
                      pathname === `/categoria/${dept.slug}` ? 'bg-muted' : ''
                    }`}
                  >
                    {/* Colored icon dot */}
                    <div
                      className="h-7 w-7 flex-shrink-0 flex items-center justify-center transition-transform duration-150 group-hover:scale-110"
                      style={{
                        borderRadius: 'var(--radius-sm)',
                        background: `${dept.color}18`,
                        border: `1px solid ${dept.color}30`,
                      }}
                    >
                      <dept.Icon weight="duotone" className="h-3.5 w-3.5" style={{ color: dept.color }} />
                    </div>

                    <span
                      className={`flex-1 transition-colors duration-100 ${
                        pathname === `/categoria/${dept.slug}` ? 'text-primary' : 'text-foreground/80 group-hover:text-foreground'
                      }`}
                      style={{ fontFamily: 'var(--font-barlow-condensed)', fontWeight: 700, fontSize: '0.78rem', letterSpacing: '0.06em' }}
                    >
                      {dept.label.toUpperCase()}
                    </span>

                    <CaretRight
                      weight="bold"
                      className="h-2.5 w-2.5 text-muted-foreground/40 opacity-0 group-hover:opacity-100 -translate-x-1 group-hover:translate-x-0 transition-all duration-150"
                    />
                  </Link>
                ))}

                <div className="px-5 pt-3 pb-3 border-t border-border mt-1">
                  <Link
                    href="/produtos"
                    className="inline-flex items-center gap-2 text-primary hover:underline transition-colors"
                    style={{ fontFamily: 'var(--font-dm-mono)', fontSize: '0.62rem', letterSpacing: '0.1em' }}
                  >
                    Ver todos os produtos
                    <ArrowRight weight="bold" className="h-3 w-3" />
                  </Link>
                </div>
              </div>

              {/* ── Promo cards ──────────────────────────────────────── */}
              <div className="flex-1 p-5 grid grid-cols-2 gap-3 content-start">
                {MEGA_PROMOS.map(item => (
                  <Link
                    key={item.href}
                    href={item.href}
                    className="group flex flex-col justify-between p-4 bg-muted hover:bg-accent border border-border hover:border-foreground/10 transition-all duration-150"
                    style={{ borderRadius: 'var(--radius-md)' }}
                  >
                    {/* Color bar */}
                    <div
                      className="h-[3px] w-10 mb-3 transition-all duration-200 group-hover:w-full"
                      style={{ background: item.accent, borderRadius: 'var(--radius-full)' }}
                    />

                    <p
                      style={{
                        fontFamily: 'var(--font-barlow-condensed)',
                        fontWeight: 900,
                        fontStyle: 'italic',
                        fontSize: '1rem',
                        letterSpacing: '-0.01em',
                        color: item.accent,
                      }}
                    >
                      {item.label}
                    </p>

                    <p
                      className="text-muted-foreground mt-1"
                      style={{ fontFamily: 'var(--font-dm-mono)', fontSize: '0.6rem', letterSpacing: '0.04em' }}
                    >
                      {item.sub}
                    </p>

                    <div className="flex items-center gap-1 mt-4 text-muted-foreground group-hover:text-primary transition-colors duration-150">
                      <span style={{ fontFamily: 'var(--font-dm-mono)', fontSize: '0.58rem', letterSpacing: '0.1em' }}>
                        VER MAIS
                      </span>
                      <ArrowRight weight="bold" className="h-2.5 w-2.5 group-hover:translate-x-0.5 transition-transform duration-150" />
                    </div>
                  </Link>
                ))}
              </div>
            </div>
          </div>
        )}
      </nav>
    </header>
  );
}
