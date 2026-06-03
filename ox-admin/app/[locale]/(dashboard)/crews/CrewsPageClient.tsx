'use client'

import { useEffect, useMemo, useState } from 'react'
import { useTranslations } from 'next-intl'
import toast from 'react-hot-toast'
import { PageHeader } from '@/components/layout/PageHeader'
import { Button } from '@/components/ui/Button'
import { Modal } from '@/components/ui/Modal'
import { Input } from '@/components/ui/Input'
import { Skeleton } from '@/components/ui/Skeleton'
import { Badge } from '@/components/ui/Badge'
import {
  useCrewsList,
  useCreateCrew,
  useUpdateCrew,
  useDeleteCrew,
  useAddCrewMember,
  useRemoveCrewMember,
  type CrewRow,
} from '@/lib/queries/useCrews'
import { useWorkersPicker } from '@/lib/queries/useAssignments'
import { cn } from '@/lib/utils/cn'
import { PlusCircle, Trash2, UsersRound } from 'lucide-react'
import { WorkerRatingStars } from '@/components/features/workers/WorkerRatingStars'

export function CrewsPageClient() {
  const t = useTranslations('crews')
  const { data: crews = [], isLoading } = useCrewsList()
  const createMut = useCreateCrew()
  const updateMut = useUpdateCrew()
  const deleteMut = useDeleteCrew()

  const [selectedId, setSelectedId] = useState<string | null>(null)
  const [formOpen, setFormOpen] = useState(false)
  const [editing, setEditing] = useState<CrewRow | null>(null)
  const [confirmDelete, setConfirmDelete] = useState<CrewRow | null>(null)

  const selected = useMemo(
    () => crews.find((c) => c.id === selectedId) ?? null,
    [crews, selectedId],
  )

  useEffect(() => {
    if (!crews.length) {
      setSelectedId(null)
      return
    }
    if (selectedId && crews.some((c) => c.id === selectedId)) return
    setSelectedId(crews[0].id)
  }, [crews, selectedId])

  function openNew() {
    setEditing(null)
    setFormOpen(true)
  }

  function openEdit(row: CrewRow) {
    setEditing(row)
    setFormOpen(true)
  }

  function closeForm() {
    setFormOpen(false)
    setEditing(null)
  }

  async function submitForm(name: string, description: string) {
    try {
      if (editing) {
        await updateMut.mutateAsync({
          crewId: editing.id,
          name,
          description: description || undefined,
        })
        toast.success(t('savedToast'))
      } else {
        const created = await createMut.mutateAsync({
          name,
          description: description || undefined,
        })
        // Keep UX explicit: after creating, focus the newly created crew.
        setSelectedId(created.id)
        toast.success(t('createdToast'))
      }
      closeForm()
    } catch {
      toast.error(t('saveError'))
    }
  }

  async function confirmDeleteCrew() {
    if (!confirmDelete) return
    try {
      await deleteMut.mutateAsync(confirmDelete.id)
      toast.success(t('deletedToast'))
      setConfirmDelete(null)
      if (selectedId === confirmDelete.id) setSelectedId(null)
    } catch {
      toast.error(t('deleteError'))
    }
  }

  return (
    <>
      <div className="p-6 max-w-6xl mx-auto space-y-6">
        <PageHeader
          title={t('title')}
          subtitle={t('subtitle')}
          actions={
            <Button variant="primary" onClick={openNew}>
              <PlusCircle className="w-4 h-4" />
              {t('newCrew')}
            </Button>
          }
        />

        {isLoading ? (
          <div className="grid grid-cols-1 md:grid-cols-[1fr_280px] gap-4">
            <Skeleton className="h-96 rounded-card" />
            <Skeleton className="h-96 rounded-card" />
          </div>
        ) : !crews.length ? (
          <div className="flex flex-col items-center justify-center py-16 text-center border border-dashed border-border rounded-card">
            <UsersRound className="w-14 h-14 text-text-disabled mb-3" />
            <p className="text-text-secondary text-sm max-w-sm">{t('empty')}</p>
            <Button variant="primary" className="mt-4" onClick={openNew}>
              {t('newCrew')}
            </Button>
          </div>
        ) : (
          <div className="grid grid-cols-1 md:grid-cols-[1fr_280px] gap-4 items-start">
            {selected && (
              <div className="order-2 md:order-none min-w-0">
                <CrewDetailPanel
                  crew={selected}
                  onEdit={() => openEdit(selected)}
                  onDelete={() => setConfirmDelete(selected)}
                />
              </div>
            )}

            <aside className="order-1 md:order-none rounded-card border border-border bg-surface overflow-hidden">
              <ul className="divide-y divide-border max-h-[70vh] overflow-y-auto">
                {crews.map((c) => (
                  <li key={c.id}>
                    <button
                      type="button"
                      onClick={() => setSelectedId(c.id)}
                      className={cn(
                        'w-full text-left px-4 py-3 transition-colors',
                        selectedId === c.id
                          ? 'bg-accent/10 border-r-[3px] border-accent pr-[13px]'
                          : 'hover:bg-surface-hover border-r-[3px] border-transparent pr-[13px]',
                      )}
                    >
                      <p className="font-medium text-text-primary truncate">{c.name}</p>
                      <p className="text-xs text-text-secondary mt-0.5">
                        {t('memberCount', { count: c.members.length })}
                      </p>
                    </button>
                  </li>
                ))}
              </ul>
            </aside>
          </div>
        )}
      </div>

      <CrewFormModal
        isOpen={formOpen}
        onClose={closeForm}
        initial={editing}
        onSubmit={submitForm}
        isPending={createMut.isPending || updateMut.isPending}
        titleKey={editing ? 'modalEditTitle' : 'modalNewTitle'}
      />

      <Modal
        isOpen={!!confirmDelete}
        onClose={() => setConfirmDelete(null)}
        title={t('confirmDeleteTitle')}
        className="max-w-sm overflow-x-hidden"
      >
        <p className="text-sm text-text-secondary break-words">{t('confirmDeleteBody')}</p>
        <div className="flex flex-wrap justify-end gap-2 mt-6">
          <Button variant="ghost" type="button" onClick={() => setConfirmDelete(null)}>
            {t('cancel')}
          </Button>
          <Button
            variant="danger"
            type="button"
            isLoading={deleteMut.isPending}
            disabled={deleteMut.isPending}
            onClick={() => void confirmDeleteCrew()}
          >
            <Trash2 className="w-4 h-4" />
            {t('delete')}
          </Button>
        </div>
      </Modal>
    </>
  )
}

