import { Package, DollarSign, ShieldCheck, ArrowRight, Zap } from 'lucide-react';
import { Button } from '@/components/ui/button';
import Link from 'next/link';

const BENEFITS = [
  {
    number: '01',
    icon: Package,
    title: 'Catálogo completo',
    description:
      'Cadastre e gerencie seus materiais de construção com controlo total de stock e preços por unidade.',
  },
  {
    number: '02',
    icon: DollarSign,
    title: 'Repasses automáticos',
    description:
      'Receba suas vendas via Stripe Connect — transferências diretas para sua conta, sem intermediários.',
  },
  {
    number: '03',
    icon: ShieldCheck,
    title: 'Compradores qualificados',
    description:
      'Acesso exclusivo à rede OXHUB de profissionais da construção em toda a Bélgica.',
  },
];

const TERMINAL_ROWS = [
  { key: 'SETUP', value: '0€' },
  { key: 'APROVAÇÃO', value: '< 24H' },
  { key: 'MODELO', value: '100% DIGITAL' },
  { key: 'MERCADO', value: 'BÉLGICA' },
  { key: 'STATUS', value: 'ABERTO' },
];

const TICKER = ['MATERIAIS', 'CONSTRUÇÃO', 'BÉLGICA', 'OXHUB', 'FORNECEDORES', 'PARCEIROS', 'STOCK', 'PLATAFORMA'];

