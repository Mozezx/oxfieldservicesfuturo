'use client'

import { Globe, Moon, Sun } from 'lucide-react'
import { useLocale, useTranslations } from 'next-intl'
import { usePathname, useRouter } from '@/i18n/navigation'
import { routing } from '@/i18n/routing'
import api from '@/lib/api'
import { Card } from '@/components/ui/Card'
import { useAdminTheme } from '@/lib/theme-admin'
import { cn } from '@/lib/utils/cn'

const shortLabels: Record<string, string> = {
  en: 'English',
  nl: 'Nederlands',
  es: 'Español',
  pt: 'Português',
}

export function PreferencesSettingsPanel() {
  const t = useTranslations('settings')
  const tHeader = useTranslations('header')
  const { theme, toggleTheme } = useAdminTheme()
  const locale = useLocale()
  const router = useRouter()
  const pathname = usePathname()

  return (
    <div className="space-y-4">
      <Card className="p-6">
        <h2 className="text-base font-semibold text-text-primary">{t('appearanceTitle')}</h2>
        <p className="mt-1 text-sm text-text-secondary">{t('appearanceSubtitle')}</p>

        <div className="mt-5 flex items-center justify-between gap-4 rounded-lg border border-border bg-surface-hover/40 px-4 py-3">
          <div>
            <p className="text-sm font-medium text-text-primary">{t('themeLabel')}</p>
            <p className="text-xs text-text-secondary">{t('themeHint')}</p>
          </div>
          <button
            type="button"
            onClick={toggleTheme}
            className={cn(
              'inline-flex items-center gap-2 rounded-md border border-border bg-surface px-3 py-2 text-sm font-medium text-text-primary transition-colors',
              'hover:bg-surface-hover focus-visible:outline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-accent',
            )}
            aria-label={theme === 'dark' ? tHeader('themeLight') : tHeader('themeDark')}
          >
            {theme === 'dark' ? (
              <>
                <Sun className="h-4 w-4 text-accent" aria-hidden />
                {t('themeLight')}
              </>
            ) : (
              <>
                <Moon className="h-4 w-4 text-accent" aria-hidden />
                {t('themeDark')}
              </>
            )}
          </button>
        </div>
      </Card>

      <Card className="p-6">
        <h2 className="text-base font-semibold text-text-primary">{t('languageTitle')}</h2>
        <p className="mt-1 text-sm text-text-secondary">{t('languageSubtitle')}</p>

        <div className="mt-5">
          <label htmlFor="settings-locale" className="mb-1.5 flex items-center gap-2 text-sm font-medium text-text-primary">
            <Globe className="h-4 w-4 text-text-secondary" aria-hidden />
            {tHeader('language')}
          </label>
          <select
            id="settings-locale"
            value={locale}
            onChange={async (e) => {
              const next = e.target.value as (typeof routing.locales)[number]
              try {
                await api.patch('/users/preferred-locale', { preferredLocale: next })
              } catch {
                /* ignore */
              }
              router.replace(pathname, { locale: next })
            }}
            className="w-full max-w-sm rounded-md border border-border bg-surface px-3 py-2 text-sm text-text-primary focus:border-accent focus:outline-none focus:ring-1 focus:ring-accent"
          >
            {routing.locales.map((loc) => (
              <option key={loc} value={loc}>
                {shortLabels[loc] ?? loc.toUpperCase()}
              </option>
            ))}
          </select>
        </div>
      </Card>
    </div>
  )
}
