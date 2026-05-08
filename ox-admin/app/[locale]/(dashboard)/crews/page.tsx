import { Suspense } from 'react'
import { CrewsPageClient } from './CrewsPageClient'
import { Skeleton } from '@/components/ui/Skeleton'

function Fallback() {
  return (
    <div className="p-6 space-y-4 max-w-6xl mx-auto">
      <Skeleton className="h-10 w-64" />
      <div className="grid grid-cols-1 md:grid-cols-[280px_1fr] gap-4">
        <Skeleton className="h-96 rounded-card" />
        <Skeleton className="h-96 rounded-card" />
      </div>
    </div>
  )
}

export default function CrewsPage() {
  return (
    <Suspense fallback={<Fallback />}>
      <CrewsPageClient />
    </Suspense>
  )
}
