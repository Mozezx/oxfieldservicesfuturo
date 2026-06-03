'use client'

import { useState } from 'react'
import { useRouter } from '@/i18n/navigation'
import { useTranslations } from 'next-intl'
import toast from 'react-hot-toast'
import { useMutation } from '@tanstack/react-query'
import { PlusCircle, Trash2, ChevronRight, ChevronLeft, ChevronDown, Check, Sparkles, X } from 'lucide-react'
import { Button } from '@/components/ui/Button'
import { Card } from '@/components/ui/Card'
import { Modal } from '@/components/ui/Modal'
import { ClientShareSection } from '@/components/features/projects/ClientShareSection'
import {
  AddressAutocompleteInput,
  AddressMap,
  type AddressMapValue,
} from '@/components/features/maps/AddressMapPicker'
import { useLookupOrCreateClient, useClients, ClientLookup } from '@/lib/queries/useClients'
import { useCreateProject, type Project } from '@/lib/queries/useProjects'
import { useTemplatesList } from '@/lib/queries/useTemplates'
import api from '@/lib/api'

interface AiPhase { name: string; order: number; estimatedHours?: number }

interface PhaseInput {
  name: string
  order: number
  amount: string
  checklist: { label: string; requiresPhoto: boolean }[]
}

const STEPS = ['client', 'project', 'phases', 'review'] as const
type Step = (typeof STEPS)[number]

interface CreateProjectFormProps {
  /** When provided, the form calls this instead of navigating to the new project page. */
  onSuccess?: (project: Project) => void
  /** Optional cancel affordance (e.g. when hosted inside a modal). */
  onCancel?: () => void
}

