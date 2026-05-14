'use client'

import { SessionBootstrap } from '@/components/providers/SessionBootstrap'
import { Sidebar } from '@/components/layout/Sidebar'
import { MobileDrawer } from '@/components/layout/MobileDrawer'
import { MobileNavProvider } from '@/components/layout/MobileNavContext'

export function DashboardLayoutClient({ children }: { children: React.ReactNode }) {
  return (
    <MobileNavProvider>
      <div className="flex h-screen overflow-hidden bg-sidebar-bg">
        <SessionBootstrap />
        <Sidebar />
        <MobileDrawer />
        <main className="min-w-0 flex-1 overflow-y-auto bg-content-bg text-text-primary">{children}</main>
      </div>
    </MobileNavProvider>
  )
}
