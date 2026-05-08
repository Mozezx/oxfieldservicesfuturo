'use client'

import { useEffect, useState } from 'react'
import { useTranslations } from 'next-intl'
import toast from 'react-hot-toast'
import {
  ArrowDown,
  ArrowUp,
  Camera,
  ChevronDown,
  ChevronRight,
  Plus,
  X,
} from 'lucide-react'
import { Button } from '@/components/ui/Button'
import { Input } from '@/components/ui/Input'
import {
  useCreateTemplate,
  useUpdateTemplate,
  type ProjectTemplateRow,
  type TemplateChecklistItem,
} from '@/lib/queries/useTemplates'
import { cn } from '@/lib/utils/cn'

const CATEGORY_VALUES = ['roofing', 'electrical', 'plumbing', 'other'] as const
export type TemplateCategory = (typeof CATEGORY_VALUES)[number]

export function isTemplateCategory(s: string): s is TemplateCategory {
  return (CATEGORY_VALUES as readonly string[]).includes(s)
}

type PhaseDraft = {
  name: string
  order: number
  description: string
  checklist: { label: string; requiresPhoto: boolean }[]
}

function parseChecklistJson(raw: unknown): { label: string; requiresPhoto: boolean }[] {
  if (!Array.isArray(raw)) return []
  return raw.map((item) => {
    if (item && typeof item === 'object' && 'label' in item) {
      const o = item as Record<string, unknown>
      return {
        label: String(o.label ?? ''),
        requiresPhoto: Boolean(o.requiresPhoto),
      }
    }
    return { label: '', requiresPhoto: false }
  })
}

function templateToDrafts(t: ProjectTemplateRow): PhaseDraft[] {
  return t.phaseTemplates.map((p) => ({
    name: p.name,
    order: p.order,
    description: p.description ?? '',
    checklist: parseChecklistJson(p.checklist),
  }))
}

function normalizePhasesForApi(phases: PhaseDraft[]): {
  name: string
  order: number
  description?: string
  checklist?: TemplateChecklistItem[]
}[] {
  return phases.map((p, idx) => {
    const order = idx + 1
    const checklist = p.checklist
      .filter((c) => c.label.trim())
      .map((c, i) => ({
        label: c.label.trim(),
        requiresPhoto: c.requiresPhoto,
        order: i + 1,
      }))
    return {
      name: p.name.trim(),
      order,
      ...(p.description.trim() ? { description: p.description.trim() } : {}),
      ...(checklist.length ? { checklist } : {}),
    }
  })
}

interface TemplateFormProps {
  initial: ProjectTemplateRow | null
  onSuccess: () => void
  onCancel: () => void
}