export default function LandingPage() {
  return (
    <div className="min-h-screen flex flex-col bg-forge-grid" style={{ background: 'var(--page-bg)' }}>

      {/* ── Header ──────────────────────────────────────────────────────── */}
      <header
        className="sticky top-0 z-20 px-8 h-14 flex items-center justify-between"
        style={{
          background: 'color-mix(in oklch, var(--page-bg) 88%, transparent)',
          backdropFilter: 'blur(14px)',
          borderBottom: '1px solid var(--color-border)',
        }}
      >
        <div className="flex items-center gap-3">
          <div
            className="w-7 h-7 flex items-center justify-center"
            style={{ background: 'var(--color-primary)' }}
          >
            <span
              className="font-bold text-[10px] leading-none tracking-tight"
              style={{ color: 'var(--color-primary-foreground)', fontFamily: 'var(--font-dm-mono), monospace' }}
            >
              OX
            </span>
          </div>
          <div className="flex flex-col leading-none">
            <span
              className="text-[11px] font-bold tracking-[0.14em] uppercase text-foreground"
              style={{ fontFamily: 'var(--font-barlow), sans-serif' }}
            >
              OXHUB
            </span>
            <span
              className="text-[8px] tracking-[0.12em] uppercase mt-[2px]"
              style={{ color: 'var(--color-primary)' }}
            >
              Supplier
            </span>
          </div>
        </div>

        <Button variant="outline" size="sm" asChild>
          <Link href="/dashboard">Aceder ao painel</Link>
        </Button>
      </header>

      {/* ── Hero ────────────────────────────────────────────────────────── */}
      <section className="relative px-8 lg:px-16 pt-14 pb-24">

        {/* Ambient teal glow */}
        <div
          className="absolute top-0 left-[20%] w-[600px] h-[500px] pointer-events-none"
          style={{
            background: 'radial-gradient(ellipse at center, color-mix(in oklch, var(--color-primary) 10%, transparent) 0%, transparent 70%)',
            filter: 'blur(1px)',
          }}
        />

        <div className="relative max-w-7xl mx-auto grid lg:grid-cols-[1fr_340px] gap-12 lg:gap-20 items-center">

          {/* ── Left: headline + CTAs ── */}
          <div className="space-y-10">

            {/* Eyebrow */}
            <div
              className="inline-flex items-center gap-2 px-3 py-1.5 animate-fade-in"
              style={{
                border: '1px solid color-mix(in oklch, var(--color-primary) 35%, transparent)',
                background: 'color-mix(in oklch, var(--color-primary) 8%, transparent)',
              }}
            >
              <Zap className="h-3 w-3 flex-shrink-0" style={{ color: 'var(--color-primary)' }} />
              <span
                className="text-[10px] font-bold tracking-[0.2em] uppercase"
                style={{ color: 'var(--color-primary)', fontFamily: 'var(--font-dm-mono), monospace' }}
              >
                Portal exclusivo para fornecedores
              </span>
            </div>

            {/* Massive headline — 3 lines */}
            <div>
              <h1
                className="font-display leading-[0.92] animate-slide-up block text-foreground"
                style={{ fontSize: 'clamp(3.6rem, 7.5vw, 6.8rem)', animationDelay: '0.05s' }}
              >
                VENDA SEUS
              </h1>
              <h1
                className="font-display leading-[0.92] animate-slide-up block"
                style={{
                  fontSize: 'clamp(3.6rem, 7.5vw, 6.8rem)',
                  color: 'var(--color-primary)',
                  animationDelay: '0.15s',
                }}
              >
                MATERIAIS
              </h1>
              <h1
                className="font-display leading-[0.92] animate-slide-up block text-foreground"
                style={{ fontSize: 'clamp(3.6rem, 7.5vw, 6.8rem)', animationDelay: '0.25s' }}
              >
                NA REDE OXHUB
              </h1>
            </div>

            {/* Subtext */}
            <p
              className="text-[1rem] leading-relaxed max-w-lg text-muted-foreground animate-slide-up"
              style={{ animationDelay: '0.35s' }}
            >
              Cadastre sua loja, gerencie produtos e pedidos, e receba pagamentos automáticos.
              Tudo num único portal dedicado a fornecedores de materiais de construção.
            </p>

            {/* CTAs */}
            <div className="flex flex-col sm:flex-row gap-3 animate-slide-up" style={{ animationDelay: '0.45s' }}>
              <Button size="lg" asChild>
                <Link href="/cadastro">
                  Cadastrar minha loja
                  <ArrowRight className="ml-2 h-4 w-4" />
                </Link>
              </Button>
              <Button size="lg" variant="outline" asChild>
                <Link href="/dashboard">Já tenho conta</Link>
              </Button>
            </div>
          </div>

          {/* ── Right: terminal data panel ── */}
          <div className="hidden lg:block animate-slide-up" style={{ animationDelay: '0.3s' }}>
            <div
              className="overflow-hidden"
              style={{
                background: 'var(--color-card)',
                border: '1px solid var(--color-border)',
                borderTop: '2px solid var(--color-primary)',
              }}
            >
              {/* Panel header */}
              <div
                className="flex items-center justify-between px-5 py-3"
                style={{ borderBottom: '1px solid var(--color-border)' }}
              >
                <span
                  className="text-[10px] font-bold tracking-[0.22em] uppercase"
                  style={{ color: 'var(--color-primary)', fontFamily: 'var(--font-dm-mono), monospace' }}
                >
                  PAINEL DE ACESSO
                </span>
                <div className="flex gap-1.5">
                  <div className="w-2.5 h-2.5 rounded-full" style={{ background: 'oklch(0.57 0.22 27)' }} />
                  <div className="w-2.5 h-2.5 rounded-full" style={{ background: 'oklch(0.72 0.17 80)' }} />
                  <div className="w-2.5 h-2.5 rounded-full" style={{ background: 'oklch(0.55 0.19 142)' }} />
                </div>
              </div>

              {/* Data rows */}
              <div className="px-5 py-2">
                {TERMINAL_ROWS.map(({ key, value }, i) => (
                  <div
                    key={key}
                    className="flex items-center justify-between py-3.5"
                    style={{ borderBottom: i < TERMINAL_ROWS.length - 1 ? '1px solid var(--color-border)' : 'none' }}
                  >
                    <span
                      className="text-[11px] tracking-[0.14em] text-muted-foreground"
                      style={{ fontFamily: 'var(--font-dm-mono), monospace' }}
                    >
                      {key}
                    </span>
                    <span
                      className="text-[13px] font-bold tracking-[0.04em]"
                      style={{ color: 'var(--color-primary)', fontFamily: 'var(--font-dm-mono), monospace' }}
                    >
                      {value}
                    </span>
                  </div>
                ))}
              </div>

              {/* Panel footer */}
              <div
                className="flex items-center gap-2 px-5 py-3"
                style={{ background: 'var(--color-muted)', borderTop: '1px solid var(--color-border)' }}
              >
                <div
                  className="w-1.5 h-1.5 rounded-full animate-pulse-ring"
                  style={{ background: 'oklch(0.55 0.19 142)' }}
                />
                <span
                  className="text-[10px] tracking-[0.16em] uppercase text-muted-foreground"
                  style={{ fontFamily: 'var(--font-dm-mono), monospace' }}
                >
                  Inscrições abertas
                </span>
              </div>
            </div>
          </div>
        </div>
      </section>

      {/* ── Separator ticker ────────────────────────────────────────────── */}
      <div
        className="flex items-center overflow-hidden"
        style={{ borderTop: '1px solid var(--color-border)', borderBottom: '1px solid var(--color-border)' }}
      >
        {TICKER.map((word, i) => (
          <div key={i} className="flex items-center flex-shrink-0">
            <span
              className="px-5 py-3 text-[10px] font-bold tracking-[0.24em] uppercase text-muted-foreground"
              style={{ fontFamily: 'var(--font-barlow-condensed), sans-serif' }}
            >
              {word}
            </span>
            <span style={{ color: 'var(--color-primary)', fontSize: '5px', flexShrink: 0 }}>◆</span>
          </div>
        ))}
      </div>

      {/* ── Benefits manifest ───────────────────────────────────────────── */}
      <section className="px-8 lg:px-16 py-24">
        <div className="max-w-7xl mx-auto">

          {/* Section label */}
          <div className="flex items-center gap-5 mb-16">
            <div className="w-8 h-[2px]" style={{ background: 'var(--color-primary)' }} />
            <span
              className="text-[10px] font-bold tracking-[0.26em] uppercase"
              style={{ color: 'var(--color-primary)', fontFamily: 'var(--font-dm-mono), monospace' }}
            >
              Por que vender na OXHUB
            </span>
          </div>

          {/* Numbered rows */}
          {BENEFITS.map(({ number, icon: Icon, title, description }, i) => (
            <div
              key={title}
              className="grid lg:grid-cols-[72px_1fr_1.4fr] gap-6 lg:gap-12 py-10 items-start animate-slide-up"
              style={{
                borderTop: '1px solid var(--color-border)',
                borderBottom: i === BENEFITS.length - 1 ? '1px solid var(--color-border)' : 'none',
                animationDelay: `${i * 0.1}s`,
              }}
            >
              {/* Big muted number */}
              <div
                className="font-black leading-none select-none"
                style={{
                  fontFamily: 'var(--font-dm-mono), monospace',
                  fontSize: '2.8rem',
                  color: 'color-mix(in oklch, var(--color-primary) 22%, transparent)',
                }}
              >
                {number}
              </div>

              {/* Icon + title */}
              <div className="flex items-start gap-4">
                <div
                  className="w-10 h-10 flex items-center justify-center flex-shrink-0"
                  style={{
                    background: 'color-mix(in oklch, var(--color-primary) 9%, transparent)',
                    border: '1px solid color-mix(in oklch, var(--color-primary) 22%, transparent)',
                  }}
                >
                  <Icon className="h-4 w-4" style={{ color: 'var(--color-primary)' }} />
                </div>
                <h3 className="font-display text-[1.7rem] leading-[1.0] mt-1.5 text-foreground">
                  {title.toUpperCase()}
                </h3>
              </div>

              {/* Description */}
              <p className="text-[0.9rem] leading-relaxed text-muted-foreground">
                {description}
              </p>
            </div>
          ))}
        </div>
      </section>

      {/* ── Final CTA ───────────────────────────────────────────────────── */}
      <section
        className="relative px-8 py-28 overflow-hidden"
        style={{ borderTop: '1px solid var(--color-border)', background: 'var(--color-card)' }}
      >
        {/* Ambient glow */}
        <div
          className="absolute inset-0 flex items-center justify-center pointer-events-none"
          style={{ filter: 'blur(80px)' }}
        >
          <div
            className="w-[500px] h-[250px] rounded-full"
            style={{ background: 'color-mix(in oklch, var(--color-primary) 8%, transparent)' }}
          />
        </div>

        <div className="relative max-w-3xl mx-auto text-center space-y-8">
          <p
            className="text-[10px] font-bold tracking-[0.26em] uppercase"
            style={{ color: 'var(--color-primary)', fontFamily: 'var(--font-dm-mono), monospace' }}
          >
            Comece agora — gratuito
          </p>
          <h2
            className="font-display leading-[1.0] text-foreground"
            style={{ fontSize: 'clamp(2.6rem, 5vw, 4.5rem)' }}
          >
            PRONTO PARA VENDER NA PLATAFORMA?
          </h2>
          <p className="text-muted-foreground" style={{ fontSize: '0.95rem' }}>
            O cadastro é gratuito e a aprovação leva menos de 24 horas.
          </p>
          <Button size="lg" asChild>
            <Link href="/cadastro">
              Criar minha loja agora
              <ArrowRight className="ml-2 h-4 w-4" />
            </Link>
          </Button>
        </div>
      </section>

      {/* ── Footer ──────────────────────────────────────────────────────── */}
      <footer
        className="px-8 py-4 flex items-center justify-between"
        style={{ borderTop: '1px solid var(--color-border)', background: 'var(--color-card)' }}
      >
        <div className="flex items-center gap-2">
          <div className="w-5 h-5 flex items-center justify-center" style={{ background: 'var(--color-primary)' }}>
            <span
              className="font-bold text-[7px]"
              style={{ color: 'var(--color-primary-foreground)', fontFamily: 'var(--font-dm-mono), monospace' }}
            >
              OX
            </span>
          </div>
          <span className="text-xs text-muted-foreground">
            © {new Date().getFullYear()} OXHUB · Portal do Fornecedor
          </span>
        </div>
        <Link
          href="/cadastro"
          className="text-xs transition-opacity hover:opacity-70"
          style={{ color: 'var(--color-primary)' }}
        >
          Registar loja →
        </Link>
      </footer>
    </div>
  );
}
