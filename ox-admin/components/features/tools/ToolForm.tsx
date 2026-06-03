'use client'

import { useState, useEffect } from 'react'
import { useTranslations } from 'next-intl'
import { Input } from '@/components/ui/Input'
import { Loader2 } from 'lucide-react'
import type { Tool, ToolCategory } from '@/lib/queries/useTools'
import { parseToolPrice } from '@/lib/queries/useTools'

export type ToolFormPayload = {
  name: string
  categoryId: string
  description?: string
  brand?: string
  productCode?: string
  price?: number
  stock?: number
  active?: boolean
  image: File | null
}

type Props = {
  categories: ToolCategory[]
  initial?: Tool | null
  mode?: 'checkout' | 'store'
  onSubmit: (payload: ToolFormPayload) => Promise<void>
  submitLabel: string
  isPending?: boolean
}

export function ToolForm({
  categories,
  initial,
  mode = 'checkout',
  onSubmit,
  submitLabel,
  isPending,
}: Props) {
  const t = useTranslations('toolsPage')
  const tStore = useTranslations('storeWorkerPage')
  const [name, setName] = useState(initial?.name ?? '')
  const [categoryId, setCategoryId] = useState(initial?.categoryId ?? '')
  const [description, setDescription] = useState(initial?.description ?? '')
  const [brand, setBrand] = useState(initial?.brand ?? '')
  const [productCode, setProductCode] = useState(initial?.productCode ?? '')
  const [price, setPrice] = useState(
    initial?.price != null ? String(parseToolPrice(initial.price) ?? '') : '',
  )
  const [stock, setStock] = useState(String(initial?.stock ?? 0))
  const [active, setActive] = useState(initial?.active !== false)
  const [image, setImage] = useState<File | null>(null)

  useEffect(() => {
    if (initial) {
      setName(initial.name)
      setCategoryId(initial.categoryId)
      setDescription(initial.description ?? '')
      setBrand(initial.brand ?? '')
      setProductCode(initial.productCode ?? '')
      setPrice(initial.price != null ? String(parseToolPrice(initial.price) ?? '') : '')
      setStock(String(initial.stock ?? 0))
      setActive(initial.active !== false)
    }
  }, [initial])

  async function handleSubmit(e: React.FormEvent) {
    e.preventDefault()
    if (!name.trim() || !categoryId) return

    const payload: ToolFormPayload = {
      name: name.trim(),
      categoryId,
      image,
    }

    if (mode === 'store') {
      payload.description = description.trim()
      payload.brand = brand.trim()
      payload.productCode = productCode.trim()
      payload.price = price.trim() ? Number(price) : undefined
      payload.stock = stock.trim() ? Number(stock) : 0
      payload.active = active
    }

    await onSubmit(payload)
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

      {mode === 'store' ? (
        <>
          <Input
            label={tStore('brandLabel')}
            value={brand}
            onChange={(e) => setBrand(e.target.value)}
          />
          <Input
            label={tStore('productCodeLabel')}
            value={productCode}
            onChange={(e) => setProductCode(e.target.value)}
          />
          <div>
            <label className="block text-xs text-text-secondary mb-1 font-medium">
              {tStore('descriptionLabel')}
            </label>
            <textarea
              value={description}
              onChange={(e) => setDescription(e.target.value)}
              rows={3}
              className="w-full px-3 py-2 rounded-input bg-surface border border-border text-text-primary text-sm focus:outline-none focus:border-accent resize-y"
            />
          </div>
          <div className="grid grid-cols-2 gap-3">
            <Input
              label={tStore('priceLabel')}
              type="number"
              min={0}
              step="0.01"
              value={price}
              onChange={(e) => setPrice(e.target.value)}
            />
            <Input
              label={tStore('stockLabel')}
              type="number"
              min={0}
              step="1"
              value={stock}
              onChange={(e) => setStock(e.target.value)}
            />
          </div>
          <label className="flex cursor-pointer items-center gap-2 text-sm text-text-secondary select-none">
            <input
              type="checkbox"
              checked={active}
              onChange={(e) => setActive(e.target.checked)}
              className="accent-accent"
            />
            {tStore('activeLabel')}
          </label>
        </>
      ) : null}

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
