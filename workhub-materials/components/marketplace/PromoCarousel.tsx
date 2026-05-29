'use client';

import { useState, useEffect, useCallback } from 'react';
import Image from 'next/image';
import Link from 'next/link';
import { CaretLeft, CaretRight } from '@phosphor-icons/react';
import { motion, AnimatePresence } from 'framer-motion';

/* OX Design System palette:
 * surface #111827 | bg #0A0F1E | teal #14B8C8
 * success #22C55E | warning #F59E0B | info #3B82F6 | error #EF4444
 */

interface Slide {
  id: string;
  category: string;
  title: string;
  subtitle: string;
  discount: number;
  href: string;
  image: string;
  accent: string;
}

const SLIDES: Slide[] = [
  {
    id: 'jardim',
    category: 'Jardim & Exterior',
    title: 'Jardim, Varanda\ne Área Exterior',
    subtitle: 'Móveis de jardim, grelhadores e decoração exterior',
    discount: 30,
    href: '/categoria/jardim-exterior',
    image: 'https://picsum.photos/seed/garden-patio/1000/500',
    accent: '#22C55E',
  },
  {
    id: 'ferramentas',
    category: 'Ferramentas Profissionais',
    title: 'Ferramentas\nPara Profissionais',
    subtitle: 'Berbequins, rebarbadoras e acessórios de alta performance',
    discount: 25,
    href: '/categoria/ferramentas',
    image: 'https://picsum.photos/seed/power-drill-site/1000/500',
    accent: '#14B8C8',
  },
  {
    id: 'eletrica',
    category: 'Material Elétrico',
    title: 'Eletricidade\ne Iluminação LED',
    subtitle: 'Cabos, disjuntores, interruptores e luminárias',
    discount: 20,
    href: '/categoria/eletrica',
    image: 'https://picsum.photos/seed/electrical-lights/1000/500',
    accent: '#F59E0B',
  },
  {
    id: 'tinta',
    category: 'Tintas & Vernizes',
    title: 'Cores Para\na Sua Obra',
    subtitle: 'Tintas interiores, exteriores, primários e vernizes',
    discount: 15,
    href: '/categoria/tinta-revestimento',
    image: 'https://picsum.photos/seed/paint-brushwork/1000/500',
    accent: '#3B82F6',
  },
];

const SWIPE_THRESHOLD = 8000;

