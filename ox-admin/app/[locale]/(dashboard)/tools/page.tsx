import { Suspense } from 'react'
import { ToolsPageClient, ToolsPageFallback } from './ToolsPageClient'

export default function ToolsPage() {
  return (
    <Suspense fallback={<ToolsPageFallback />}>
      <ToolsPageClient />
    </Suspense>
  )
}
