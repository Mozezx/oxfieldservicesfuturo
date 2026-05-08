'use client'

import { useCallback, useEffect, useState } from 'react'
import { Smartphone, X } from 'lucide-react'
import { portalCopy } from '@/components/public/labels'

const STORAGE_KEY = 'ox-public-portal-app-banner-dismissed'

export interface AppDownloadBannerProps {
  /** Full deep link URI, e.g. oxfield://project/<signed-token> */
  deepLink: string
  androidUrl?: string
  iosUrl?: string
}

export function AppDownloadBanner({ deepLink, androidUrl, iosUrl }: AppDownloadBannerProps) {
  const [dismissed, setDismissed] = useState(true)

  useEffect(() => {
    try {
      if (typeof sessionStorage === 'undefined') {
        setDismissed(false)
        return
      }
      setDismissed(sessionStorage.getItem(STORAGE_KEY) === '1')
    } catch {
      setDismissed(false)
    }
  }, [])

  const dismiss = useCallback(() => {
    try {
      sessionStorage.setItem(STORAGE_KEY, '1')
    } catch {
      /* ignore */
    }
    setDismissed(true)
  }, [])

  const openStore = useCallback(() => {
    const ua = typeof navigator !== 'undefined' ? navigator.userAgent : ''
    const isIOS = /iPhone|iPad|iPod/i.test(ua)
    const url = isIOS ? iosUrl : androidUrl
    if (url) window.open(url, '_blank', 'noopener,noreferrer')
  }, [androidUrl, iosUrl])

  const tryOpenApp = useCallback(() => {
    window.location.href = deepLink
    window.setTimeout(() => {
      if (document.visibilityState === 'visible' && (androidUrl || iosUrl)) {
        openStore()
      }
    }, 1800)
  }, [deepLink, androidUrl, iosUrl, openStore])

  if (dismissed) return null

  const hasStore = Boolean(androidUrl || iosUrl)

  return (
    <div className="sticky top-0 z-40 border-b border-border bg-surface shadow-sm">
      <div className="mx-auto flex max-w-2xl items-start gap-3 px-4 py-3">
        <Smartphone className="mt-0.5 h-5 w-5 shrink-0 text-accent" aria-hidden />
        <div className="min-w-0 flex-1">
          <p className="text-sm font-medium text-text-primary">{portalCopy.bannerTitle}</p>
          <div className="mt-2 flex flex-wrap gap-2">
            <button
              type="button"
              onClick={tryOpenApp}
              className="rounded-btn bg-accent px-3 py-1.5 text-xs font-semibold text-white hover:opacity-90"
            >
              {portalCopy.openInApp}
            </button>
            {hasStore && (
              <button
                type="button"
                onClick={openStore}
                className="rounded-btn border border-border bg-surface px-3 py-1.5 text-xs font-medium text-text-primary hover:bg-surface-hover"
              >
                {portalCopy.downloadApp}
              </button>
            )}
          </div>
        </div>
        <button
          type="button"
          onClick={dismiss}
          className="rounded-full p-1 text-text-secondary hover:bg-surface-hover hover:text-text-primary"
          aria-label="Dismiss"
        >
          <X className="h-5 w-5" />
        </button>
      </div>
    </div>
  )
}
