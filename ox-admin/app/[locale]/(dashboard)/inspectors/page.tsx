'use client'

import { useState } from 'react'
import { useTranslations } from 'next-intl'
import { Header } from '@/components/layout/Header'
import { Card } from '@/components/ui/Card'
import { Skeleton } from '@/components/ui/Skeleton'
import { Button } from '@/components/ui/Button'
import { AddInspectorModal } from '@/components/features/inspectors/AddInspectorModal'
import { useInspectors, useDeleteInspector, type Inspector } from '@/lib/queries/useInspectors'
import { ShieldCheck, UserPlus, Search, Mail, Phone, Trash2 } from 'lucide-react'
import toast from 'react-hot-toast'

export default function InspectorsPage() {
  const t = useTranslations('inspectors')
  const [search, setSearch] = useState('')
  const [showAddModal, setShowAddModal] = useState(false)
  const { data: inspectors, isLoading } = useInspectors()
  const deleteInspector = useDeleteInspector()

  const filtered = inspectors?.filter(
    (i) =>
      !search ||
      i.name.toLowerCase().includes(search.toLowerCase()) ||
      i.email.toLowerCase().includes(search.toLowerCase()),
  )

  const total = inspectors?.length ?? 0

  const handleDelete = (inspector: Inspector) => {
    if (!confirm(t('confirmDelete', { name: inspector.name }))) return
    deleteInspector.mutate(inspector.id, {
      onSuccess: () => toast.success(t('toastDeleted')),
      onError: () => toast.error(t('toastDeleteError')),
    })
  }

  return (
    <>
      <Header title={t('title')} />
      <div className="p-6 space-y-6">

        {/* Page hero */}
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
            <ShieldCheck className="w-10 h-10 text-sidebar-text/40 shrink-0 hidden sm:block" />
          </div>
        </div>

        {/* Search */}
        <div className="relative max-w-sm">
          <Search className="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-text-disabled" />
          <input
            type="text"
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            placeholder={t('searchPlaceholder')}
            className="w-full bg-surface border border-border rounded-input pl-9 pr-3 py-2 text-sm text-text-primary placeholder:text-text-disabled focus:outline-none focus:border-accent"
          />
        </div>

        {/* Table */}
        <Card padding={false}>
          {isLoading ? (
            <div className="p-4 space-y-3">
              {[1, 2, 3].map((i) => <Skeleton key={i} className="h-14 rounded-lg" />)}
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
                  <th className="px-4 py-3 font-medium text-right">{t('tableActions')}</th>
                </tr>
              </thead>
              <tbody>
                {filtered!.map((inspector) => (
                  <tr
                    key={inspector.id}
                    className="border-b border-border last:border-0 hover:bg-surface-hover transition-colors"
                  >
                    <td className="px-4 py-3">
                      <div className="flex items-center gap-3">
                        <div className="w-8 h-8 rounded-full bg-accent/10 flex items-center justify-center shrink-0">
                          <span className="text-xs font-bold text-accent">
                            {inspector.name.charAt(0).toUpperCase()}
                          </span>
                        </div>
                        <span className="font-medium text-text-primary">{inspector.name}</span>
                      </div>
                    </td>
                    <td className="px-4 py-3 hidden md:table-cell">
                      <div className="flex items-center gap-1.5 text-text-secondary">
                        <Mail className="w-3.5 h-3.5 shrink-0" />
                        {inspector.email}
                      </div>
                    </td>
                    <td className="px-4 py-3 hidden lg:table-cell">
                      {inspector.phone ? (
                        <div className="flex items-center gap-1.5 text-text-secondary">
                          <Phone className="w-3.5 h-3.5 shrink-0" />
                          {inspector.phone}
                        </div>
                      ) : (
                        <span className="text-text-disabled">—</span>
                      )}
                    </td>
                    <td className="px-4 py-3 text-right">
                      <button
                        onClick={() => handleDelete(inspector)}
                        disabled={deleteInspector.isPending}
                        className="p-1.5 rounded-md text-text-disabled hover:text-error hover:bg-error/10 transition-colors"
                        title={t('deleteTooltip')}
                      >
                        <Trash2 className="w-4 h-4" />
                      </button>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          )}
        </Card>

        <AddInspectorModal isOpen={showAddModal} onClose={() => setShowAddModal(false)} />
      </div>
    </>
  )
}
