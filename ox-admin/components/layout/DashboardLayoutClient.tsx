'use client'

import { SessionBootstrap } from '@/components/providers/SessionBootstrap'
import { Sidebar } from '@/components/layout/Sidebar'
import { MobileDrawer } from '@/components/layout/MobileDrawer'
import { MobileTopBar } from '@/components/layout/MobileTopBar'
import { MobileNavProvider } from '@/components/layout/MobileNavContext'
import { AgentChat } from '@/components/features/agent/AgentChat'

export function DashboardLayoutClient({ children }: { children: React.ReactNode }) {
  return (
    <MobileNavProvider>
      <div className="flex h-screen bg-sidebar-bg">
        <SessionBootstrap />
        <Sidebar />
        <MobileDrawer />
        <main className="flex min-h-0 min-w-0 flex-1 flex-col overflow-y-auto bg-content-bg text-text-primary">
          <MobileTopBar />
          {children}
        </main>
        <AgentChat />
      </div>
    </MobileNavProvider>
  )
}