export function TemplateForm({ initial, onSuccess, onCancel }: TemplateFormProps) {
  const t = useTranslations('templates.form')
  const createMut = useCreateTemplate()
  const updateMut = useUpdateTemplate()

  const [name, setName] = useState('')
  const [description, setDescription] = useState('')
  const [category, setCategory] = useState<TemplateCategory | ''>('')
  const [phases, setPhases] = useState<PhaseDraft[]>([
    { name: '', order: 1, description: '', checklist: [] },
  ])
  const [checklistOpen, setChecklistOpen] = useState<Record<number, boolean>>({})

  useEffect(() => {
    if (initial) {
      setName(initial.name)
      setDescription(initial.description ?? '')
      const cat = initial.category && isTemplateCategory(initial.category) ? initial.category : ''
      setCategory(cat)
      const drafts = templateToDrafts(initial)
      setPhases(drafts.length ? drafts : [{ name: '', order: 1, description: '', checklist: [] }])
      const open: Record<number, boolean> = {}
      drafts.forEach((_, i) => {
        open[i] = true
      })
      setChecklistOpen(open)
    } else {
      setName('')
      setDescription('')
      setCategory('')
      setPhases([{ name: '', order: 1, description: '', checklist: [] }])
      setChecklistOpen({ 0: true })
    }
  }, [initial])

  function addPhase() {
    setPhases((prev) => [
      ...prev,
      { name: '', order: prev.length + 1, description: '', checklist: [] },
    ])
    setChecklistOpen((o) => ({ ...o, [phases.length]: true }))
  }

  function removePhase(index: number) {
    setPhases((prev) => {
      if (prev.length <= 1) return prev
      const next = prev.filter((_, i) => i !== index).map((p, i) => ({ ...p, order: i + 1 }))
      return next
    })
  }

  function movePhase(index: number, dir: -1 | 1) {
    const j = index + dir
    if (j < 0 || j >= phases.length) return
    setPhases((prev) => {
      const copy = [...prev]
      const tmp = copy[index]
      copy[index] = copy[j]
      copy[j] = tmp
      return copy.map((p, i) => ({ ...p, order: i + 1 }))
    })
  }

  function updatePhase(index: number, field: keyof PhaseDraft, value: string) {
    setPhases((prev) =>
      prev.map((p, i) => (i === index ? { ...p, [field]: value } : p)),
    )
  }

  function addChecklistItem(phaseIndex: number) {
    setPhases((prev) =>
      prev.map((p, i) =>
        i === phaseIndex
          ? { ...p, checklist: [...p.checklist, { label: '', requiresPhoto: false }] }
          : p,
      ),
    )
  }

  function updateChecklistItem(
    phaseIndex: number,
    itemIndex: number,
    patch: Partial<{ label: string; requiresPhoto: boolean }>,
  ) {
    setPhases((prev) =>
      prev.map((p, pi) => {
        if (pi !== phaseIndex) return p
        const checklist = p.checklist.map((c, ci) =>
          ci === itemIndex ? { ...c, ...patch } : c,
        )
        return { ...p, checklist }
      }),
    )
  }

  function removeChecklistItem(phaseIndex: number, itemIndex: number) {
    setPhases((prev) =>
      prev.map((p, pi) =>
        pi === phaseIndex
          ? { ...p, checklist: p.checklist.filter((_, ci) => ci !== itemIndex) }
          : p,
      ),
    )
  }

  function toggleChecklistSection(index: number) {
    setChecklistOpen((o) => ({ ...o, [index]: !o[index] }))
  }

  async function handleSubmit(e: React.FormEvent) {
    e.preventDefault()
    const validPhases = phases.filter((p) => p.name.trim())
    if (validPhases.length < 1) {
      toast.error(t('errorMinPhases'))
      return
    }
    const apiPhases = normalizePhasesForApi(validPhases)

    try {
      if (initial) {
        await updateMut.mutateAsync({
          id: initial.id,
          payload: {
            name: name.trim(),
            description: description.trim() || undefined,
            category: category || undefined,
            phases: apiPhases,
          },
        })
        toast.success(t('saved'))
      } else {
        await createMut.mutateAsync({
          name: name.trim(),
          description: description.trim() || undefined,
          category: category || undefined,
          phases: apiPhases,
        })
        toast.success(t('created'))
      }
      onSuccess()
    } catch (err: unknown) {
      const msg =
        err && typeof err === 'object' && 'response' in err
          ? String((err as { response?: { data?: { message?: string } } }).response?.data?.message ?? '')
          : ''
      toast.error(msg || t('errorSave'))
    }
  }

  const pending = createMut.isPending || updateMut.isPending

  return (
    <form onSubmit={handleSubmit} className="space-y-4">
      <div>
        <label className="block text-xs text-text-secondary mb-1">{t('name')} *</label>
        <Input value={name} onChange={(e) => setName(e.target.value)} required maxLength={200} />
      </div>
      <div>
        <label className="block text-xs text-text-secondary mb-1">{t('description')}</label>
        <textarea
          value={description}
          onChange={(e) => setDescription(e.target.value)}
          rows={2}
          className="w-full bg-surface border border-border rounded-input px-3 py-2 text-text-primary text-sm focus:outline-none focus:border-accent resize-none"
        />
      </div>
      <div>
        <label className="block text-xs text-text-secondary mb-1">{t('category')}</label>
        <select
          value={category}
          onChange={(e) => {
            const v = e.target.value
            setCategory(v === '' ? '' : (v as TemplateCategory))
          }}
          className="w-full bg-surface border border-border rounded-input px-3 py-2 text-text-primary text-sm focus:outline-none focus:border-accent"
        >
          <option value="">{t('categoryPlaceholder')}</option>
          {CATEGORY_VALUES.map((v) => (
            <option key={v} value={v}>
              {t(`categoryOptions.${v}`)}
            </option>
          ))}
        </select>
      </div>

      <div className="flex items-center justify-between gap-2">
        <h4 className="text-sm font-semibold text-text-primary">{t('phasesTitle')}</h4>
        <button
          type="button"
          onClick={addPhase}
          className="inline-flex items-center gap-1 text-xs font-medium text-accent hover:text-accent-hover"
        >
          <Plus className="w-4 h-4" />
          {t('addPhase')}
        </button>
      </div>

      <div className="space-y-2 max-h-[50vh] overflow-y-auto pr-1">
        {phases.map((phase, pi) => (
          <div
            key={pi}
            className="border border-gray-200 rounded-lg p-3 bg-surface space-y-2"
          >
            <div className="flex flex-wrap items-start gap-2">
              <div className="flex flex-col gap-0.5 shrink-0">
                <button
                  type="button"
                  onClick={() => movePhase(pi, -1)}
                  disabled={pi === 0}
                  className="p-1 rounded border border-border text-text-secondary hover:bg-surface-hover disabled:opacity-30"
                  aria-label={t('moveUp')}
                >
                  <ArrowUp className="w-4 h-4" />
                </button>
                <button
                  type="button"
                  onClick={() => movePhase(pi, 1)}
                  disabled={pi === phases.length - 1}
                  className="p-1 rounded border border-border text-text-secondary hover:bg-surface-hover disabled:opacity-30"
                  aria-label={t('moveDown')}
                >
                  <ArrowDown className="w-4 h-4" />
                </button>
              </div>
              <div className="flex-1 min-w-0 space-y-2">
                <div className="flex items-center gap-2">
                  <span className="text-text-disabled text-sm w-6">{pi + 1}.</span>
                  <Input
                    value={phase.name}
                    onChange={(e) => updatePhase(pi, 'name', e.target.value)}
                    placeholder={t('phaseNamePlaceholder')}
                    className="flex-1"
                  />
                  {phases.length > 1 && (
                    <button
                      type="button"
                      onClick={() => removePhase(pi)}
                      className="p-1.5 text-error hover:bg-error-muted rounded"
                      aria-label={t('removePhase')}
                    >
                      <X className="w-4 h-4" />
                    </button>
                  )}
                </div>
                <div>
                  <label className="block text-[10px] uppercase tracking-wide text-text-muted mb-0.5">
                    {t('phaseDescription')}
                  </label>
                  <input
                    type="text"
                    value={phase.description}
                    onChange={(e) => updatePhase(pi, 'description', e.target.value)}
                    className="w-full bg-surface border border-border rounded-input px-3 py-1.5 text-sm text-text-primary focus:outline-none focus:border-accent"
                  />
                </div>
              </div>
            </div>

            <div className="border-t border-border pt-2 mt-1">
              <button
                type="button"
                onClick={() => toggleChecklistSection(pi)}
                className="flex items-center gap-1 text-xs font-medium text-text-secondary hover:text-text-primary"
              >
                {checklistOpen[pi] === false ? (
                  <ChevronRight className="w-4 h-4" />
                ) : (
                  <ChevronDown className="w-4 h-4" />
                )}
                {t('checklist')}
                <span className="text-text-muted font-normal">({phase.checklist.length})</span>
              </button>
              {checklistOpen[pi] !== false && (
                <div className="mt-2 space-y-2 pl-1">
                  {phase.checklist.map((item, ci) => (
                    <div key={ci} className="flex flex-wrap items-center gap-2">
                      <input
                        type="text"
                        value={item.label}
                        onChange={(e) =>
                          updateChecklistItem(pi, ci, { label: e.target.value })
                        }
                        placeholder={t('checklistItemPlaceholder')}
                        className="flex-1 min-w-[120px] bg-surface border border-border rounded-input px-2 py-1.5 text-sm"
                      />
                      <button
                        type="button"
                        onClick={() =>
                          updateChecklistItem(pi, ci, {
                            requiresPhoto: !item.requiresPhoto,
                          })
                        }
                        className={cn(
                          'p-2 rounded-md border transition-colors',
                          item.requiresPhoto
                            ? 'border-blue-500 bg-blue-50 text-blue-600'
                            : 'border-border text-text-muted hover:bg-surface-hover',
                        )}
                        title={t('requiresPhoto')}
                      >
                        <Camera className="w-4 h-4" />
                      </button>
                      <button
                        type="button"
                        onClick={() => removeChecklistItem(pi, ci)}
                        className="p-1.5 text-text-muted hover:text-error"
                      >
                        <X className="w-4 h-4" />
                      </button>
                    </div>
                  ))}
                  <button
                    type="button"
                    onClick={() => addChecklistItem(pi)}
                    className="text-xs text-accent hover:underline"
                  >
                    + {t('addChecklistItem')}
                  </button>
                </div>
              )}
            </div>
          </div>
        ))}
      </div>

      <div className="flex flex-wrap justify-end gap-2 pt-2 border-t border-border">
        <Button type="button" variant="secondary" onClick={onCancel} disabled={pending}>
          {t('cancel')}
        </Button>
        <Button type="submit" variant="primary" disabled={pending} isLoading={pending}>
          {initial ? t('save') : t('create')}
        </Button>
      </div>
    </form>
  )
}
