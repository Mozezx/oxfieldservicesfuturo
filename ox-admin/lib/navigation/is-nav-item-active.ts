import { DASHBOARD_NAV_ITEMS } from '@/components/layout/dashboard-nav'

const ALL_NAV_HREFS = DASHBOARD_NAV_ITEMS.map((item) => item.href)

/**
 * A nav item is active only if it is the *most specific* match for the current
 * pathname. Using a plain prefix match (`pathname.startsWith(href)`) lights up a
 * parent and its child at the same time — e.g. on `/tools/requisitions` both
 * `/tools` and `/tools/requisitions` would highlight. We suppress the parent when
 * a longer registered href also matches.
 */
export function isNavItemActive(
  href: string,
  pathname: string,
  allHrefs: readonly string[] = ALL_NAV_HREFS,
): boolean {
  if (href === '/') return pathname === '/'

  const matches = pathname === href || pathname.startsWith(href + '/')
  if (!matches) return false

  return !allHrefs.some(
    (other) =>
      other !== href &&
      other.length > href.length &&
      (pathname === other || pathname.startsWith(other + '/')),
  )
}
