'use client'

import { Link, usePathname } from '@/i18n/navigation'
import { useTranslations } from 'next-intl'
import { cn } from '@/lib/utils/cn'

const TABS = [
  { href: '/settings', exact: true, labelKey: 'tabAccount' as const },
  { href: '/settings/preferences', exact: false, labelKey: 'tabPreferences' as const },
  { href: '/settings/webhooks', exact: false, labelKey: 'tabWebhooks' as const },
  { href: '/templates', exact: false, labelKey: 'tabTemplates' as const },
  { href: '/skills', exact: false, labelKey: 'tabSkills' as const },
]

export function SettingsNav() {
  const t = useTranslations('settings')
  const pathname = usePathname()

  return (
    <nav
      aria-label={t('navAria')}
      className="flex gap-1 overflow-x-auto border-b border-border pb-px"
    >
      {TABS.map(({ href, exact, labelKey }) => {
        const active = exact ? pathname === href : pathname === href || pathname.startsWith(`${href}/`)
        return (
          <Link
            key={href}
            href={href}
            className={cn(
              'shrink-0 border-b-2 px-3 py-2 text-sm font-medium transition-colors',
              active
                ? 'border-accent text-accent'
                : 'border-transparent text-text-secondary hover:border-border hover:text-text-primary',
            )}
          >
            {t(labelKey)}
          </Link>
        )
      })}
    </nav>
  )
}
