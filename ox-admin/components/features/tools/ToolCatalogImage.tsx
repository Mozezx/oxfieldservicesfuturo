'use client'

import { cn } from '@/lib/utils/cn'

/**
 * Imagens do catálogo (Wikimedia, Unsplash, Supabase público, etc.) nunca passam por
 * `next/image` / `/_next/image` — no Render o proxy remoto costuma devolver 400 a Wikimedia.
 * Usamos sempre `<img>` com URL absoluta.
 */
export function ToolCatalogImage(props: {
  src: string
  alt: string
  fill?: boolean
  className?: string
  /** Ignorado — mantido por compatibilidade com chamadas antigas */
  sizes?: string
}) {
  const { src, alt, fill, className } = props

  if (fill) {
    return (
      <img
        src={src}
        alt={alt}
        className={cn('absolute inset-0 h-full w-full', className)}
        loading="lazy"
        decoding="async"
      />
    )
  }

  return <img src={src} alt={alt} className={className} loading="lazy" decoding="async" />
}
