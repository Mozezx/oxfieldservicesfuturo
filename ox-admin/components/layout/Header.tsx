'use client'

import { cn } from '@/lib/utils/cn'

interface HeaderProps {
  title?: string
  /** Replaces the default page title (e.g. back link on detail pages). */
  leading?: React.ReactNode
  /** Right side of the top bar (actions, filters, etc.). */
  trailing?: React.ReactNode
  /** Second row under the top bar (e.g. project tab navigation). */
  subheader?: React.ReactNode
  /** Hide the entire header on viewports below `md`. */
  hideOnMobile?: boolean
  className?: string
}

export function Header({
  title,
  leading,
  trailing,
  subheader,
  hideOnMobile = false,
  className,
}: HeaderProps) {
  const mobileOnlyTitle = !trailing && !subheader && !leading && !!title

  return (
    <header
      className={cn(
        'header-topbar relative z-20 shrink-0 border-b border-sidebar-border bg-sidebar-bg md:border-border md:bg-topbar-bg',
        (mobileOnlyTitle || hideOnMobile) && 'hidden md:block',
        className,
      )}
    >
      <div className="flex min-h-14 flex-wrap items-center justify-between gap-2 px-4 py-2 sm:h-16 sm:flex-nowrap sm:px-6 sm:py-0">
        <div className="header-topbar-leading flex min-w-0 flex-1 items-center gap-2 sm:gap-3">
          {leading ??
            (title ? (
              <h1 className="truncate text-base font-semibold text-sidebar-fg-strong sm:text-lg md:text-text-primary">
                {title}
              </h1>
            ) : null)}
        </div>
        {trailing ? (
          <div className="flex w-full min-w-0 shrink items-center justify-end gap-2 overflow-x-auto sm:w-auto">
            {trailing}
          </div>
        ) : null}
      </div>
      {subheader ? (
        <div className="border-t border-sidebar-border px-4 sm:px-6 md:border-border">{subheader}</div>
      ) : null}
    </header>
  )
}