export function CreateProjectForm({ onSuccess, onCancel }: CreateProjectFormProps = {}) {
  const t = useTranslations('createProject')
  const router = useRouter()

  const [step, setStep] = useState<Step>('client')
  const [unregistered, setUnregistered] = useState(false)
  const [selectedClientId, setSelectedClientId] = useState('')
  const [clientName, setClientName] = useState('')
  const [clientPhone, setClientPhone] = useState('')
  const [resolvedClient, setResolvedClient] = useState<ClientLookup | null>(null)

  const [title, setTitle] = useState('')
  const [location, setLocation] = useState<AddressMapValue>({ address: '' })
  const [budget, setBudget] = useState('')
  const [deadline, setDeadline] = useState('')
  const [geofenceRadiusM, setGeofenceRadiusM] = useState('200')

  const [phases, setPhases] = useState<PhaseInput[]>([])
  const [selectedTemplateId, setSelectedTemplateId] = useState('')
  const [templatePreviewOpen, setTemplatePreviewOpen] = useState(true)
  const [createdProject, setCreatedProject] = useState<Project | null>(null)

  const lookupMut = useLookupOrCreateClient()
  const createMut = useCreateProject()
  const { data: clients, isLoading: clientsLoading } = useClients()
  const { data: activeTemplates, isLoading: templatesLoading } = useTemplatesList()
  const selectedTemplate = activeTemplates?.find((x) => x.id === selectedTemplateId)

  const [aiModalOpen, setAiModalOpen] = useState(false)
  const [aiDescription, setAiDescription] = useState('')
  const [aiPreview, setAiPreview] = useState<AiPhase[] | null>(null)
  const generatePhasesMut = useMutation({
    mutationFn: async (description: string) => {
      const { data } = await api.post<{ phases: AiPhase[] }>('/admin/agent/generate-phases', { description })
      return data.phases
    },
  })

  const stepIndex = STEPS.indexOf(step)

  function addPhase() {
    setPhases((prev) => [
      ...prev,
      {
        name: '',
        order: prev.length + 1,
        amount: '',
        checklist: [],
      },
    ])
  }

  function removePhase(i: number) {
    setPhases((prev) => prev.filter((_, idx) => idx !== i).map((p, idx) => ({ ...p, order: idx + 1 })))
  }

  function updatePhase(i: number, field: keyof PhaseInput, value: string) {
    setPhases((prev) => prev.map((p, idx) => (idx === i ? { ...p, [field]: value } : p)))
  }

  function addChecklistItem(phaseIdx: number) {
    setPhases((prev) =>
      prev.map((phase, idx) =>
        idx === phaseIdx
          ? {
              ...phase,
              checklist: [...phase.checklist, { label: '', requiresPhoto: false }],
            }
          : phase,
      ),
    )
  }

  function updateChecklistItem(
    phaseIdx: number,
    itemIdx: number,
    patch: Partial<{ label: string; requiresPhoto: boolean }>,
  ) {
    setPhases((prev) =>
      prev.map((phase, idx) => {
        if (idx !== phaseIdx) return phase
        return {
          ...phase,
          checklist: phase.checklist.map((item, ci) =>
            ci === itemIdx ? { ...item, ...patch } : item,
          ),
        }
      }),
    )
  }

  function removeChecklistItem(phaseIdx: number, itemIdx: number) {
    setPhases((prev) =>
      prev.map((phase, idx) =>
        idx === phaseIdx
          ? { ...phase, checklist: phase.checklist.filter((_, ci) => ci !== itemIdx) }
          : phase,
      ),
    )
  }

  async function handleLookup() {
    if (!unregistered) {
      const client = clients?.find((c) => c.id === selectedClientId)
      if (!client) return
      setResolvedClient({ id: client.id, name: client.name, email: client.email, phone: client.phone, role: client.role, isNew: false })
      setStep('project')
      return
    }
    try {
      const client = await lookupMut.mutateAsync({
        unregistered: true,
        name: clientName || undefined,
        phone: clientPhone || undefined,
      })
      setResolvedClient(client)
      setStep('project')
    } catch {
      toast.error(t('errorLookup'))
    }
  }

  async function handleSubmit(submit: boolean) {
    if (!resolvedClient) return
    try {
      const project = await createMut.mutateAsync({
        title,
        budget: parseFloat(budget),
        location: location.address,
        deadline: deadline || undefined,
        clientId: resolvedClient.id,
        submit,
        ...(location.latitude != null
          ? {
              latitude: location.latitude,
              longitude: location.longitude,
              geofenceRadiusM: parseInt(geofenceRadiusM) || 200,
            }
          : {}),
        ...(selectedTemplateId
          ? { templateId: selectedTemplateId }
          : {
              phases: phases
                .filter((p) => p.name && p.amount)
                .map((p) => ({
                  name: p.name,
                  order: p.order,
                  amount: parseFloat(p.amount),
                  checklist: p.checklist
                    .map((item, idx) => ({
                      label: item.label.trim(),
                      requiresPhoto: item.requiresPhoto,
                      order: idx + 1,
                    }))
                    .filter((item) => item.label),
                })),
            }),
      })
      setCreatedProject(project)
    } catch {
      toast.error(t('errorCreate'))
    }
  }

  function closeSuccessModal() {
    if (!createdProject) return
    const project = createdProject
    setCreatedProject(null)
    if (onSuccess) {
      onSuccess(project)
      return
    }
    router.push(`/projects/${project.id}`)
  }

  const phasesTotal = phases.reduce((s, p) => s + (parseFloat(p.amount) || 0), 0)
  const budgetNum = parseFloat(budget) || 0
  const phasesWarning =
    !selectedTemplateId &&
    phases.some((p) => p.name && p.amount) &&
    Math.abs(phasesTotal - budgetNum) > 0.01

  const wrapperMax = step === 'project' ? 'max-w-6xl' : 'max-w-2xl'

  return (
    <div className={`w-full ${wrapperMax} mx-auto space-y-6`}>
      <AiPhasesModal
        open={aiModalOpen}
        description={aiDescription}
        onDescriptionChange={setAiDescription}
        preview={aiPreview}
        isGenerating={generatePhasesMut.isPending}
        onGenerate={() => {
          generatePhasesMut.mutate(aiDescription, {
            onSuccess: (result) => setAiPreview(result),
            onError: () => toast.error('Erro ao gerar fases. Verifique a configuração de IA.'),
          })
        }}
        onAccept={(aiPhases) => {
          setPhases(aiPhases.map((p) => ({
            name: p.name,
            order: p.order,
            amount: '',
            checklist: [],
          })))
          setAiModalOpen(false)
        }}
        onClose={() => setAiModalOpen(false)}
      />
      <Modal
        isOpen={!!createdProject}
        onClose={closeSuccessModal}
        title={t('successTitle')}
        className="max-w-lg"
      >
        {createdProject && (
          <div className="space-y-4">
            <p className="text-sm text-text-secondary">{t('successSubtitle')}</p>
            <ClientShareSection
              embedded
              projectId={createdProject.id}
              publicUrl={createdProject.publicUrl}
              projectTitle={title}
              clientName={resolvedClient?.name}
              organizationName={createdProject.organization?.name}
            />
            <Button variant="primary" className="w-full mt-2" onClick={closeSuccessModal}>
              {onSuccess ? t('successClose') : t('successGoProject')}
            </Button>
          </div>
        )}
      </Modal>
      {/* Step indicator */}
      <div className="flex items-center justify-center gap-2 flex-wrap">
        {STEPS.map((s, i) => (
          <div key={s} className="flex items-center gap-2">
            <div
              className={`w-7 h-7 rounded-full flex items-center justify-center text-xs font-bold transition-colors ${
                i < stepIndex
                  ? 'bg-accent text-white'
                  : i === stepIndex
                    ? 'bg-accent/20 border-2 border-accent text-accent'
                    : 'bg-surface-hover text-text-disabled border border-border'
              }`}
            >
              {i < stepIndex ? <Check className="w-4 h-4" /> : i + 1}
            </div>
            {i < STEPS.length - 1 && (
              <div className={`h-px w-8 ${i < stepIndex ? 'bg-accent' : 'bg-border'}`} />
            )}
          </div>
        ))}
        <span className="text-text-secondary text-sm">
          {t(`stepLabel.${step}`)}
        </span>
      </div>

      {/* Step: Client */}
      {step === 'client' && (
        <Card>
          <h3 className="text-text-primary font-semibold mb-4">{t('stepClientTitle')}</h3>

          {/* Radio buttons */}
          <div className="flex gap-4 mb-4">
            {[
              { value: false, label: t('clientTypeEmail') },
              { value: true, label: t('clientTypeUnregistered') },
            ].map(({ value, label }) => (
              <button
                key={String(value)}
                type="button"
                onClick={() => setUnregistered(value)}
                className={`flex items-center gap-2 text-sm px-3 py-2 rounded-lg border transition-colors ${
                  unregistered === value
                    ? 'border-accent text-accent bg-accent/10'
                    : 'border-border text-text-secondary hover:border-accent/50'
                }`}
              >
                <span
                  className={`w-4 h-4 rounded-full border-2 flex items-center justify-center flex-shrink-0 ${
                    unregistered === value ? 'border-accent' : 'border-border'
                  }`}
                >
                  {unregistered === value && <span className="w-2 h-2 rounded-full bg-accent" />}
                </span>
                {label}
              </button>
            ))}
          </div>

          {unregistered ? (
            <div className="space-y-3">
              <p className="text-xs text-text-secondary">{t('unregisteredClientHint')}</p>
              <div>
                <label className="block text-xs text-text-secondary mb-1">{t('clientNameLabel')}</label>
                <input
                  type="text"
                  value={clientName}
                  onChange={(e) => setClientName(e.target.value)}
                  placeholder={t('clientNamePlaceholder')}
                  className="w-full bg-surface border border-border rounded-input px-3 py-2 text-text-primary text-sm focus:outline-none focus:border-accent"
                />
              </div>
              <div>
                <label className="block text-xs text-text-secondary mb-1">{t('clientPhoneLabel')}</label>
                <input
                  type="tel"
                  value={clientPhone}
                  onChange={(e) => setClientPhone(e.target.value)}
                  placeholder="+351 912 345 678"
                  className="w-full bg-surface border border-border rounded-input px-3 py-2 text-text-primary text-sm focus:outline-none focus:border-accent"
                />
              </div>
            </div>
          ) : (
            <div>
              <label className="block text-xs text-text-secondary mb-1">{t('selectClientLabel')}</label>
              <select
                value={selectedClientId}
                onChange={(e) => setSelectedClientId(e.target.value)}
                disabled={clientsLoading}
                className="w-full bg-surface border border-border rounded-input px-3 py-2 text-text-primary text-sm focus:outline-none focus:border-accent disabled:opacity-60"
              >
                <option value="">{t('selectClientPlaceholder')}</option>
                {clients?.map((c) => (
                  <option key={c.id} value={c.id}>
                    {c.name} — {c.email}
                  </option>
                ))}
              </select>
            </div>
          )}

          {resolvedClient && (
            <div className="mt-3 p-3 rounded-lg bg-accent/10 border border-accent/30 text-sm">
              <span className="text-accent font-medium">{resolvedClient.name}</span>
              <span className="text-text-secondary ml-2">
                {resolvedClient.isNew ? `(${t('newClient')})` : `(${t('existingClient')})`}
              </span>
            </div>
          )}
          <div className="mt-4 flex justify-between">
            {onCancel ? (
              <Button variant="secondary" onClick={onCancel}>
                {t('cancel')}
              </Button>
            ) : (
              <span />
            )}
            <Button
              variant="primary"
              onClick={handleLookup}
              disabled={(!unregistered && !selectedClientId) || lookupMut.isPending}
            >
              {lookupMut.isPending ? t('searching') : unregistered ? t('searchClient') : t('continueClient')}
              <ChevronRight className="w-4 h-4 ml-1" />
            </Button>
          </div>
        </Card>
      )}

      {/* Step: Project data */}
      {step === 'project' && (
        <Card padding={false} className="overflow-hidden">
          <div className="grid lg:grid-cols-[minmax(0,420px)_minmax(0,1fr)]">
            <div className="p-6 space-y-4 border-b lg:border-b-0 lg:border-r border-border">
              <h3 className="text-text-primary font-semibold">{t('stepProjectTitle')}</h3>

              <div>
                <label className="block text-xs text-text-secondary mb-1">{t('titleLabel')}</label>
                <input
                  type="text"
                  value={title}
                  onChange={(e) => setTitle(e.target.value)}
                  placeholder={t('titlePlaceholder')}
                  className="w-full bg-surface border border-border rounded-input px-3 py-2 text-text-primary text-sm focus:outline-none focus:border-accent"
                />
              </div>

              <div>
                <label className="block text-xs text-text-secondary mb-1">{t('locationLabel')}</label>
                <AddressAutocompleteInput
                  value={location}
                  onChange={setLocation}
                  placeholder={t('locationPlaceholder')}
                />
                {location.latitude !== undefined && (
                  <p className="text-[11px] text-text-disabled mt-1">
                    {location.latitude.toFixed(5)}, {location.longitude!.toFixed(5)}
                  </p>
                )}
              </div>

              <div>
                <label className="block text-xs text-text-secondary mb-1">{t('budgetLabel')}</label>
                <input
                  type="number"
                  value={budget}
                  onChange={(e) => setBudget(e.target.value)}
                  placeholder="0.00"
                  className="w-full bg-surface border border-border rounded-input px-3 py-2 text-text-primary text-sm focus:outline-none focus:border-accent"
                />
              </div>

              <div>
                <label className="block text-xs text-text-secondary mb-1">{t('deadlineLabel')}</label>
                <input
                  type="date"
                  value={deadline}
                  onChange={(e) => setDeadline(e.target.value)}
                  className="w-full bg-surface border border-border rounded-input px-3 py-2 text-text-primary text-sm focus:outline-none focus:border-accent"
                />
              </div>

              <div>
                <label className="block text-xs text-text-secondary mb-1">
                  {t('geofenceRadiusLabel')}
                  {location.latitude == null && (
                    <span className="ml-1 text-text-disabled">({t('geofenceNoCoordsHint')})</span>
                  )}
                </label>
                <div className="flex items-center gap-2">
                  <input
                    type="range"
                    min="50"
                    max="500"
                    step="25"
                    value={geofenceRadiusM}
                    onChange={(e) => setGeofenceRadiusM(e.target.value)}
                    disabled={location.latitude == null}
                    className="flex-1 accent-accent disabled:opacity-40"
                  />
                  <span className="text-sm text-text-primary w-16 text-right">{geofenceRadiusM} m</span>
                </div>
              </div>

              <div className="pt-2 flex justify-between">
                <Button variant="secondary" onClick={() => setStep('client')}>
                  <ChevronLeft className="w-4 h-4 mr-1" /> {t('back')}
                </Button>
                <Button
                  variant="primary"
                  onClick={() => setStep('phases')}
                  disabled={!title || !location.address || !budget}
                >
                  {t('next')} <ChevronRight className="w-4 h-4 ml-1" />
                </Button>
              </div>
            </div>

            <div className="p-3 lg:p-4 bg-surface-hover/40 flex flex-col">
              <AddressMap
                value={location}
                onChange={setLocation}
                className="flex-1 min-h-[420px] lg:min-h-[560px]"
              />
            </div>
          </div>
        </Card>
      )}

      {/* Step: Phases */}
      {step === 'phases' && (
        <Card>
          <div className="flex items-center gap-2 mb-4">
            <h3 className="text-text-primary font-semibold">{t('stepPhasesTitle')}</h3>
            <span className="text-xs text-text-secondary border border-border rounded-full px-2 py-0.5">
              {t('optional')}
            </span>
          </div>

          <div className="mb-4 space-y-2">
            <label className="block text-xs text-text-secondary">{t('templateLabel')}</label>
            <select
              value={selectedTemplateId}
              onChange={(e) => setSelectedTemplateId(e.target.value)}
              disabled={templatesLoading}
              className="w-full bg-surface border border-border rounded-input px-3 py-2 text-text-primary text-sm focus:outline-none focus:border-accent disabled:opacity-60"
            >
              <option value="">{t('templateNone')}</option>
              {activeTemplates?.map((tpl) => (
                <option key={tpl.id} value={tpl.id}>
                  {tpl.name}
                </option>
              ))}
            </select>
            {templatesLoading && (
              <p className="text-xs text-text-muted">{t('templateLoading')}</p>
            )}
            {selectedTemplateId && (
              <p className="text-xs text-text-secondary leading-relaxed">{t('templateHint')}</p>
            )}
            {selectedTemplate && (
              <div className="border border-border rounded-lg bg-surface-hover/50">
                <button
                  type="button"
                  onClick={() => setTemplatePreviewOpen((o) => !o)}
                  className="flex w-full items-center gap-2 px-3 py-2 text-left text-sm font-medium text-text-primary"
                >
                  {templatePreviewOpen ? (
                    <ChevronDown className="w-4 h-4 shrink-0 text-text-secondary" />
                  ) : (
                    <ChevronRight className="w-4 h-4 shrink-0 text-text-secondary" />
                  )}
                  {t('templatePreview')}
                </button>
                {templatePreviewOpen && (
                  <ul className="px-3 pb-3 pt-0 space-y-2 text-sm border-t border-border">
                    {selectedTemplate.phaseTemplates.map((p) => {
                      const clen = Array.isArray(p.checklist) ? p.checklist.length : 0
                      return (
                        <li key={p.id} className="text-text-primary">
                          <span className="font-medium">
                            {p.order}. {p.name}
                          </span>
                          {clen > 0 && (
                            <span className="text-text-secondary ml-1">
                              ({t('templateChecklistItems', { count: clen })})
                            </span>
                          )}
                        </li>
                      )
                    })}
                  </ul>
                )}
              </div>
            )}
          </div>

          {!selectedTemplateId && (
            <>
              {/* AI phase generation button */}
              <button
                type="button"
                onClick={() => { setAiPreview(null); setAiDescription(title || ''); setAiModalOpen(true) }}
                className="mb-4 flex w-full items-center justify-center gap-2 rounded-lg border border-dashed border-accent/40 bg-accent/5 px-4 py-3 text-sm font-medium text-accent transition-colors hover:bg-accent/10"
              >
                <Sparkles className="h-4 w-4" />
                Gerar fases com IA
              </button>

              {phases.length === 0 && (
                <div className="border border-dashed border-border rounded-lg p-6 text-center mb-3">
                  <p className="text-text-secondary text-sm mb-1">{t('phasesEmptyTitle')}</p>
                  <p className="text-text-disabled text-xs">{t('phasesEmptyHint')}</p>
                </div>
              )}
              <div className="space-y-3">
                {phases.map((phase, i) => (
                  <div key={i} className="border border-border rounded-lg p-3 space-y-3">
                    <div className="flex gap-2 items-center">
                      <span className="text-text-disabled text-sm w-5">{i + 1}.</span>
                      <input
                        type="text"
                        value={phase.name}
                        onChange={(e) => updatePhase(i, 'name', e.target.value)}
                        placeholder={t('phaseNamePlaceholder')}
                        className="flex-1 bg-surface border border-border rounded-input px-3 py-2 text-text-primary text-sm focus:outline-none focus:border-accent"
                      />
                      <input
                        type="number"
                        value={phase.amount}
                        onChange={(e) => updatePhase(i, 'amount', e.target.value)}
                        placeholder="0.00"
                        className="w-28 bg-surface border border-border rounded-input px-3 py-2 text-text-primary text-sm focus:outline-none focus:border-accent"
                      />
                      <button onClick={() => removePhase(i)} className="text-error hover:text-error/80">
                        <Trash2 className="w-4 h-4" />
                      </button>
                    </div>
                    <div>
                      <p className="text-xs text-text-secondary mb-2">Checklist da fase</p>
                      <div className="space-y-2">
                        {phase.checklist.map((item, ci) => (
                          <div key={ci} className="flex items-center gap-2">
                            <input
                              type="text"
                              value={item.label}
                              onChange={(e) => updateChecklistItem(i, ci, { label: e.target.value })}
                              placeholder={`Item ${ci + 1}`}
                              className="flex-1 bg-surface border border-border rounded-input px-3 py-2 text-text-primary text-sm focus:outline-none focus:border-accent"
                            />
                            <label className="flex items-center gap-1 text-xs text-text-secondary whitespace-nowrap">
                              <input
                                type="checkbox"
                                checked={item.requiresPhoto}
                                onChange={(e) =>
                                  updateChecklistItem(i, ci, { requiresPhoto: e.target.checked })
                                }
                              />
                              Foto
                            </label>
                            <button
                              type="button"
                              onClick={() => removeChecklistItem(i, ci)}
                              className="text-error hover:text-error/80"
                            >
                              <Trash2 className="w-4 h-4" />
                            </button>
                          </div>
                        ))}
                      </div>
                      <button
                        type="button"
                        onClick={() => addChecklistItem(i)}
                        className="mt-2 text-xs text-accent hover:text-accent/80"
                      >
                        + Adicionar item de checklist
                      </button>
                    </div>
                  </div>
                ))}
              </div>
              {phasesWarning && (
                <p className="mt-2 text-xs text-warning">
                  {t('phasesWarning', { total: phasesTotal.toFixed(2), budget: budgetNum.toFixed(2) })}
                </p>
              )}
              <button
                onClick={addPhase}
                className="mt-3 flex items-center gap-2 text-accent text-sm hover:text-accent/80"
              >
                <PlusCircle className="w-4 h-4" /> {t('addPhase')}
              </button>
            </>
          )}

          <div className="mt-4 flex justify-between">
            <Button variant="secondary" onClick={() => setStep('project')}>
              <ChevronLeft className="w-4 h-4 mr-1" /> {t('back')}
            </Button>
            <Button
              variant="primary"
              onClick={() => setStep('review')}
              disabled={!title || !location.address || !budget}
            >
              {t('next')} <ChevronRight className="w-4 h-4 ml-1" />
            </Button>
          </div>
        </Card>
      )}

      {/* Step: Review */}
      {step === 'review' && resolvedClient && (
        <Card>
          <h3 className="text-text-primary font-semibold mb-4">{t('stepReviewTitle')}</h3>
          <div className="space-y-2 text-sm">
            <ReviewRow
              label={t('emailLabel')}
              value={resolvedClient.unregistered ? t('clientTypeUnregistered') : resolvedClient.email}
            />
            <ReviewRow label={t('titleLabel')} value={title} />
            <ReviewRow label={t('locationLabel')} value={location.address} />
            <ReviewRow label={t('budgetLabel')} value={`€ ${parseFloat(budget).toFixed(2)}`} />
            {deadline && <ReviewRow label={t('deadlineLabel')} value={deadline} />}
            {selectedTemplateId && selectedTemplate && (
              <div className="pt-2 border-t border-border">
                <p className="text-text-secondary text-xs mb-1">{t('templateLabelReview')}</p>
                <p className="text-text-primary font-medium">{selectedTemplate.name}</p>
                <ul className="mt-1 text-sm text-text-secondary list-disc list-inside">
                  {selectedTemplate.phaseTemplates.map((p) => (
                    <li key={p.id}>
                      {p.order}. {p.name}
                    </li>
                  ))}
                </ul>
              </div>
            )}
            {!selectedTemplateId && phases.filter((p) => p.name).length > 0 && (
              <div className="pt-2 border-t border-border">
                <p className="text-text-secondary text-xs mb-1">{t('phasesLabel')}</p>
                {phases.filter((p) => p.name).map((p, i) => (
                  <p key={i} className="text-text-primary">
                    {p.order}. {p.name} — € {parseFloat(p.amount || '0').toFixed(2)}
                  </p>
                ))}
              </div>
            )}
            {!selectedTemplateId && phases.filter((p) => p.name).length === 0 && (
              <div className="pt-2 border-t border-border">
                <p className="text-xs text-warning">{t('phasesNoneWarning')}</p>
              </div>
            )}
          </div>
          <div className="mt-6 flex flex-wrap justify-between gap-3">
            <Button variant="secondary" onClick={() => setStep('phases')}>
              <ChevronLeft className="w-4 h-4 mr-1" /> {t('back')}
            </Button>
            <div className="flex gap-2">
              <Button
                variant="secondary"
                onClick={() => handleSubmit(false)}
                disabled={createMut.isPending}
              >
                {t('saveDraft')}
              </Button>
              <Button
                variant="primary"
                onClick={() => handleSubmit(true)}
                disabled={createMut.isPending}
              >
                {createMut.isPending ? t('creating') : t('createAndSubmit')}
              </Button>
            </div>
          </div>
        </Card>
      )}
    </div>
  )
}

