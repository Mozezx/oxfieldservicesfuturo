'use client'

import { useEffect, useState } from 'react'
import { createPortal } from 'react-dom'
import { motion, AnimatePresence } from 'framer-motion'
import { X, Tags } from 'lucide-react'
import { Link } from '@/i18n/navigation'
import { useTranslations } from 'next-intl'
import { ToolCategoriesManager } from '@/components/features/tools/ToolCategoriesManager'

/**
 * Painel lateral (slide-over) para gerir categorias do catálogo. Substitui a antiga
 * coluna fixa espremida à direita do grid — o conteúdo principal volta a ocupar a
 * largura toda e as categorias abrem sob demanda.
 */
export function CategoriesDrawer({
  isOpen,
  onClose,
}: {
  isOpen: boolean
  onClose: () => void
}) {
  const t = useTranslations('toolsPage')
  const [mounted, setMounted] = useState(false)

  useEffect(() => setMounted(true), [])

  // Trava o scroll do body e fecha no ESC enquanto aberto.
  useEffect(() => {
    if (!isOpen) return
    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape') onClose()
    }
    document.addEventListener('keydown', onKey)
    const prev = document.body.style.overflow
    document.body.style.overflow = 'hidden'
    return () => {
      document.removeEventListener('keydown', onKey)
      document.body.style.overflow = prev
    }
  }, [isOpen, onClose])

  if (!mounted) return null

  return createPortal(
    <AnimatePresence>
      {isOpen && (
        <motion.div
          className="fixed inset-0 z-[100] flex justify-end bg-black/50 backdrop-blur-[2px]"
          initial={{ opacity: 0 }}
          animate={{ opacity: 1 }}
          exit={{ opacity: 0 }}
          transition={{ duration: 0.18 }}
          onClick={onClose}
          role="dialog"
          aria-modal="true"
        >
          <motion.aside
            className="flex h-full w-full max-w-md flex-col border-l border-border bg-content-bg shadow-2xl"
            initial={{ x: '100%' }}
            animate={{ x: 0 }}
            exit={{ x: '100%' }}
            transition={{ type: 'spring', stiffness: 320, damping: 34 }}
            onClick={(e) => e.stopPropagation()}
          >
            {/* Header */}
            <div className="flex items-start justify-between gap-3 border-b border-border px-5 py-4">
              <div className="flex items-start gap-3">
                <div className="flex h-9 w-9 shrink-0 items-center justify-center rounded-lg bg-accent/10 text-accent">
                  <Tags className="h-4 w-4" />
                </div>
                <div>
                  <h2 className="text-sm font-semibold text-text-primary">{t('categoriesTitle')}</h2>
                  <p className="text-xs text-text-secondary">{t('categoriesSubtitle')}</p>
                </div>
              </div>
              <div className="flex items-center gap-1">
                <Link
                  href="/tools/categories"
                  onClick={onClose}
                  className="rounded-md px-2 py-1 text-xs text-accent hover:bg-surface-hover"
                >
                  {t('categoriesFullPage')}
                </Link>
                <button
                  type="button"
                  onClick={onClose}
                  aria-label={t('back')}
                  className="flex h-8 w-8 items-center justify-center rounded-md text-text-secondary transition-colors hover:bg-surface-hover hover:text-text-primary"
                >
                  <X className="h-4 w-4" />
                </button>
              </div>
            </div>

            {/* Body */}
            <div className="flex-1 overflow-y-auto p-5">
              <ToolCategoriesManager />
            </div>
          </motion.aside>
        </motion.div>
      )}
    </AnimatePresence>,
    document.body,
  )
}
