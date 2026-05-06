/**
 * O `next/image` optimiza remotes no servidor. Hosts como Wikimedia ou CDNs
 * genéricos podem responder 403/429 a IPs de hosting → `/_next/image` devolve 400.
 * Imagens no Supabase Storage podem ser optimizadas; o resto passa direto no browser.
 */
export function shouldOptimizeRemoteImage(src: string | null | undefined): boolean {
  if (!src?.trim()) return false
  try {
    const { hostname } = new URL(src)
    return hostname.endsWith('.supabase.co')
  } catch {
    return false
  }
}
