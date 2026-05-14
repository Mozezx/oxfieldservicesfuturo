'use client'

import { useCallback, useSyncExternalStore } from 'react'
import { ADMIN_THEME_STORAGE_KEY, type AdminTheme } from '@/lib/admin-theme-constants'

export type { AdminTheme }
export { ADMIN_THEME_STORAGE_KEY } from '@/lib/admin-theme-constants'

function subscribe(onStoreChange: () => void) {
  const el = document.documentElement
  const obs = new MutationObserver(onStoreChange)
  obs.observe(el, { attributes: true, attributeFilter: ['data-theme'] })
  return () => obs.disconnect()
}

function getThemeSnapshot(): AdminTheme {
  const v = document.documentElement.getAttribute('data-theme')
  return v === 'light' ? 'light' : 'dark'
}

function getServerSnapshot(): AdminTheme {
  return 'dark'
}

export function useAdminTheme() {
  const theme = useSyncExternalStore(subscribe, getThemeSnapshot, getServerSnapshot)

  const setTheme = useCallback((next: AdminTheme) => {
    try {
      localStorage.setItem(ADMIN_THEME_STORAGE_KEY, next)
    } catch {
      /* ignore */
    }
    document.documentElement.setAttribute('data-theme', next)
  }, [])

  const toggleTheme = useCallback(() => {
    setTheme(theme === 'dark' ? 'light' : 'dark')
  }, [theme, setTheme])

  return { theme, setTheme, toggleTheme }
}