export function PromoCarousel() {
  const [[current, direction], setPage] = useState([0, 0]);
  const [paused, setPaused] = useState(false);

  const slide = SLIDES[current];

  const paginate = useCallback((dir: number) => {
    setPage(([prev]) => [
      (prev + dir + SLIDES.length) % SLIDES.length,
      dir,
    ]);
  }, []);

  const goTo = useCallback((idx: number) => {
    setPage(([prev]) => [idx, idx > prev ? 1 : -1]);
  }, []);

  useEffect(() => {
    if (paused) return;
    const id = setInterval(() => paginate(1), 5500);
    return () => clearInterval(id);
  }, [paused, paginate, current]);

  const variants = {
    enter: (dir: number) => ({ x: dir > 0 ? '100%' : '-100%', opacity: 0.4 }),
    center: { x: 0, opacity: 1 },
    exit: (dir: number) => ({ x: dir < 0 ? '100%' : '-100%', opacity: 0.4 }),
  };

  const transition = { duration: 0.52, ease: [0.25, 0.46, 0.45, 0.94] as const };

  return (
    <div
      className="relative select-none"
      onMouseEnter={() => setPaused(true)}
      onMouseLeave={() => setPaused(false)}
    >
      {/* ── Card ─────────────────────────────────────────────────────── */}
      <div
        className="relative overflow-hidden"
        style={{ borderRadius: 'var(--radius-xl)', height: '390px' }}
      >
        <AnimatePresence initial={false} custom={direction} mode="sync">
          <motion.div
            key={current}
            custom={direction}
            variants={variants}
            initial="enter"
            animate="center"
            exit="exit"
            transition={transition}
            drag="x"
            dragConstraints={{ left: 0, right: 0 }}
            dragElastic={0.15}
            onDragEnd={(_, { offset, velocity }) => {
              const power = Math.abs(offset.x) * Math.abs(velocity.x);
              if (power > SWIPE_THRESHOLD) paginate(offset.x < 0 ? 1 : -1);
            }}
            className="absolute inset-0 cursor-grab active:cursor-grabbing"
          >
            {/* Grid: image left | text right */}
            <div
              className="grid h-full"
              style={{ gridTemplateColumns: '58fr 42fr' }}
            >
              {/* ── Image column ─────────────────────────────────────── */}
              <div className="relative overflow-hidden">
                <Image
                  src={slide.image}
                  alt={slide.title.replace('\n', ' ')}
                  fill
                  className="object-cover"
                  priority
                  draggable={false}
                />
              </div>

              {/* ── Text column ──────────────────────────────────────── */}
              <div className="flex flex-col justify-center gap-5 px-10 py-10 bg-card">
                {/* Category overline */}
                <p
                  style={{
                    fontFamily: 'var(--font-dm-mono)',
                    fontSize: '0.62rem',
                    letterSpacing: '0.28em',
                    textTransform: 'uppercase',
                    color: slide.accent,
                  }}
                >
                  {slide.category}
                </p>

                {/* Title */}
                <h2
                  className="text-foreground whitespace-pre-line"
                  style={{
                    fontFamily: 'var(--font-barlow-condensed)',
                    fontWeight: 900,
                    fontStyle: 'italic',
                    fontSize: 'clamp(1.8rem, 3.5vw, 2.8rem)',
                    lineHeight: 0.92,
                    letterSpacing: '-0.02em',
                    textTransform: 'uppercase',
                  }}
                >
                  {slide.title}
                </h2>

                {/* Discount badge */}
                <div
                  className="inline-flex flex-col items-start py-3 px-4 w-fit"
                  style={{
                    background: slide.accent,
                    borderRadius: 'var(--radius-md)',
                  }}
                >
                  <span
                    className="text-white/80 leading-none"
                    style={{
                      fontFamily: 'var(--font-dm-mono)',
                      fontSize: '0.6rem',
                      letterSpacing: '0.12em',
                      textTransform: 'uppercase',
                    }}
                  >
                    até
                  </span>
                  <span
                    className="text-white leading-none"
                    style={{
                      fontFamily: 'var(--font-barlow-condensed)',
                      fontWeight: 900,
                      fontStyle: 'italic',
                      fontSize: '2.8rem',
                      letterSpacing: '-0.03em',
                    }}
                  >
                    {slide.discount}%
                  </span>
                  <span
                    className="text-white/80 leading-none"
                    style={{
                      fontFamily: 'var(--font-dm-mono)',
                      fontSize: '0.6rem',
                      letterSpacing: '0.06em',
                      textTransform: 'uppercase',
                    }}
                  >
                    de desconto
                  </span>
                </div>

                {/* Subtitle */}
                <p
                  className="text-muted-foreground text-sm leading-relaxed max-w-[260px]"
                >
                  {slide.subtitle}
                </p>

                {/* CTA link */}
                <Link
                  href={slide.href}
                  className="inline-flex items-center gap-2 w-fit group transition-colors duration-150"
                  style={{
                    fontFamily: 'var(--font-barlow-condensed)',
                    fontWeight: 700,
                    fontSize: '0.8rem',
                    letterSpacing: '0.1em',
                    color: slide.accent,
                  }}
                >
                  VER PROMOÇÃO
                  <CaretRight
                    weight="bold"
                    className="h-4 w-4 group-hover:translate-x-1 transition-transform duration-150"
                  />
                </Link>
              </div>
            </div>
          </motion.div>
        </AnimatePresence>

        {/* ── Navigation arrows ────────────────────────────────────── */}
        <button
          onClick={() => paginate(-1)}
          aria-label="Slide anterior"
          className="absolute left-4 top-1/2 -translate-y-1/2 z-20 h-10 w-10 rounded-full bg-black/40 hover:bg-black/65 backdrop-blur-md flex items-center justify-center text-white transition-all duration-150 border border-white/10 hover:border-white/25 hover:scale-105"
        >
          <CaretLeft weight="bold" className="h-4 w-4" />
        </button>
        <button
          onClick={() => paginate(1)}
          aria-label="Próximo slide"
          className="absolute right-4 top-1/2 -translate-y-1/2 z-20 h-10 w-10 rounded-full bg-black/40 hover:bg-black/65 backdrop-blur-md flex items-center justify-center text-white transition-all duration-150 border border-white/10 hover:border-white/25 hover:scale-105"
        >
          <CaretRight weight="bold" className="h-4 w-4" />
        </button>

        {/* ── Slide counter (top-right) ─────────────────────────── */}
        <div
          className="absolute top-4 right-4 z-20 px-2.5 py-1 bg-black/40 backdrop-blur-md border border-white/10"
          style={{
            borderRadius: 'var(--radius-sm)',
            fontFamily: 'var(--font-dm-mono)',
            fontSize: '0.6rem',
            color: 'rgba(255,255,255,0.6)',
            letterSpacing: '0.1em',
          }}
        >
          {String(current + 1).padStart(2, '0')} / {String(SLIDES.length).padStart(2, '0')}
        </div>
      </div>

      {/* ── Dot indicators ──────────────────────────────────────────── */}
      <div className="flex items-center justify-center gap-2 mt-4">
        {SLIDES.map((s, i) => (
          <button
            key={s.id}
            onClick={() => goTo(i)}
            aria-label={`Ir para slide ${i + 1}`}
            className="h-1.5 rounded-full transition-all duration-350 cursor-pointer"
            style={{
              width: i === current ? '28px' : '6px',
              background: i === current ? slide.accent : 'var(--color-muted-foreground)',
            }}
          />
        ))}
      </div>
    </div>
  );
}
