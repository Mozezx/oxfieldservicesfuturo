'use client'

import { useState } from 'react'
import { useTranslations } from 'next-intl'
import { Link } from '@/i18n/navigation'
import { Card } from '@/components/ui/Card'
import { Skeleton } from '@/components/ui/Skeleton'
import { Button } from '@/components/ui/Button'
import { AddClientModal } from '@/components/features/clients/AddClientModal'
import { useClients, type Client } from '@/lib/queries/useClients'
import {
  Building2,
  UserPlus,
  Search,
  Mail,
  Phone,
  Briefcase,
  UserCheck,
  UserX,
} from 'lucide-react'

function clientDisplayEmail(client: Client): string {
  if (client.isPlaceholderEmail) return '—'
  return client.email
}

export default function ClientsPage() {
  const t = useTranslations('clients')
  const [search, setSearch] = useState('')
  const [filterReg, setFilterReg] = useState<'all' | 'registered' | 'pending'>('all')
  const [showAddModal, setShowAddModal] = useState(false)
  const { data: clients, isLoading } = useClients()

  const filtered = clients?.filter((c) => {
    const q = search.toLowerCase()
    const matchSearch =
      !search ||
      c.name.toLowerCase().includes(q) ||
      c.email.toLowerCase().includes(q) ||
      (c.phone?.toLowerCase().includes(q) ?? false)
    const matchReg =
      filterReg === 'all' ||
      (filterReg === 'registered' && c.registered) ||
      (filterReg === 'pending' && !c.registered)
    return matchSearch && matchReg
  })

  const total = clients?.length ?? 0
  const registered = clients?.filter((c) => c.registered).length ?? 0
  const pending = total - registered
  const withProjects = clients?.filter((c) => c._count.projects > 0).length ?? 0

  const TABS: { key: typeof filterReg; label: string }[] = [
    { key: 'all', label: t('filterAll') },
    { key: 'registered', label: t('filterRegistered') },
    { key: 'pending', label: t('filterPending') },
  ]

  return (
    <div className="space-y-6 p-4 sm:p-6">
        <div className="rounded-xl bg-sidebar-bg text-white px-6 py-5 flex items-center justify-between gap-4 flex-wrap">
          <div>
            <h1 className="text-xl font-bold">{t('title')}</h1>
            <p className="text-sidebar-text text-sm mt-0.5">
              {t('subtitleCount', { count: total })}
            </p>
          </div>
          <div className="flex items-center gap-3 ml-auto">
            <Button
              type="button"
              variant="secondary"
              size="sm"
              className="border-white/30 bg-white/10 text-white hover:bg-white/20"
              onClick={() => setShowAddModal(true)}
            >
              <UserPlus className="w-4 h-4" />
              {t('addBtn')}
            </Button>
            <Building2 className="w-10 h-10 text-sidebar-text/40 shrink-0 hidden sm:block" />
          </div>
        </div>

        <div className="grid grid-cols-2 lg:grid-cols-4 gap-4">
          {isLoading ? (
            [1, 2, 3, 4].map((i) => <Skeleton key={i} className="h-20 rounded-card" />)
          ) : (
            <>
              <Card className="flex items-center gap-4">
                <div className="w-10 h-10 rounded-lg bg-accent/10 flex items-center justify-center shrink-0">
                  <Building2 className="w-5 h-5 text-accent" />
                </div>
                <div>
                  <p className="text-2xl font-bold text-text-primary">{total}</p>
                  <p className="text-xs text-text-secondary">{t('statTotal')}</p>
                </div>
              </Card>
              <Card className="flex items-center gap-4">
                <div className="w-10 h-10 rounded-lg bg-success-muted flex items-center justify-center shrink-0">
                  <UserCheck className="w-5 h-5 text-success" />
                </div>
                <div>
                  <p className="text-2xl font-bold text-success">{registered}</p>
                  <p className="text-xs text-text-secondary">{t('statRegistered')}</p>
                </div>
              </Card>
              <Card className="flex items-center gap-4">
                <div className="w-10 h-10 rounded-lg bg-warning-muted flex items-center justify-center shrink-0">
                  <UserX className="w-5 h-5 text-warning" />
                </div>
                <div>
                  <p className="text-2xl font-bold text-warning">{pending}</p>
                  <p className="text-xs text-text-secondary">{t('statPending')}</p>
                </div>
              </Card>
              <Card className="flex items-center gap-4">
                <div className="w-10 h-10 rounded-lg bg-accent/10 flex items-center justify-center shrink-0">
                  <Briefcase className="w-5 h-5 text-accent" />
                </div>
                <div>
                  <p className="text-2xl font-bold text-text-primary">{withProjects}</p>
                  <p className="text-xs text-text-secondary">{t('statWithProjects')}</p>
                </div>
              </Card>
            </>
          )}
        </div>

        <div className="flex flex-col sm:flex-row gap-3">
          <div className="relative flex-1 max-w-sm">
            <Search className="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-text-disabled" />
            <input
              type="text"
              value={search}
              onChange={(e) => setSearch(e.target.value)}
              placeholder={t('searchPlaceholder')}
              className="w-full bg-surface border border-border rounded-input pl-9 pr-3 py-2 text-sm text-text-primary placeholder:text-text-disabled focus:outline-none focus:border-accent"
            />
          </div>
          <div className="flex gap-1 bg-surface-hover rounded-lg p-1 border border-border self-start">
            {TABS.map(({ key, label }) => (
              <button
                key={key}
                type="button"
                onClick={() => setFilterReg(key)}
                className={`px-3 py-1.5 rounded-md text-sm font-medium transition-colors ${
                  filterReg === key
                    ? 'bg-surface text-text-primary shadow-sm'
                    : 'text-text-secondary hover:text-text-primary'
                }`}
              >
                {label}
              </button>
            ))}
          </div>
        </div>

        <Card padding={false}>
          {isLoading ? (
            <div className="p-4 space-y-3">
              {[1, 2, 3].map((i) => (
                <Skeleton key={i} className="h-14 rounded-lg" />
              ))}
            </div>
          ) : !filtered?.length ? (
            <p className="text-center text-text-secondary py-12 text-sm">{t('tableEmpty')}</p>
          ) : (
            <table className="w-full text-sm">
              <thead>
                <tr className="border-b border-border text-text-secondary text-left">
                  <th className="px-4 py-3 font-medium">{t('tableName')}</th>
                  <th className="px-4 py-3 font-medium hidden md:table-cell">{t('tableEmail')}</th>
                  <th className="px-4 py-3 font-medium hidden lg:table-cell">{t('tablePhone')}</th>
                  <th className="px-4 py-3 font-medium">{t('tableStatus')}</th>
                  <th className="px-4 py-3 font-medium text-right">{t('tableProjects')}</th>
                </tr>
              </thead>
              <tbody>
                {filtered.map((client) => (
                  <tr
                    key={client.id}
                    className="border-b border-border last:border-0 hover:bg-surface-hover transition-colors"
                  >
                    <td className="px-4 py-3">
                      <div className="flex items-center gap-3">
                        <div className="w-8 h-8 rounded-full bg-accent/10 flex items-center justify-center shrink-0">
                          <span className="text-xs font-bold text-accent">
                            {client.name.charAt(0).toUpperCase()}
                          </span>
                        </div>
                        <span className="font-medium text-text-primary">{client.name}</span>
                      </div>
                    </td>
                    <td className="px-4 py-3 hidden md:table-cell">
                      <div className="flex items-center gap-1.5 text-text-secondary">
                        <Mail className="w-3.5 h-3.5 shrink-0" />
                        {clientDisplayEmail(client)}
                      </div>
                    </td>
                    <td className="px-4 py-3 hidden lg:table-cell">
                      {client.phone ? (
                        <div className="flex items-center gap-1.5 text-text-secondary">
                          <Phone className="w-3.5 h-3.5 shrink-0" />
                          {client.phone}
                        </div>
                      ) : (
                        <span className="text-text-disabled">—</span>
                      )}
                    </td>
                    <td className="px-4 py-3">
                      {client.registered ? (
                        <span className="inline-flex items-center px-2.5 py-1 rounded-full text-xs bg-success-muted text-success font-medium">
                          {t('badgeRegistered')}
                        </span>
                      ) : (
                        <span className="inline-flex items-center px-2.5 py-1 rounded-full text-xs bg-warning-muted text-warning font-medium">
                          {t('badgePending')}
                        </span>
                      )}
                    </td>
                    <td className="px-4 py-3 text-right">
                      {client._count.projects > 0 ? (
                        <Link
                          href={`/projects?clientId=${client.id}`}
                          className="inline-flex items-center gap-1.5 text-accent hover:underline font-medium"
                        >
                          <Briefcase className="w-3.5 h-3.5" />
                          {t('projectsCount', { count: client._count.projects })}
                        </Link>
                      ) : (
                        <span className="text-text-disabled">{t('projectsNone')}</span>
                      )}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          )}
        </Card>

        <AddClientModal isOpen={showAddModal} onClose={() => setShowAddModal(false)} />
    </div>
  )
}
