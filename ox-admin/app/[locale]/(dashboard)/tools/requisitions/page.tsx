import { Suspense } from 'react'
import { RequisitionsPageClient, RequisitionsPageFallback } from './RequisitionsPageClient'

export default function RequisitionsPage() {
  return (
    <Suspense fallback={<RequisitionsPageFallback />}>
      <RequisitionsPageClient />
    </Suspense>
  )
}
