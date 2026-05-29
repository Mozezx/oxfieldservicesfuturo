'use client';

import { useForm } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';
import { useMutation } from '@tanstack/react-query';
import { registerSupplier } from '@/lib/api';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { toast } from 'sonner';
import { useRouter } from 'next/navigation';
import Link from 'next/link';
import { ArrowRight, Package, ShoppingBag, DollarSign, CheckCircle2 } from 'lucide-react';

const schema = z.object({
  companyName: z.string().min(2, 'Nome obrigatório'),
  email: z.string().email('Email inválido'),
  vatNumber: z.string().optional(),
  phone: z.string().optional(),
  address: z.string().optional(),
  city: z.string().optional(),
  description: z.string().optional(),
});

type FormData = z.infer<typeof schema>;

const PERKS = [
  {
    icon: Package,
    label: 'Gestão de catálogo',
    desc: 'Cadastre e organize todo o seu portfólio de materiais de construção.',
  },
  {
    icon: ShoppingBag,
    label: 'Pedidos em tempo real',
    desc: 'Receba notificações e atualize status de pedidos instantaneamente.',
  },
  {
    icon: DollarSign,
    label: 'Repasses automáticos',
    desc: 'Receba suas vendas automaticamente via Stripe Connect.',
  },
];

const STATS = [
  { value: '100%', label: 'Digital' },
  { value: '<24h', label: 'Aprovação' },
  { value: '0€', label: 'Setup' },
];

