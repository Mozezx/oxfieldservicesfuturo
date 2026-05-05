import type { LucideIcon } from 'lucide-react'
import {
  Briefcase,
  Users,
  CreditCard,
  Wrench,
  Bell,
  Hammer,
} from 'lucide-react'

export type DashboardNavLabelKey =
  | 'projects'
  | 'workers'
  | 'payments'
  | 'notifications'
  | 'skills'
  | 'tools'

export type DashboardNavItem = {
  href: string
  icon: LucideIcon
  labelKey: DashboardNavLabelKey
}

export const DASHBOARD_NAV_ITEMS: DashboardNavItem[] = [
  { href: '/projects', icon: Briefcase, labelKey: 'projects' },
  { href: '/workers', icon: Users, labelKey: 'workers' },
  { href: '/payments', icon: CreditCard, labelKey: 'payments' },
  { href: '/notifications', icon: Bell, labelKey: 'notifications' },
  { href: '/skills', icon: Wrench, labelKey: 'skills' },
  { href: '/tools', icon: Hammer, labelKey: 'tools' },
]
