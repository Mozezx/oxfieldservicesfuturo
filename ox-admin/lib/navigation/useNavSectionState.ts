'use client'

import { useCallback, useEffect, useState } from 'react'

const STORAGE_KEY = 'ox-admin-nav-open-sections'

/**
 * Persisted open/closed state for the collapsible dashboard nav sections.
 * Sections default to open; only explicit collapses are stored. Shared between
 * the desktop sidebar and the mobile drawer so the two stay in sync.
 */
export function useNavSectionState() {
  const [openSections, setOpenSections] = useState<Record<string, boolean>>({})

  useEffect(() => {
    try {
      const raw = localStorage.getItem(STORAGE_KEY)
      if (raw) setOpenSections(JSON.parse(raw))
    } catch {
      /* ignore */
    }
  }, [])

  const toggle = useCallback((key: string) => {
    setOpenSections((prev) => {
      const next = { ...prev, [key]: !(prev[key] ?? true) }
      try {
        localStorage.setItem(STORAGE_KEY, JSON.stringify(next))
      } catch {
        /* ignore */
      }
      return next
    })
  }, [])

  const isOpen = useCallback((key: string) => openSections[key] ?? true, [openSections])

  return { isOpen, toggle }
}
