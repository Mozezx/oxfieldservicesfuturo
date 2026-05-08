'use client'

import { useState } from 'react'
import toast from 'react-hot-toast'
import { PlusCircle, Trash2 } from 'lucide-react'
import { Button } from '@/components/ui/Button'
import { Modal } from '@/components/ui/Modal'
import { useAddProjectPhase } from '@/lib/queries/useProjects'

interface Props {
  projectId: string
  isOpen: boolean
  onClose: () => void
}

interface ChecklistItem {
  label: string
  requiresPhoto: boolean
}

export function AddPhaseModal({ projectId, isOpen, onClose }: Props) {
  const [name, setName] = useState('')
  const [amount, setAmount] = useState('')
  const [checklist, setChecklist] = useState<ChecklistItem[]>([])
  const addMut = useAddProjectPhase(projectId)

  function reset() {
    setName('')
    setAmount('')
    setChecklist([])
  }

  function handleClose() {
    reset()
    onClose()
  }

  function addItem() {
    setChecklist((prev) => [...prev, { label: '', requiresPhoto: false }])
  }

  function removeItem(i: number) {
    setChecklist((prev) => prev.filter((_, idx) => idx !== i))
  }

  function updateItem(i: number, patch: Partial<ChecklistItem>) {
    setChecklist((prev) => prev.map((item, idx) => (idx === i ? { ...item, ...patch } : item)))
  }

  async function handleSubmit() {
    if (!name.trim() || !amount) return
    try {
      await addMut.mutateAsync({
        name: name.trim(),
        amount: parseFloat(amount),
        checklist: checklist.filter((c) => c.label.trim()),
      })
      toast.success('Fase adicionada')
      handleClose()
    } catch {
      toast.error('Erro ao adicionar fase')
    }
  }

  return (
    <Modal isOpen={isOpen} onClose={handleClose} title="Adicionar fase" className="max-w-md">
      <div className="space-y-4">
        <div>
          <label className="block text-xs text-text-secondary mb-1">Nome da fase *</label>
          <input
            type="text"
            value={name}
            onChange={(e) => setName(e.target.value)}
            placeholder="Ex: Demolição"
            className="w-full bg-surface border border-border rounded-input px-3 py-2 text-text-primary text-sm focus:outline-none focus:border-accent"
          />
        </div>
        <div>
          <label className="block text-xs text-text-secondary mb-1">Valor (€) *</label>
          <input
            type="number"
            value={amount}
            onChange={(e) => setAmount(e.target.value)}
            placeholder="0.00"
            min={0}
            className="w-full bg-surface border border-border rounded-input px-3 py-2 text-text-primary text-sm focus:outline-none focus:border-accent"
          />
        </div>

        <div>
          <p className="text-xs text-text-secondary mb-2">Checklist da fase (opcional)</p>
          <div className="space-y-2">
            {checklist.map((item, i) => (
              <div key={i} className="flex items-center gap-2">
                <input
                  type="text"
                  value={item.label}
                  onChange={(e) => updateItem(i, { label: e.target.value })}
                  placeholder={`Item ${i + 1}`}
                  className="flex-1 bg-surface border border-border rounded-input px-3 py-2 text-text-primary text-sm focus:outline-none focus:border-accent"
                />
                <label className="flex items-center gap-1 text-xs text-text-secondary whitespace-nowrap">
                  <input
                    type="checkbox"
                    checked={item.requiresPhoto}
                    onChange={(e) => updateItem(i, { requiresPhoto: e.target.checked })}
                  />
                  Foto
                </label>
                <button type="button" onClick={() => removeItem(i)} className="text-error hover:text-error/80">
                  <Trash2 className="w-4 h-4" />
                </button>
              </div>
            ))}
          </div>
          <button
            type="button"
            onClick={addItem}
            className="mt-2 text-xs text-accent hover:text-accent/80 flex items-center gap-1"
          >
            <PlusCircle className="w-3.5 h-3.5" /> Adicionar item
          </button>
        </div>

        <div className="flex justify-end gap-2 pt-2">
          <Button variant="secondary" onClick={handleClose}>
            Cancelar
          </Button>
          <Button
            variant="primary"
            onClick={handleSubmit}
            disabled={!name.trim() || !amount || addMut.isPending}
          >
            {addMut.isPending ? 'A adicionar…' : 'Adicionar fase'}
          </Button>
        </div>
      </div>
    </Modal>
  )
}
