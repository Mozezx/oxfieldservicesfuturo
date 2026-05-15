'use client'

import { useState, type FormEvent } from 'react'
import { useTranslations } from 'next-intl'
import toast from 'react-hot-toast'
import { Modal } from '@/components/ui/Modal'
import { Button } from '@/components/ui/Button'
import { Input } from '@/components/ui/Input'
import { useCreateInspector } from '@/lib/queries/useInspectors'

type Props = {
  isOpen: boolean
  onClose: () => void
}

export function AddInspectorModal({ isOpen, onClose }: Props) {
  const t = useTranslations('inspectors')
  const tCommon = useTranslations('common')
  const createInspector = useCreateInspector()
  const [name, setName] = useState('')
  const [email, setEmail] = useState('')
  const [password, setPassword] = useState('')
  const [passwordConfirm, setPasswordConfirm] = useState('')
  const [phone, setPhone] = useState('')
  const [formError, setFormError] = useState('')

  const reset = () => {
    setName('')
    setEmail('')
    setPassword('')
    setPasswordConfirm('')
    setPhone('')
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
    !createInspector.isPending

  const handleSubmit = (e: FormEvent) => {
    e.preventDefault()
    setFormError('')
    if (password.length < MIN_PASSWORD) {
      setFormError(t('addPasswordTooShort'))
      return
    }
    if (password !== passwordConfirm) {
      setFormError(t('addPasswordMismatch'))
      return
    }
    if (!canSubmit) return
    createInspector.mutate(
      {
        name: name.trim(),
        email: email.trim(),
        password,
        phone: phone.trim() || undefined,
      },
      {
        onSuccess: () => {
          toast.success(t('toastCreated'))
          handleClose()
        },
        onError: (err: unknown) => {
          const msg =
            (err as { response?: { data?: { message?: string | string[] } } })?.response?.data
              ?.message
          const text = Array.isArray(msg) ? msg[0] : msg
          toast.error(text ?? t('toastCreateError'))
        },
      },
    )
  }

  return (
    <Modal isOpen={isOpen} onClose={handleClose} title={t('addModalTitle')}>
      <form onSubmit={handleSubmit} className="space-y-4">
        {formError ? (
          <p className="text-sm text-error" role="alert">
            {formError}
          </p>
        ) : null}
        <Input
          label={t('addNameLabel')}
          name="name"
          value={name}
          onChange={(e) => setName(e.target.value)}
          autoComplete="name"
          required
        />
        <Input
          label={t('addEmailLabel')}
          name="email"
          type="email"
          value={email}
          onChange={(e) => setEmail(e.target.value)}
          autoComplete="email"
          required
        />
        <Input
          label={t('addPasswordLabel')}
          name="password"
          type="password"
          value={password}
          onChange={(e) => setPassword(e.target.value)}
          autoComplete="new-password"
          required
        />
        <p className="text-xs text-text-secondary -mt-2">{t('addPasswordHint')}</p>
        <Input
          label={t('addPasswordConfirmLabel')}
          name="passwordConfirm"
          type="password"
          value={passwordConfirm}
          onChange={(e) => setPasswordConfirm(e.target.value)}
          autoComplete="new-password"
          required
        />
        <Input
          label={t('addPhoneLabel')}
          name="phone"
          type="tel"
          value={phone}
          onChange={(e) => setPhone(e.target.value)}
          autoComplete="tel"
        />
        <div className="flex justify-end gap-2 pt-2">
          <Button type="button" variant="secondary" onClick={handleClose}>
            {tCommon('cancel')}
          </Button>
          <Button type="submit" isLoading={createInspector.isPending} disabled={!canSubmit}>
            {t('addSubmit')}
          </Button>
        </div>
      </form>
    </Modal>
  )
}
