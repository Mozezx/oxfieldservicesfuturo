'use client'

import { useCallback, useState, type ReactNode } from 'react'
import { AppDownloadBanner } from '@/components/features/projects/AppDownloadBanner'

type Props = {
  children: ReactNode
  showBanner: boolean
  deepLink: string
  androidUrl?: string
  iosUrl?: string
}

export function PublicProjectShell({
  children,
  showBanner,
  deepLink,
  androidUrl,
  iosUrl,
}: Props) {
  const [bannerInsetPx, setBannerInsetPx] = useState(0)

  const onBannerInsetChange = useCallback((px: number) => {
    setBannerInsetPx(px)
  }, [])

  return (
    <div className="min-h-screen bg-white">
      {showBanner ? (
        <AppDownloadBanner
          deepLink={deepLink}
          androidUrl={androidUrl}
          iosUrl={iosUrl}
          onInsetChange={onBannerInsetChange}
        />
      ) : null}
      <div style={{ paddingTop: showBanner ? bannerInsetPx : undefined }}>{children}</div>
    </div>
  )
}
