'use client'

import { Moon, Sun } from 'lucide-react'
import { useTranslations } from 'next-intl'
import { useAdminTheme } from '@/lib/theme-admin'
import { cn } from '@/lib/utils/cn'

type ThemeToggleButtonProps = {
  className?: string
}

export function ThemeToggleButton({ className }: ThemeToggleButtonProps) {
  const t = useTranslations('header')
  const { theme, toggleTheme } = useAdminTheme()

  return (
    <button
      type="button"
      onClick={toggleTheme}
      className={cn(
        'inline-flex min-h-9 min-w-9 items-center justify-center rounded-md p-2 text-text-secondary transition-colors',
        'hover:bg-surface-hover hover:text-text-primary',
        'focus-visible:outline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-accent',
        className,
      )}
      aria-label={theme === 'dark' ? t('themeLight') : t('themeDark')}
      title={theme === 'dark' ? t('themeLight') : t('themeDark')}
    >
      {theme === 'dark' ? <Sun className="h-5 w-5" aria-hidden /> : <Moon className="h-5 w-5" aria-hidden />}
    </button>
  )
}