function AiPhasesModal({
  open,
  description,
  onDescriptionChange,
  preview,
  onGenerate,
  isGenerating,
  onAccept,
  onClose,
}: {
  open: boolean
  description: string
  onDescriptionChange: (v: string) => void
  preview: AiPhase[] | null
  onGenerate: () => void
  isGenerating: boolean
  onAccept: (phases: AiPhase[]) => void
  onClose: () => void
}) {
  if (!open) return null
  return (
    <div
      className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 backdrop-blur-sm p-4"
      onClick={(e) => { if (e.target === e.currentTarget) onClose() }}
    >
      <div className="w-full max-w-md rounded-xl border border-border bg-surface shadow-2xl overflow-hidden">
        <div className="flex items-center gap-3 border-b border-border px-5 py-4">
          <Sparkles className="h-4 w-4 text-accent" />
          <h3 className="flex-1 text-sm font-semibold text-text-primary">Gerar fases com IA</h3>
          <button type="button" onClick={onClose} className="text-text-disabled hover:text-text-secondary">
            <X className="h-4 w-4" />
          </button>
        </div>

        <div className="p-5 space-y-4">
          <div>
            <label className="block text-xs text-text-secondary mb-1.5">Descreva a obra e o que precisa ser feito</label>
            <textarea
              rows={4}
              value={description}
              onChange={(e) => onDescriptionChange(e.target.value)}
              placeholder="Ex: Renovação de apartamento T3 — pintura, electricidade, canalização e pavimento em madeira"
              className="w-full resize-none rounded-lg border border-border bg-surface px-3 py-2 text-sm text-text-primary placeholder-text-disabled focus:border-accent focus:outline-none focus:ring-1 focus:ring-accent"
            />
          </div>

          {preview && preview.length > 0 && (
            <div className="rounded-lg border border-border bg-surface-hover/50 p-3 space-y-1.5">
              <p className="text-xs font-medium text-text-secondary mb-2">Fases geradas — revise e confirme:</p>
              {preview.map((p, i) => (
                <div key={i} className="flex items-center gap-2 text-sm">
                  <span className="flex h-5 w-5 shrink-0 items-center justify-center rounded-full border border-accent/30 bg-accent/10 text-[10px] font-bold text-accent">
                    {p.order}
                  </span>
                  <span className="flex-1 text-text-primary">{p.name}</span>
                  {p.estimatedHours && (
                    <span className="text-xs text-text-muted">~{p.estimatedHours}h</span>
                  )}
                </div>
              ))}
            </div>
          )}
        </div>

        <div className="flex gap-2 border-t border-border px-5 pb-5 pt-3">
          <Button variant="secondary" onClick={onGenerate} disabled={isGenerating || !description.trim()} className="flex-1">
            {isGenerating ? 'Gerando…' : preview ? 'Regerar' : 'Gerar fases'}
          </Button>
          {preview && (
            <Button variant="primary" onClick={() => onAccept(preview)} className="flex-1">
              <Check className="h-4 w-4 mr-1" /> Usar estas fases
            </Button>
          )}
        </div>
      </div>
    </div>
  )
}

function ReviewRow({ label, value }: { label: string; value: string }) {
  return (
    <div className="flex gap-2">
      <span className="text-text-secondary w-28 flex-shrink-0">{label}:</span>
      <span className="text-text-primary">{value}</span>
    </div>
  )
}
