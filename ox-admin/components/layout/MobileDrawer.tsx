'use client'

import { motion, AnimatePresence } from 'framer-motion'
import { LogOut, X } from 'lucide-react'
import { useTranslations } from 'next-intl'
import { signOut } from '@/lib/auth'
import { cn } from '@/lib/utils/cn'
import { DashboardNavLinks } from './DashboardNavLinks'
import { useMobileNav } from './MobileNavContext'
import { DashboardBrand } from './DashboardBrand'

export function MobileDrawer() {
  const { isOpen, close } = useMobileNav()
  const t = useTranslations('nav')

  return (
    <AnimatePresence>
      {isOpen && (
        <>
          <motion.div
            className="fixed inset-0 z-[60] bg-black/60 md:hidden"
            initial={{ opacity: 0 }}
            animate={{ opacity: 1 }}
            exit={{ opacity: 0 }}
            onClick={close}
            aria-hidden
          />
          <motion.div
            className={cn(
              'fixed left-0 top-0 bottom-0 z-[61] flex w-[min(100vw-2.5rem,240px)] flex-col',
              'border-r border-sidebar-border bg-sidebar-bg shadow-xl md:hidden',
            )}
            initial={{ x: '-100%' }}
            animate={{ x: 0 }}
            exit={{ x: '-100%' }}
            transition={{ type: 'spring', damping: 28, stiffness: 320 }}
          >
            <div className="flex h-[64px] shrink-0 items-center justify-between border-b border-sidebar-border px-4">
              <DashboardBrand onNavigate={close} />
              <button
                type="button"
                onClick={close}
                className="rounded-md p-2 text-sidebar-text transition-colors hover:bg-sidebar-hover hover:text-sidebar-fg-strong"
                aria-label={t('closeMenu')}
              >
                <X className="h-5 w-5" aria-hidden />
              </button>
            </div>

            <DashboardNavLinks onNavigate={close} />

            <div className="mt-auto border-t border-sidebar-border px-2 pb-[max(1rem,env(safe-area-inset-bottom))] pt-4">
              <form action={signOut}>
                <button
                  type="submit"
                  className="flex w-full items-center gap-3 rounded-md px-3 py-2.5 text-sm text-sidebar-text transition-colors hover:bg-red-500/10 hover:text-red-400"
                >
                  <LogOut className="h-5 w-5 flex-shrink-0" aria-hidden />
                  <span className="min-w-0 truncate">{t('logout')}</span>
                </button>
              </form>
            </div>
          </motion.div>
        </>
      )}
    </AnimatePresence>
  )
}
