'use client'

import { useState } from 'react'
import { portalCopy } from './labels'
import { Button } from '@/components/ui/Button'
import { Input } from '@/components/ui/Input'

import { publicApiHeaders } from '@/lib/publicPortal'

const API_BASE = process.env.NEXT_PUBLIC_API_URL ?? 'http://localhost:3000'

function apiHeaders(): Record<string, string> {
  return {
    'Content-Type': 'application/json',
    ...publicApiHeaders(),
  }
}

export function PublicCommentForm({
  token,
  phaseId,
  onCreated,
}: {
  token: string
  phaseId: string
  onCreated: (comment: { id: string; authorName: string; body: string; createdAt: string }) => void
}) {
  const [name, setName] = useState('')
  const [body, setBody] = useState('')
  const [busy, setBusy] = useState(false)
  const [error, setError] = useState<string | null>(null)

  async function submit(e: React.FormEvent) {
    e.preventDefault()
    setError(null)
    setBusy(true)
    try {
      const res = await fetch(
        `${API_BASE}/projects/public/${encodeURIComponent(token)}/phases/${encodeURIComponent(phaseId)}/comments`,
        {
          method: 'POST',
          headers: apiHeaders(),
          body: JSON.stringify({ authorName: name.trim(), body: body.trim() }),
        },
      )
      if (!res.ok) {
        const msg = await res.text()
        throw new Error(msg || res.statusText)
      }
      const created = (await res.json()) as {
        id: string
        authorName: string
        body: string
        createdAt: string
      }
      onCreated(created)
      setBody('')
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Failed')
    } finally {
      setBusy(false)
    }
  }

  return (
    <form onSubmit={submit} className="mt-3 space-y-2 rounded-lg border border-border bg-surface p-3">
      <p className="text-xs font-medium text-text-secondary">{portalCopy.leaveComment}</p>
      <Input
        value={name}
        onChange={(e) => setName(e.target.value)}
        placeholder={portalCopy.namePlaceholder}
        required
        maxLength={120}
        className="text-sm"
      />
      <textarea
        value={body}
        onChange={(e) => setBody(e.target.value)}
        placeholder={portalCopy.messagePlaceholder}
        required
        maxLength={4000}
        rows={3}
        className="w-full rounded-btn border border-border bg-surface px-3 py-2 text-sm text-text-primary placeholder:text-text-disabled"
      />
      {error && <p className="text-xs text-error">{error}</p>}
      <Button type="submit" variant="secondary" size="sm" disabled={busy}>
        {busy ? portalCopy.sending : portalCopy.submit}
      </Button>
    </form>
  )
}
