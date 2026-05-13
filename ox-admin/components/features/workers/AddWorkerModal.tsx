'use client'

import { useState, type FormEvent } from 'react'
import { useTranslations } from 'next-intl'
import toast from 'react-hot-toast'
import { Modal } from '@/components/ui/Modal'
import { Button } from '@/components/ui/Button'
import { Input } from '@/components/ui/Input'
import { useCreateWorker } from '@/lib/queries/useWorkers'

type Props = {
  isOpen: boolean
  onClose: () => void
}

export function AddWorkerModal({ isOpen, onClose }: Props) {
  const t = useTranslations('workers')
  const tCommon = useTranslations('common')
  const createWorker = useCreateWorker()
  const [name, setName] = useState('')
  const [email, setEmail] = useState('')
  const [phone, setPhone] = useState('')
  const [skillsRaw, setSkillsRaw] = useState('')

  const reset = () => {
    setName('')
    setEmail('')
    setPhone('')
    setSkillsRaw('')
  }

  const handleClose = () => {
    reset()
    onClose()
  }

  const canSubmit =
    name.trim().length > 0 && email.trim().length > 0 && !createWorker.isPending

  const handleSubmit = (e: FormEvent) => {
    e.preventDefault()
    if (!canSubmit) return
    const skills = skillsRaw
      .split(',')
      .map((s) => s.trim())
      .filter(Boolean)
    createWorker.mutate(
      {
        name: name.trim(),
        email: email.trim(),
        phone: phone.trim() || undefined,
        skills: skills.length ? skills : undefined,
      },
      {
        onSuccess: () => {
          toast.success(t('toastWorkerCreated'))
          handleClose()
        },
        onError: () => toast.error(t('toastWorkerCreateError')),
      },
    )
  }

  return (
    <Modal
      isOpen={isOpen}
      onClose={handleClose}
      title={t('addWorkerModalTitle')}
    >
      <form onSubmit={handleSubmit} className="space-y-4">
        <Input
          label={t('addWorkerNameLabel')}
          name="name"
          value={name}
          onChange={(e) => setName(e.target.value)}
          autoComplete="name"
          required
        />
        <Input
          label={t('addWorkerEmailLabel')}
          name="email"
          type="email"
          value={email}
          onChange={(e) => setEmail(e.target.value)}
          autoComplete="email"
          required
        />
        <Input
          label={t('addWorkerPhoneLabel')}
          name="phone"
          type="tel"
          value={phone}
          onChange={(e) => setPhone(e.target.value)}
          autoComplete="tel"
        />
        <div className="flex flex-col gap-1.5">
          <label className="text-sm font-medium text-text-primary">
            {t('addWorkerSkillsLabel')}
          </label>
          <input
            name="skills"
            value={skillsRaw}
            onChange={(e) => setSkillsRaw(e.target.value)}
            placeholder={t('addWorkerSkillsPlaceholder')}
            className="w-full bg-surface border border-border rounded-input px-4 py-2.5 text-text-primary placeholder:text-text-disabled focus:outline-none focus:border-accent focus:ring-1 focus:ring-accent/30 transition-colors text-sm"
          />
          <p className="text-xs text-text-secondary">{t('addWorkerSkillsHint')}</p>
        </div>
        <div className="flex justify-end gap-2 pt-2">
          <Button type="button" variant="secondary" onClick={handleClose}>
            {tCommon('cancel')}
          </Button>
          <Button type="submit" isLoading={createWorker.isPending} disabled={!canSubmit}>
            {t('addWorkerSubmit')}
          </Button>
        </div>
      </form>
    </Modal>
  )
}
