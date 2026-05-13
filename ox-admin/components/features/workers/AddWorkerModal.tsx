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
  const [password, setPassword] = useState('')
  const [passwordConfirm, setPasswordConfirm] = useState('')
  const [phone, setPhone] = useState('')
  const [skillsRaw, setSkillsRaw] = useState('')
  const [formError, setFormError] = useState('')

  const reset = () => {
    setName('')
    setEmail('')
    setPassword('')
    setPasswordConfirm('')
    setPhone('')
    setSkillsRaw('')
    setFormError('')
  }

  const handleClose = () => {
    reset()
    onClose()
  }

  const MIN_PASSWORD = 8
  const canSubmit =
    name.trim().length > 0 &&
    email.trim().length > 0 &&
    password.length >= MIN_PASSWORD &&
    !createWorker.isPending

  const handleSubmit = (e: FormEvent) => {
    e.preventDefault()
    setFormError('')
    if (password.length < MIN_PASSWORD) {
      setFormError(t('addWorkerPasswordTooShort'))
      return
    }
    if (password !== passwordConfirm) {
      setFormError(t('addWorkerPasswordMismatch'))
      return
    }
    if (!canSubmit) return
    const skills = skillsRaw
      .split(',')
      .map((s) => s.trim())
      .filter(Boolean)
    createWorker.mutate(
      {
        name: name.trim(),
        email: email.trim(),
        password,
        phone: phone.trim() || undefined,
        skills: skills.length ? skills : undefined,
      },
      {
        onSuccess: () => {
          toast.success(t('toastWorkerCreated'))
          handleClose()
        },
        onError: (err: unknown) => {
          const msg =
            (err as { response?: { data?: { message?: string | string[] } } })?.response?.data
              ?.message
          const text = Array.isArray(msg) ? msg[0] : msg
          toast.error(text ?? t('toastWorkerCreateError'))
        },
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
        {formError ? (
          <p className="text-sm text-error" role="alert">
            {formError}
          </p>
        ) : null}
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
          label={t('addWorkerPasswordLabel')}
          name="password"
          type="password"
          value={password}
          onChange={(e) => setPassword(e.target.value)}
          autoComplete="new-password"
          required
        />
        <p className="text-xs text-text-secondary -mt-2">{t('addWorkerPasswordHint')}</p>
        <Input
          label={t('addWorkerPasswordConfirmLabel')}
          name="passwordConfirm"
          type="password"
          value={passwordConfirm}
          onChange={(e) => setPasswordConfirm(e.target.value)}
          autoComplete="new-password"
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
