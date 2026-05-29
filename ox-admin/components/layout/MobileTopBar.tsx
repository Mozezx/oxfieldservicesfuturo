'use client'

import { Menu } from 'lucide-react'
import { usePathname } from '@/i18n/navigation'
import { useTranslations } from 'next-intl'
import { DashboardBrand } from '@/components/layout/DashboardBrand'
import { useMobileNav } from '@/components/layout/MobileNavContext'
import { cn } from '@/lib/utils/cn'

function isFullBleedRoute(pathname: string): boolean {
  return pathname === '/map' || pathname.endsWith('/map')
}

export function MobileMenuButton({
  className,
  floating = false,
}: {
  className?: string
  floating?: boolean
}) {
  const { open } = useMobileNav()
  const t = useTranslations('nav')

  return (
    <button
      type="button"
      onClick={open}
      className={cn(
        'inline-flex min-h-10 min-w-10 shrink-0 items-center justify-center rounded-md p-2 transition-colors focus-visible:outline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-accent',
        floating
          ? 'rounded-card border border-sidebar-border bg-sidebar-bg/95 text-sidebar-fg-strong shadow-sm backdrop-blur-sm hover:bg-sidebar-hover'
          : 'text-sidebar-text hover:bg-sidebar-hover hover:text-sidebar-fg-strong',
        className,
      )}
      aria-label={t('openMenu')}
    >
      <Menu className="h-6 w-6" aria-hidden />
    </button>
  )
}

/** Barra superior mobile com menu — sempre visível em telas pequenas. */
export function MobileTopBar() {
  const pathname = usePathname()
  const fullBleed = isFullBleedRoute(pathname)

  if (fullBleed) {
    return (
      <div className="pointer-events-none fixed left-3 top-3 z-40 md:hidden">
        <div className="pointer-events-auto">
          <MobileMenuButton floating />
        </div>
      </div>
    )
  }

  return (
    <header className="header-topbar sticky top-0 z-30 flex h-14 shrink-0 items-center gap-2 border-b border-sidebar-border bg-sidebar-bg px-3 md:hidden">
      <MobileMenuButton />
      <DashboardBrand className="min-w-0 flex-1" />
    </header>
  )
}
