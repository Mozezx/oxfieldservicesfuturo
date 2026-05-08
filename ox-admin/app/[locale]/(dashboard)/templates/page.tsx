import { Suspense } from 'react'
import { TemplatesPageClient } from './TemplatesPageClient'
import { Skeleton } from '@/components/ui/Skeleton'

function Fallback() {
  return (
    <div className="p-6 space-y-4 max-w-6xl mx-auto">
      <Skeleton className="h-10 w-64" />
      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-4">
        <Skeleton className="h-40 rounded-card" />
        <Skeleton className="h-40 rounded-card" />
        <Skeleton className="h-40 rounded-card" />
      </div>
    </div>
  )
}

export default function TemplatesPage() {
  return (
    <Suspense fallback={<Fallback />}>
      <TemplatesPageClient />
    </Suspense>
  )
}
