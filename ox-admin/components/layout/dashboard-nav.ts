import type { LucideIcon } from 'lucide-react'
import {
  LayoutDashboard,
  Briefcase,
  Users,
  GitMerge,
  CreditCard,
  Wrench,
  Bell,
  Hammer,
  Activity,
  LayoutTemplate,
  Zap,
  Map,
  FileText,
  UsersRound,
  Sparkles,
  ShieldCheck,
} from 'lucide-react'

export type DashboardNavLabelKey =
  | 'dashboard'
  | 'freeCapture'
  | 'projects'
  | 'feed'
  | 'workers'
  | 'inspectors'
  | 'crews'
  | 'matching'
  | 'map'
  | 'payments'
  | 'invoices'
  | 'notifications'
  | 'skills'
  | 'tools'
  | 'templates'
  | 'webhooks'

export type DashboardNavItem = {
  href: string
  icon: LucideIcon
  labelKey: DashboardNavLabelKey
}

export type DashboardNavSection = {
  /** null = no section label */
  label: string | null
  labelKey?: string
  items: DashboardNavItem[]
}

export const DASHBOARD_NAV_SECTIONS: DashboardNavSection[] = [
  {
    label: null,
    items: [
      { href: '/', icon: LayoutDashboard, labelKey: 'dashboard' },
      { href: '/capture', icon: Sparkles, labelKey: 'freeCapture' },
    ],
  },
  {
    label: 'OPERATIONS',
    labelKey: 'sectionOperations',
    items: [
      { href: '/projects',      icon: Briefcase, labelKey: 'projects' },
      { href: '/feed',          icon: Activity,  labelKey: 'feed' },
      { href: '/workers',       icon: Users,       labelKey: 'workers' },
      { href: '/inspectors',    icon: ShieldCheck, labelKey: 'inspectors' },
      { href: '/crews',         icon: UsersRound,  labelKey: 'crews' },
      { href: '/matching',      icon: GitMerge,  labelKey: 'matching' },
      { href: '/map',           icon: Map,       labelKey: 'map' },
    ],
  },
  {
    label: 'FINANCIAL',
    labelKey: 'sectionFinancial',
    items: [
      { href: '/invoices', icon: FileText, labelKey: 'invoices' },
      { href: '/payments', icon: CreditCard, labelKey: 'payments' },
    ],
  },
  {
    label: 'MANAGEMENT',
    labelKey: 'sectionManagement',
    items: [
      { href: '/tools',         icon: Hammer,         labelKey: 'tools' },
      { href: '/templates',     icon: LayoutTemplate, labelKey: 'templates' },
      { href: '/settings/webhooks', icon: Zap,        labelKey: 'webhooks' },
      { href: '/skills',        icon: Wrench,         labelKey: 'skills' },
      { href: '/notifications', icon: Bell,           labelKey: 'notifications' },
    ],
  },
]

// Flat list kept for backwards compatibility
export const DASHBOARD_NAV_ITEMS: DashboardNavItem[] = DASHBOARD_NAV_SECTIONS.flatMap(
  (s) => s.items,
)