function CrewDetailPanel({
  crew,
  onEdit,
  onDelete,
}: {
  crew: CrewRow
  onEdit: () => void
  onDelete: () => void
}) {
  const t = useTranslations('crews')
  const addMut = useAddCrewMember(crew.id)
  const removeMut = useRemoveCrewMember(crew.id)
  const { data: workers = [] } = useWorkersPicker()
  const [search, setSearch] = useState('')

  const memberIds = useMemo(() => new Set(crew.members.map((m) => m.workerId)), [crew.members])

  const pickable = useMemo(() => {
    const q = search.trim().toLowerCase()
    return workers.filter((w) => {
      if (memberIds.has(w.id)) return false
      if (!q) return true
      const name = w.user.name.toLowerCase()
      const email = w.user.email.toLowerCase()
      const skills = w.skills.some((s) => s.toLowerCase().includes(q))
      return name.includes(q) || email.includes(q) || skills
    })
  }, [workers, search, memberIds])

  async function addWorker(workerId: string) {
    try {
      await addMut.mutateAsync(workerId)
      toast.success(t('memberAddedToast'))
      setSearch('')
    } catch {
      toast.error(t('memberAddError'))
    }
  }

  async function removeWorker(workerId: string) {
    try {
      await removeMut.mutateAsync(workerId)
      toast.success(t('memberRemovedToast'))
    } catch {
      toast.error(t('memberRemoveError'))
    }
  }

  return (
    <section className="rounded-card border border-border bg-surface p-5 space-y-5">
      <div className="flex flex-wrap items-start justify-between gap-3">
        <div>
          <h2 className="text-lg font-semibold text-text-primary">{crew.name}</h2>
          {crew.description ? (
            <p className="text-sm text-text-secondary mt-1">{crew.description}</p>
          ) : null}
        </div>
        <div className="flex flex-wrap gap-2">
          <Button variant="secondary" size="sm" onClick={onEdit}>
            {t('edit')}
          </Button>
          <Button variant="ghost" size="sm" onClick={onDelete}>
            <Trash2 className="w-4 h-4" />
            {t('delete')}
          </Button>
        </div>
      </div>

      <div>
        <h3 className="text-sm font-medium text-text-primary mb-2">{t('membersTitle')}</h3>
        {crew.members.length === 0 ? (
          <p className="text-sm text-text-secondary">{t('membersEmpty')}</p>
        ) : (
          <ul className="space-y-2">
            {crew.members.map((m) => (
              <li
                key={m.workerId}
                className="flex items-center justify-between gap-3 py-2 border-b border-border last:border-0"
              >
                <div className="flex items-center gap-3 min-w-0">
                  <Avatar user={m.worker.user} />
                  <div className="min-w-0">
                    <p className="font-medium text-text-primary truncate">{m.worker.user.name}</p>
                    <div className="flex items-center gap-2 flex-wrap text-xs text-text-secondary">
                      <WorkerRatingStars rating={Number(m.worker.rating)} size="sm" />
                      <Badge status={m.worker.available ? 'available' : 'occupied'} />
                    </div>
                  </div>
                </div>
                <Button
                  variant="ghost"
                  size="sm"
                  disabled={removeMut.isPending}
                  onClick={() => void removeWorker(m.workerId)}
                >
                  {t('removeMember')}
                </Button>
              </li>
            ))}
          </ul>
        )}
      </div>

      <div>
        <h3 className="text-sm font-medium text-text-primary mb-2">{t('addMemberTitle')}</h3>
        <Input
          placeholder={t('searchWorkersPlaceholder')}
          value={search}
          onChange={(e) => setSearch(e.target.value)}
          className="mb-2"
        />
        <div className="border border-border rounded-input max-h-48 overflow-y-auto divide-y divide-border">
          {pickable.length === 0 ? (
            <p className="p-3 text-sm text-text-secondary">{t('noWorkersToAdd')}</p>
          ) : (
            pickable.slice(0, 40).map((w) => (
              <button
                key={w.id}
                type="button"
                className="w-full text-left p-3 flex gap-3 hover:bg-surface-hover"
                onClick={() => void addWorker(w.id)}
                disabled={addMut.isPending}
              >
                <Avatar user={w.user} />
                <div className="min-w-0">
                  <p className="font-medium text-text-primary truncate">{w.user.name}</p>
                  <p className="text-xs text-text-secondary truncate">{w.skills.slice(0, 4).join(' · ')}</p>
                </div>
              </button>
            ))
          )}
        </div>
      </div>
    </section>
  )
}

