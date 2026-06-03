import { Suspense } from 'react'
import { CatalogPageClient, CatalogPageFallback } from './CatalogPageClient'

export default function StoreWorkerCatalogPage() {
  return (
    <Suspense fallback={<CatalogPageFallback />}>
      <CatalogPageClient />
    </Suspense>
  )
}
