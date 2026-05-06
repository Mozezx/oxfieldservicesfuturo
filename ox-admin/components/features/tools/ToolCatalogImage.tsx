'use client'

import Image from 'next/image'
import { shouldOptimizeRemoteImage } from '@/lib/utils/remoteImage'
import { cn } from '@/lib/utils/cn'

/**
 * Wikimedia / CDNs externos falham frequentemente no proxy `/_next/image` em hosting (Render).
 * Só usamos `next/image` para Supabase Storage; resto é `<img>` direto (sem `/_next/image`).
 */
export function ToolCatalogImage(props: {
  src: string
  alt: string
  fill?: boolean
  className?: string
  sizes?: string
}) {
  const { src, alt, fill, className, sizes } = props

  if (shouldOptimizeRemoteImage(src)) {
    return (
      <Image src={src} alt={alt} fill={fill} className={className} sizes={sizes} />
    )
  }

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
