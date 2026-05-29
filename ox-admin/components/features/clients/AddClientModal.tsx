'use client'

import { useState, type FormEvent } from 'react'
import { useTranslations } from 'next-intl'
import toast from 'react-hot-toast'
import { Modal } from '@/components/ui/Modal'
import { Button } from '@/components/ui/Button'
import { Input } from '@/components/ui/Input'
import { useLookupOrCreateClient } from '@/lib/queries/useClients'

type Props = {
  isOpen: boolean
  onClose: () => void
}

export function AddClientModal({ isOpen, onClose }: Props) {
  const t = useTranslations('clients')
  const tCommon = useTranslations('common')
  const lookupClient = useLookupOrCreateClient()
  const [unregistered, setUnregistered] = useState(false)
  const [name, setName] = useState('')
  const [email, setEmail] = useState('')
  const [phone, setPhone] = useState('')

  const reset = () => {
    setUnregistered(false)
    setName('')
    setEmail('')
    setPhone('')
  }

  const handleClose = () => {
    reset()
    onClose()
  }

  const canSubmit =
    (unregistered || email.trim().length > 0) && name.trim().length > 0 && !lookupClient.isPending

  const handleSubmit = (e: FormEvent) => {
    e.preventDefault()
    if (!canSubmit) return
    lookupClient.mutate(
      unregistered
        ? { unregistered: true, name: name.trim(), phone: phone.trim() || undefined }
        : {
            email: email.trim(),
            name: name.trim(),
            phone: phone.trim() || undefined,
          },
      {
        onSuccess: (res) => {
          toast.success(res.isNew ? t('toastCreated') : t('toastFound'))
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
        <label className="flex items-start gap-3 cursor-pointer">
          <input
            type="checkbox"
            checked={unregistered}
            onChange={(e) => setUnregistered(e.target.checked)}
            className="mt-1 rounded border-border"
          />
          <span className="text-sm text-text-secondary">{t('addUnregisteredHint')}</span>
        </label>
        <Input
          label={t('addNameLabel')}
          name="name"
          value={name}
          onChange={(e) => setName(e.target.value)}
          autoComplete="name"
          required
        />
        {!unregistered ? (
          <Input
            label={t('addEmailLabel')}
            name="email"
            type="email"
            value={email}
            onChange={(e) => setEmail(e.target.value)}
            autoComplete="email"
            required
          />
        ) : null}
        <Input
          label={t('addPhoneLabel')}
          name="phone"
          type="tel"
          value={phone}
          onChange={(e) => setPhone(e.target.value)}
          autoComplete="tel"
        />
        <p className="text-xs text-text-secondary">{t('addFootnote')}</p>
        <div className="flex justify-end gap-2 pt-2">
          <Button type="button" variant="secondary" onClick={handleClose}>
            {tCommon('cancel')}
          </Button>
          <Button type="submit" isLoading={lookupClient.isPending} disabled={!canSubmit}>
            {t('addSubmit')}
          </Button>
        </div>
      </form>
    </Modal>
  )
}
