import { Suspense } from 'react'
import {
  RequisitionsPageClient,
  RequisitionsPageFallback,
} from '@/app/[locale]/(dashboard)/tools/requisitions/RequisitionsPageClient'

export default function StoreWorkerOrdersPage() {
  return (
    <Suspense fallback={<RequisitionsPageFallback />}>
      <RequisitionsPageClient />
    </Suspense>
  )
}