function CrewFormModal({
  isOpen,
  onClose,
  initial,
  onSubmit,
  isPending,
  titleKey,
}: {
  isOpen: boolean
  onClose: () => void
  initial: CrewRow | null
  onSubmit: (name: string, description: string) => void | Promise<void>
  isPending: boolean
  titleKey: 'modalNewTitle' | 'modalEditTitle'
}) {
  const t = useTranslations('crews')
  const [name, setName] = useState('')
  const [description, setDescription] = useState('')

  useEffect(() => {
    if (isOpen) {
      setName(initial?.name ?? '')
      setDescription(initial?.description ?? '')
    }
  }, [isOpen, initial])

  return (
    <Modal isOpen={isOpen} onClose={onClose} title={t(titleKey)} className="max-w-md">
      <form
        className="space-y-4"
        onSubmit={(e) => {
          e.preventDefault()
          void onSubmit(name.trim(), description.trim())
        }}
      >
        <div>
          <label className="text-sm font-medium text-text-primary block mb-1">{t('formName')}</label>
          <Input value={name} onChange={(e) => setName(e.target.value)} required minLength={1} />
        </div>
        <div>
          <label className="text-sm font-medium text-text-primary block mb-1">{t('formDescription')}</label>
          <Input value={description} onChange={(e) => setDescription(e.target.value)} />
        </div>
        <div className="flex justify-end gap-2 pt-2">
          <Button type="button" variant="ghost" onClick={onClose}>
            {t('cancel')}
          </Button>
          <Button type="submit" variant="primary" disabled={isPending || !name.trim()}>
            {t('save')}
          </Button>
        </div>
      </form>
    </Modal>
  )
}

function Avatar({ user }: { user: { name: string; avatarUrl?: string | null } }) {
  const initial = user.name?.charAt(0)?.toUpperCase() ?? '?'
  if (user.avatarUrl) {
    return (
      <img
        src={user.avatarUrl}
        alt=""
        className="w-10 h-10 rounded-full object-cover shrink-0 border border-border"
      />
    )
  }
  return (
    <div className="w-10 h-10 rounded-full bg-surface-hover border border-border flex items-center justify-center text-sm font-medium text-text-secondary shrink-0">
      {initial}
    </div>
  )
}
