'use client'

import { Hammer, Package } from 'lucide-react'
import { cn } from '@/lib/utils/cn'

/**
 * Placeholder "designed" para ferramentas/produtos sem imagem (ou com imagem quebrada).
 * Em vez de uma caixa vazia, gera um mosaico com gradiente determinístico (derivado do
 * nome), um glifo grande de fundo e o monograma das iniciais. Funciona em light e dark
 * porque usa gradientes com alpha sobre `surface-hover` e cor de texto em HSL de luminância média.
 */
function hashHue(input: string): number {
  let h = 0
  for (let i = 0; i < input.length; i++) {
    h = (h << 5) - h + input.charCodeAt(i)
    h |= 0
  }
  return Math.abs(h) % 360
}

function initials(name: string): string {
  const parts = name.trim().split(/\s+/).filter(Boolean)
  if (parts.length === 0) return '—'
  if (parts.length === 1) return parts[0].slice(0, 2).toUpperCase()
  return (parts[0][0] + parts[parts.length - 1][0]).toUpperCase()
}

export function ToolMonogram({
  name,
  mode = 'checkout',
  className,
}: {
  name: string
  mode?: 'checkout' | 'store'
  className?: string
}) {
  const hue = hashHue(name || 'tool')
  const hue2 = (hue + 38) % 360
  const Glyph = mode === 'store' ? Package : Hammer

  return (
    <div
      className={cn(
        'absolute inset-0 flex items-center justify-center overflow-hidden bg-surface-hover',
        className,
      )}
      style={{
        backgroundImage: `radial-gradient(120% 120% at 15% 0%, hsl(${hue} 70% 55% / 0.22), transparent 55%), linear-gradient(135deg, hsl(${hue} 65% 50% / 0.16), hsl(${hue2} 65% 45% / 0.08))`,
      }}
      aria-hidden
    >
      {/* glifo grande de fundo, deslocado */}
      <Glyph
        className="absolute -right-3 -bottom-3 h-24 w-24 rotate-[-12deg]"
        strokeWidth={1.25}
        style={{ color: `hsl(${hue} 55% 52% / 0.18)` }}
      />
      {/* monograma */}
      <span
        className="relative select-none text-2xl font-bold tracking-tight"
        style={{ color: `hsl(${hue} 48% 52%)` }}
      >
        {initials(name)}
      </span>
    </div>
  )
}