export default function CadastroPage() {
  const router = useRouter();
  const {
    register,
    handleSubmit,
    formState: { errors },
  } = useForm<FormData>({ resolver: zodResolver(schema) });

  const mutation = useMutation({
    mutationFn: registerSupplier,
    onSuccess: () => {
      toast.success('Cadastro enviado! Aguarde aprovação do administrador.');
      router.push('/dashboard');
    },
    onError: (err: any) =>
      toast.error(err?.response?.data?.message ?? 'Erro ao cadastrar'),
  });

  return (
    <div className="min-h-screen flex">

      {/* ── Left panel — sempre dark ──────────────────────────────────────── */}
      <div
        className="hidden lg:flex w-[460px] flex-col justify-between p-12 relative overflow-hidden flex-shrink-0 animate-slide-in-left"
        style={{
          background: 'oklch(0.09 0.028 264)',
          backgroundImage: `
            linear-gradient(oklch(1 0 0 / 2%) 1px, transparent 1px),
            linear-gradient(90deg, oklch(1 0 0 / 2%) 1px, transparent 1px)
          `,
          backgroundSize: '40px 40px',
        }}
      >
        {/* Decorative "OX" oversized bg art */}
        <div
          className="absolute -right-8 bottom-[-2rem] leading-none pointer-events-none select-none font-black"
          style={{
            fontFamily: 'var(--font-barlow-condensed), sans-serif',
            fontSize: '20rem',
            color: 'oklch(1 0 0 / 0.022)',
            letterSpacing: '-0.04em',
          }}
        >
          OX
        </div>

        {/* Teal accent gradient line on right edge */}
        <div
          className="absolute right-0 top-0 bottom-0 w-[2px]"
          style={{
            background:
              'linear-gradient(to bottom, transparent 0%, oklch(0.72 0.128 209) 35%, oklch(0.72 0.128 209) 65%, transparent 100%)',
          }}
        />

        {/* Top: Logo */}
        <div className="relative z-10 flex items-center gap-3">
          <div
            className="w-10 h-10 flex items-center justify-center flex-shrink-0"
            style={{ background: 'oklch(0.72 0.128 209)' }}
          >
            <span
              className="font-bold text-[13px] tracking-tight"
              style={{
                color: 'oklch(1 0 0)',
                fontFamily: 'var(--font-dm-mono), monospace',
              }}
            >
              OX
            </span>
          </div>
          <div className="flex flex-col leading-none">
            <span
              className="text-[13px] font-bold tracking-[0.16em] uppercase"
              style={{ color: 'oklch(0.96 0.004 264)', fontFamily: 'var(--font-barlow), sans-serif' }}
            >
              OXHUB
            </span>
            <span
              className="text-[9px] tracking-[0.16em] uppercase mt-[3px]"
              style={{ color: 'oklch(0.72 0.128 209)' }}
            >
              Supplier Portal
            </span>
          </div>
        </div>

        {/* Middle: headline + stats + perks */}
        <div className="relative z-10 space-y-9">

          {/* Label + Headline */}
          <div>
            <p
              className="text-[10px] font-bold tracking-[0.24em] uppercase mb-4"
              style={{ color: 'oklch(0.72 0.128 209)', fontFamily: 'var(--font-dm-mono), monospace' }}
            >
              Portal do Fornecedor
            </p>
            <h1
              className="font-display leading-[1.04] text-[2.85rem]"
              style={{ color: 'oklch(0.96 0.004 264)' }}
            >
              COMECE A VENDER{' '}
              <span style={{ color: 'oklch(0.72 0.128 209)' }}>NA PLATAFORMA</span>{' '}
              OXHUB
            </h1>
            <p
              className="text-[0.875rem] mt-4 leading-relaxed max-w-[300px]"
              style={{ color: 'oklch(0.55 0.012 264)' }}
            >
              Portal exclusivo para fornecedores de materiais de construção na Bélgica.
              Gerencie tudo em um só lugar.
            </p>
          </div>

          {/* Stats bar */}
          <div
            className="flex"
            style={{ border: '1px solid oklch(1 0 0 / 8%)' }}
          >
            {STATS.map(({ value, label }, i) => (
              <div
                key={label}
                className="flex-1 px-4 py-3 text-center"
                style={{
                  borderRight: i < STATS.length - 1 ? '1px solid oklch(1 0 0 / 8%)' : 'none',
                }}
              >
                <p
                  className="text-[1.35rem] font-black leading-none"
                  style={{
                    color: 'oklch(0.72 0.128 209)',
                    fontFamily: 'var(--font-dm-mono), monospace',
                  }}
                >
                  {value}
                </p>
                <p
                  className="text-[9px] tracking-[0.15em] uppercase mt-1.5"
                  style={{ color: 'oklch(0.50 0.010 264)' }}
                >
                  {label}
                </p>
              </div>
            ))}
          </div>

          {/* Perks */}
          <div className="space-y-4">
            {PERKS.map(({ icon: Icon, label, desc }) => (
              <div key={label} className="flex items-start gap-3.5">
                <div
                  className="w-8 h-8 flex items-center justify-center flex-shrink-0 mt-0.5"
                  style={{
                    background: 'oklch(0.72 0.128 209 / 0.10)',
                    border: '1px solid oklch(0.72 0.128 209 / 0.22)',
                  }}
                >
                  <Icon className="h-3.5 w-3.5" style={{ color: 'oklch(0.72 0.128 209)' }} />
                </div>
                <div>
                  <p
                    className="text-[13px] font-semibold leading-snug"
                    style={{ color: 'oklch(0.88 0.006 264)' }}
                  >
                    {label}
                  </p>
                  <p
                    className="text-[12px] leading-snug mt-0.5"
                    style={{ color: 'oklch(0.50 0.010 264)' }}
                  >
                    {desc}
                  </p>
                </div>
              </div>
            ))}
          </div>
        </div>

        {/* Bottom */}
        <p
          className="relative z-10 text-[11px]"
          style={{ color: 'oklch(0.36 0.008 264)' }}
        >
          © 2025 OXHUB · Portal do Fornecedor
        </p>
      </div>

      {/* ── Right: form ──────────────────────────────────────────────────── */}
      <div
        className="flex-1 flex items-center justify-center p-8 relative"
        style={{ background: 'var(--page-bg)' }}
      >
        {/* Subtle fine grid */}
        <div
          className="absolute inset-0 pointer-events-none"
          style={{
            backgroundImage: `
              linear-gradient(oklch(0 0 0 / 1.2%) 1px, transparent 1px),
              linear-gradient(90deg, oklch(0 0 0 / 1.2%) 1px, transparent 1px)
            `,
            backgroundSize: '20px 20px',
          }}
        />

        <div className="relative w-full max-w-[460px] space-y-7 animate-slide-up">

          {/* Mobile logo */}
          <div className="flex items-center gap-3 lg:hidden">
            <div
              className="w-8 h-8 flex items-center justify-center"
              style={{ background: 'var(--color-primary)' }}
            >
              <span
                className="font-bold text-[10px]"
                style={{
                  color: 'var(--color-primary-foreground)',
                  fontFamily: 'var(--font-dm-mono), monospace',
                }}
              >
                OX
              </span>
            </div>
            <div className="flex flex-col leading-none">
              <span className="text-[11px] font-bold tracking-[0.14em] uppercase">OXHUB</span>
              <span className="text-[8px] tracking-[0.12em] uppercase text-muted-foreground mt-[2px]">
                Supplier
              </span>
            </div>
          </div>

          {/* Step indicator */}
          <div className="flex items-center gap-3">
            <div
              className="flex items-center gap-2 px-3 py-1.5 flex-shrink-0"
              style={{
                background: 'color-mix(in oklch, var(--color-primary) 10%, transparent)',
                border: '1px solid color-mix(in oklch, var(--color-primary) 28%, transparent)',
              }}
            >
              <span
                className="text-[10px] font-black tracking-[0.18em] uppercase"
                style={{ color: 'var(--color-primary)', fontFamily: 'var(--font-dm-mono), monospace' }}
              >
                ETAPA 01
              </span>
            </div>
            <div className="flex-1 h-px" style={{ background: 'var(--color-border)' }} />
            <span
              className="text-[10px] tracking-[0.12em] uppercase flex-shrink-0"
              style={{ color: 'var(--color-muted-foreground)', fontFamily: 'var(--font-dm-mono), monospace' }}
            >
              Dados da empresa
            </span>
          </div>

          {/* Form header */}
          <div className="space-y-1.5">
            <h2 className="font-display text-[2rem] leading-none text-foreground">
              Registar minha loja
            </h2>
            <p className="text-sm text-muted-foreground leading-relaxed">
              Preencha os dados da sua empresa. Após aprovação, você poderá vender na OXHUB.
            </p>
          </div>

          {/* Form */}
          <form
            onSubmit={handleSubmit((data: FormData) => mutation.mutate(data))}
            className="space-y-4"
          >
            {/* Nome */}
            <div className="space-y-1.5">
              <label
                className="text-[10px] font-bold tracking-[0.16em] uppercase flex gap-1"
                style={{ color: 'var(--color-muted-foreground)', fontFamily: 'var(--font-dm-mono), monospace' }}
              >
                Nome da empresa
                <span style={{ color: 'var(--color-primary)' }}>*</span>
              </label>
              <Input {...register('companyName')} placeholder="Ex: Materiais Silva & Cia" />
              {errors.companyName && (
                <p className="text-xs text-destructive">{errors.companyName.message}</p>
              )}
            </div>

            {/* Email */}
            <div className="space-y-1.5">
              <label
                className="text-[10px] font-bold tracking-[0.16em] uppercase flex gap-1"
                style={{ color: 'var(--color-muted-foreground)', fontFamily: 'var(--font-dm-mono), monospace' }}
              >
                Email de contato
                <span style={{ color: 'var(--color-primary)' }}>*</span>
              </label>
              <Input {...register('email')} type="email" placeholder="loja@exemplo.be" />
              {errors.email && (
                <p className="text-xs text-destructive">{errors.email.message}</p>
              )}
            </div>

            {/* BTW + Phone */}
            <div className="grid grid-cols-2 gap-3">
              <div className="space-y-1.5">
                <label
                  className="text-[10px] font-bold tracking-[0.16em] uppercase"
                  style={{ color: 'var(--color-muted-foreground)', fontFamily: 'var(--font-dm-mono), monospace' }}
                >
                  Número BTW
                </label>
                <Input {...register('vatNumber')} placeholder="BE0123456789" />
              </div>
              <div className="space-y-1.5">
                <label
                  className="text-[10px] font-bold tracking-[0.16em] uppercase"
                  style={{ color: 'var(--color-muted-foreground)', fontFamily: 'var(--font-dm-mono), monospace' }}
                >
                  Telefone
                </label>
                <Input {...register('phone')} placeholder="+32 xxx xx xx xx" />
              </div>
            </div>

            {/* Address + City */}
            <div className="grid grid-cols-2 gap-3">
              <div className="space-y-1.5">
                <label
                  className="text-[10px] font-bold tracking-[0.16em] uppercase"
                  style={{ color: 'var(--color-muted-foreground)', fontFamily: 'var(--font-dm-mono), monospace' }}
                >
                  Endereço
                </label>
                <Input {...register('address')} placeholder="Rua, número" />
              </div>
              <div className="space-y-1.5">
                <label
                  className="text-[10px] font-bold tracking-[0.16em] uppercase"
                  style={{ color: 'var(--color-muted-foreground)', fontFamily: 'var(--font-dm-mono), monospace' }}
                >
                  Cidade
                </label>
                <Input {...register('city')} placeholder="Ex: Bruxelas" />
              </div>
            </div>

            {/* Description */}
            <div className="space-y-1.5">
              <label
                className="text-[10px] font-bold tracking-[0.16em] uppercase"
                style={{ color: 'var(--color-muted-foreground)', fontFamily: 'var(--font-dm-mono), monospace' }}
              >
                Descrição da loja
              </label>
              <Input
                {...register('description')}
                placeholder="Breve descrição dos seus produtos e serviços"
              />
            </div>

            {/* Notice */}
            <div
              className="flex items-start gap-3 p-3.5"
              style={{
                background: 'color-mix(in oklch, var(--color-primary) 7%, transparent)',
                border: '1px solid color-mix(in oklch, var(--color-primary) 20%, transparent)',
              }}
            >
              <CheckCircle2
                className="h-3.5 w-3.5 flex-shrink-0 mt-0.5"
                style={{ color: 'var(--color-primary)' }}
              />
              <p
                className="text-[12px] leading-snug"
                style={{ color: 'var(--color-muted-foreground)' }}
              >
                O cadastro é gratuito. A aprovação leva menos de 24 horas e você será notificado por email.
              </p>
            </div>

            <Button type="submit" className="w-full h-11" disabled={mutation.isPending}>
              {mutation.isPending ? (
                'Enviando...'
              ) : (
                <span className="flex items-center gap-2">
                  Enviar cadastro
                  <ArrowRight className="h-4 w-4" />
                </span>
              )}
            </Button>

            <p className="text-center text-sm text-muted-foreground">
              Já tem uma loja?{' '}
              <Link
                href="/dashboard"
                className="font-medium transition-opacity hover:opacity-80"
                style={{ color: 'var(--color-primary)' }}
              >
                Aceder ao painel
              </Link>
            </p>
          </form>
        </div>
      </div>
    </div>
  );
}
