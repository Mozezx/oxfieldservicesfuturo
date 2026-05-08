'use client'

import { useState, useEffect } from 'react'
import { useTranslations } from 'next-intl'
import { Input } from '@/components/ui/Input'
import { Loader2 } from 'lucide-react'
import type { Tool, ToolCategory } from '@/lib/queries/useTools'

type Props = {
  categories: ToolCategory[]
  initial?: Tool | null
  onSubmit: (payload: { name: string; categoryId: string; image: File | null }) => Promise<void>
  submitLabel: string
  isPending?: boolean
}

export function ToolForm({
  categories,
  initial,
  onSubmit,
  submitLabel,
  isPending,
}: Props) {
  const t = useTranslations('toolsPage')
  const [name, setName] = useState(initial?.name ?? '')
  const [categoryId, setCategoryId] = useState(initial?.categoryId ?? '')
  const [image, setImage] = useState<File | null>(null)

  useEffect(() => {
    if (initial) {
      setName(initial.name)
      setCategoryId(initial.categoryId)
    }
  }, [initial])

  async function handleSubmit(e: React.FormEvent) {
    e.preventDefault()
    if (!name.trim() || !categoryId) return
    await onSubmit({ name: name.trim(), categoryId, image })
  }

  return (
    <form onSubmit={handleSubmit} className="w-full space-y-4">
      <Input
        label={t('nameLabel')}
        value={name}
        onChange={(e) => setName(e.target.value)}
        required
      />
      <div>
        <label className="block text-xs text-text-secondary mb-1 font-medium">{t('categoryLabel')}</label>
        <select
          value={categoryId}
          onChange={(e) => setCategoryId(e.target.value)}
          required
          className="w-full px-3 py-2 rounded-input bg-surface border border-border text-text-primary text-sm focus:outline-none focus:border-accent"
        >
          <option value="">{t('filterCategory')}</option>
          {categories.map((c) => (
            <option key={c.id} value={c.id}>
              {c.name}
            </option>
          ))}
        </select>
      </div>
      <div>
        <label className="block text-xs text-text-secondary mb-1 font-medium">{t('imageLabel')}</label>
        <input
          type="file"
          accept="image/jpeg,image/png,image/webp"
          onChange={(e) => setImage(e.target.files?.[0] ?? null)}
          className="text-sm text-text-secondary w-full"
        />
      </div>
      {initial?.imageUrl && (
        <p className="text-xs text-text-secondary">
          URL atual: {initial.imageUrl.slice(0, 48)}…
        </p>
      )}
      <button
        type="submit"
        disabled={isPending || !name.trim() || !categoryId}
        className="flex items-center gap-2 px-4 py-2 rounded-btn bg-accent text-white text-sm font-semibold disabled:opacity-40 hover:bg-accent-hover transition-colors"
      >
        {isPending ? <Loader2 className="w-4 h-4 animate-spin" /> : null}
        {submitLabel}
      </button>
    </form>
  )
}
