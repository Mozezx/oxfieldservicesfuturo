import type { LucideIcon } from 'lucide-react'
import {
  LayoutDashboard,
  Briefcase,
  Users,
  Building2,
  CalendarClock,
  CreditCard,
  Bell,
  Hammer,
  Map,
  FileText,
  UsersRound,
  Sparkles,
  ShieldCheck,
  Store,
  Package,
  ShoppingBag,
  Settings,
  MessageSquareHeart,
} from 'lucide-react'

export type DashboardNavLabelKey =
  | 'dashboard'
  | 'freeCapture'
  | 'projects'
  | 'feed'
  | 'workers'
  | 'clients'
  | 'inspectors'
  | 'crews'
  | 'matching'
  | 'dispatch'
  | 'map'
  | 'payments'
  | 'invoices'
  | 'notifications'
  | 'skills'
  | 'tools'
  | 'toolInventory'
  | 'storeWorkerCatalog'
  | 'storeWorkerOrders'
  | 'toolRequisitions'
  | 'templates'
  | 'webhooks'
  | 'marketplaceSuppliers'
  | 'marketplaceProducts'
  | 'marketplaceOrders'
  | 'feedback'
  | 'settings'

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
      { href: '/matching',      icon: CalendarClock, labelKey: 'dispatch' },
      { href: '/map',           icon: Map,         labelKey: 'map' },
      { href: '/notifications', icon: Bell,        labelKey: 'notifications' },
      { href: '/workers',       icon: Users,       labelKey: 'workers' },
      { href: '/clients',       icon: Building2,   labelKey: 'clients' },
      { href: '/inspectors',    icon: ShieldCheck, labelKey: 'inspectors' },
      { href: '/crews',         icon: UsersRound,  labelKey: 'crews' },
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
    label: 'MARKETPLACE',
    labelKey: 'sectionMarketplace',
    items: [
      { href: '/marketplace/fornecedores', icon: Store,       labelKey: 'marketplaceSuppliers' },
      { href: '/marketplace/produtos',     icon: Package,     labelKey: 'marketplaceProducts' },
      { href: '/marketplace/pedidos',      icon: ShoppingBag, labelKey: 'marketplaceOrders' },
    ],
  },
  {
    label: 'STORE WORKER',
    labelKey: 'sectionStoreWorker',
    items: [
      { href: '/store-worker/catalog', icon: Package,     labelKey: 'storeWorkerCatalog' },
      { href: '/store-worker/orders',   icon: ShoppingBag, labelKey: 'storeWorkerOrders' },
    ],
  },
  {
    // Rare config items (templates, skills, webhooks) now live under /settings
    // to reduce sidebar clutter. The notifications inbox moved up to OPERATIONS
    // (it replaced the old "Live feed" entry).
    label: 'MANAGEMENT',
    labelKey: 'sectionManagement',
    items: [
      { href: '/settings', icon: Settings,           labelKey: 'settings' },
      { href: '/tools',    icon: Hammer,             labelKey: 'toolInventory' },
      { href: '/feedback', icon: MessageSquareHeart, labelKey: 'feedback' },
    ],
  },
]

// Flat list kept for backwards compatibility
export const DASHBOARD_NAV_ITEMS: DashboardNavItem[] = DASHBOARD_NAV_SECTIONS.flatMap(
  (s) => s.items,
)
