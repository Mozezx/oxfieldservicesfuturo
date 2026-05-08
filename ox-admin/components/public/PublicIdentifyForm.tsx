'use client'

import { useState } from 'react'
import { portalCopy } from './labels'
import { Button } from '@/components/ui/Button'
import { Input } from '@/components/ui/Input'
import { publicApiHeaders } from '@/lib/publicPortal'

const API_BASE = process.env.NEXT_PUBLIC_API_URL ?? 'http://localhost:3000'

export function PublicIdentifyForm({ token }: { token: string }) {
  const [name, setName] = useState('')
  const [email, setEmail] = useState('')
  const [busy, setBusy] = useState(false)
  const [error, setError] = useState<string | null>(null)
  const [done, setDone] = useState(false)

  async function submit(e: React.FormEvent) {
    e.preventDefault()
    setError(null)
    setBusy(true)
    try {
      const headers: Record<string, string> = {
        'Content-Type': 'application/json',
        ...publicApiHeaders(),
      }
      const res = await fetch(
        `${API_BASE}/projects/public/${encodeURIComponent(token)}/identify`,
        {
          method: 'POST',
          headers,
          body: JSON.stringify({ name: name.trim(), email: email.trim() }),
        },
      )
      if (!res.ok) {
        const msg = await res.text()
        throw new Error(msg || res.statusText)
      }
      setDone(true)
    } catch (err) {
      setError(err instanceof Error ? err.message : portalCopy.identifyError)
    } finally {
      setBusy(false)
    }
  }

  if (done) {
    return (
      <p className="text-sm text-success" role="status">
        {portalCopy.identifySuccess}
      </p>
    )
  }

  return (
    <form onSubmit={submit} className="space-y-3">
      <p className="text-sm text-text-secondary">{portalCopy.identifySubtitle}</p>
      <div className="grid gap-2 sm:grid-cols-2">
        <Input
          value={name}
          onChange={(e) => setName(e.target.value)}
          placeholder={portalCopy.identifyName}
          required
          maxLength={200}
          className="text-sm"
          autoComplete="name"
        />
        <Input
          type="email"
          value={email}
          onChange={(e) => setEmail(e.target.value)}
          placeholder={portalCopy.identifyEmail}
          required
          maxLength={320}
          className="text-sm"
          autoComplete="email"
        />
      </div>
      {error && <p className="text-xs text-error">{error}</p>}
      <Button type="submit" variant="secondary" size="sm" disabled={busy}>
        {busy ? portalCopy.sending : portalCopy.identifySubmit}
      </Button>
    </form>
  )
}
