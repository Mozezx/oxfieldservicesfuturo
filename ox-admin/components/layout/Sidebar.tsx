'use client'

import { Link } from '@/i18n/navigation'
import Image from 'next/image'
import { LogOut } from 'lucide-react'
import { useTranslations } from 'next-intl'
import { cn } from '@/lib/utils/cn'
import { signOut } from '@/lib/auth'
import { useState } from 'react'
import { DashboardNavLinks } from './DashboardNavLinks'

export function Sidebar() {
  const t = useTranslations('nav')
  const [collapsed, setCollapsed] = useState(true)

  return (
    <aside
      onMouseEnter={() => setCollapsed(false)}
      onMouseLeave={() => setCollapsed(true)}
      className={cn(
        'hidden h-screen flex-col border-r border-divider bg-primary transition-all duration-300 md:flex',
        collapsed ? 'w-16' : 'w-60',
      )}
    >
      <div className="flex h-16 shrink-0 items-center justify-center border-b border-divider px-2">
        <Link href="/" aria-label={t('brand')}>
          <Image
            src="/logo.webp"
            alt={t('brand')}
            width={collapsed ? 64 : 190}
            height={collapsed ? 42 : 52}
            className={cn(
              'w-auto object-contain transition-all duration-300',
              collapsed ? 'h-10' : 'h-12',
            )}
            priority
          />
        </Link>
      </div>

      <DashboardNavLinks collapsed={collapsed} />

      <div className="border-t border-divider px-2 pb-4 pt-4">
        <form action={signOut}>
          <button
            type="submit"
            className={cn(
              'flex w-full items-center gap-3 rounded-lg px-3 py-2.5 text-sm text-text-secondary transition-colors hover:bg-error/10 hover:text-error',
              collapsed && 'justify-center',
            )}
          >
            <LogOut className="h-5 w-5 flex-shrink-0" aria-hidden />
            {!collapsed && <span>{t('logout')}</span>}
          </button>
        </form>
      </div>
    </aside>
  )
}
