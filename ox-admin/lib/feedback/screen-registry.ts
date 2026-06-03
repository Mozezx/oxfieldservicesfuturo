/**
 * Mapeia o pathname atual (URL do browser) para o ficheiro de código da página
 * (App Router), para que cada feedback diga exatamente onde olhar no repositório.
 *
 * Mantém este mapa alinhado com `ox-admin/app/[locale]/...`. Padrões com `:param`
 * casam qualquer segmento (ex.: `/projects/:id` casa `/projects/123`). Os route
 * groups `(auth)`/`(dashboard)` não aparecem na URL — só no caminho do ficheiro.
 */

const BASE = 'ox-admin/app/[locale]'

/** Locales suportados — removidos do pathname antes de casar a rota. */
const LOCALES = new Set(['pt', 'en', 'es', 'nl'])

/**
 * Ordenado: rotas literais ANTES das paramétricas no mesmo nível
 * (ex.: `/projects/new` antes de `/projects/:id`).
 */
const ROUTES: Record<string, string> = {
  '/': `${BASE}/(dashboard)/page.tsx`,
  '/login': `${BASE}/(auth)/login/page.tsx`,
  '/capture': `${BASE}/(dashboard)/capture/page.tsx`,
  '/clients': `${BASE}/(dashboard)/clients/page.tsx`,
  '/crews': `${BASE}/(dashboard)/crews/page.tsx`,
  '/feed': `${BASE}/(dashboard)/feed/page.tsx`,
  '/feedback': `${BASE}/(dashboard)/feedback/page.tsx`,
  '/inspectors': `${BASE}/(dashboard)/inspectors/page.tsx`,
  '/invoices': `${BASE}/(dashboard)/invoices/page.tsx`,
  '/invoices/new': `${BASE}/(dashboard)/invoices/new/page.tsx`,
  '/invoices/:id': `${BASE}/(dashboard)/invoices/[id]/page.tsx`,
  '/invoices/:id/edit': `${BASE}/(dashboard)/invoices/[id]/edit/page.tsx`,
  '/map': `${BASE}/(dashboard)/map/page.tsx`,
  '/marketplace/fornecedores': `${BASE}/(dashboard)/marketplace/fornecedores/page.tsx`,
  '/marketplace/pedidos': `${BASE}/(dashboard)/marketplace/pedidos/page.tsx`,
  '/marketplace/produtos': `${BASE}/(dashboard)/marketplace/produtos/page.tsx`,
  '/matching': `${BASE}/(dashboard)/matching/page.tsx`,
  '/matching/:projectId': `${BASE}/(dashboard)/matching/[projectId]/page.tsx`,
  '/notifications': `${BASE}/(dashboard)/notifications/page.tsx`,
  '/payments': `${BASE}/(dashboard)/payments/page.tsx`,
  '/projects': `${BASE}/(dashboard)/projects/page.tsx`,
  '/projects/new': `${BASE}/(dashboard)/projects/new/page.tsx`,
  '/projects/:id': `${BASE}/(dashboard)/projects/[id]/page.tsx`,
  '/settings': `${BASE}/(dashboard)/settings/page.tsx`,
  '/settings/notifications': `${BASE}/(dashboard)/settings/notifications/page.tsx`,
  '/settings/preferences': `${BASE}/(dashboard)/settings/preferences/page.tsx`,
  '/settings/webhooks': `${BASE}/(dashboard)/settings/webhooks/page.tsx`,
  '/skills': `${BASE}/(dashboard)/skills/page.tsx`,
  '/store-worker/catalog': `${BASE}/(dashboard)/store-worker/catalog/page.tsx`,
  '/store-worker/catalog/:id': `${BASE}/(dashboard)/store-worker/catalog/[id]/page.tsx`,
  '/store-worker/orders': `${BASE}/(dashboard)/store-worker/orders/page.tsx`,
  '/templates': `${BASE}/(dashboard)/templates/page.tsx`,
  '/tools': `${BASE}/(dashboard)/tools/page.tsx`,
  '/tools/new': `${BASE}/(dashboard)/tools/new/page.tsx`,
  '/tools/categories': `${BASE}/(dashboard)/tools/categories/page.tsx`,
  '/tools/requisitions': `${BASE}/(dashboard)/tools/requisitions/page.tsx`,
  '/tools/:id': `${BASE}/(dashboard)/tools/[id]/page.tsx`,
  '/workers': `${BASE}/(dashboard)/workers/page.tsx`,
  '/workers/:id': `${BASE}/(dashboard)/workers/[id]/page.tsx`,
}

/**
 * Resolve o ficheiro de código para um pathname (ex.: `/en/projects/123`).
 * Devolve `null` quando a rota é desconhecida ou pública sem mapeamento.
 */
export function screenFileForPath(pathname: string | null | undefined): string | null {
  if (!pathname) return null
  let segs = pathname.split('?')[0].split('/').filter(Boolean)
  if (segs.length && LOCALES.has(segs[0])) segs = segs.slice(1)
  for (const [pattern, file] of Object.entries(ROUTES)) {
    const pat = pattern.split('/').filter(Boolean)
    if (pat.length !== segs.length) continue
    let ok = true
    for (let i = 0; i < segs.length; i++) {
      if (pat[i].startsWith(':')) continue // parâmetro: casa qualquer segmento
      if (pat[i] !== segs[i]) {
        ok = false
        break
      }
    }
    if (ok) return file
  }
  return null
}
