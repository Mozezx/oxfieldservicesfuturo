'use client'

import { useState, useEffect } from 'react'
import { useTranslations } from 'next-intl'
import { Input } from '@/components/ui/Input'
import { Loader2 } from 'lucide-react'
import type { ToolCategory } from '@/lib/queries/useTools'

type Props = {
  initial?: ToolCategory | null
  onSubmit: (name: string) => Promise<void>
  onCancel?: () => void
  isPending?: boolean
}

export function CategoryForm({ initial, onSubmit, onCancel, isPending }: Props) {
  const t = useTranslations('toolsPage')
  const [name, setName] = useState(initial?.name ?? '')

  useEffect(() => {
    setName(initial?.name ?? '')
  }, [initial])

  async function handleSubmit(e: React.FormEvent) {
    e.preventDefault()
    if (!name.trim()) return
    await onSubmit(name.trim())
  }

  return (
    <form onSubmit={handleSubmit} className="space-y-3">
      <Input
        label={t('categoryName')}
        value={name}
        onChange={(e) => setName(e.target.value)}
        required
      />
      <div className="flex gap-2">
        <button
          type="submit"
          disabled={isPending || !name.trim()}
          className="flex items-center gap-2 px-3 py-1.5 rounded-btn bg-accent text-white text-sm font-semibold disabled:opacity-40 hover:bg-accent-hover transition-colors"
        >
          {isPending ? <Loader2 className="w-4 h-4 animate-spin" /> : null}
          {initial ? t('save') : t('addCategory')}
        </button>
        {onCancel && (
          <button
            type="button"
            onClick={onCancel}
            className="px-3 py-1.5 rounded-btn border border-border text-text-secondary text-sm hover:bg-surface-hover transition-colors"
          >
            {t('back')}
          </button>
        )}
      </div>
    </form>
  )
}
