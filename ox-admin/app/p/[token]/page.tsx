import type { Metadata } from 'next'
import { headers } from 'next/headers'
import { ClientProjectPortal } from '@/components/public/ClientProjectPortal'
import { portalCopy } from '@/components/public/labels'
import { AppDownloadBanner } from '@/components/features/projects/AppDownloadBanner'
import {
  fetchPublicProjectView,
  isLikelyMobileUserAgent,
} from '@/lib/publicPortal'

type Props = { params: Promise<{ token: string }> }

export async function generateMetadata({ params }: Props): Promise<Metadata> {
  const { token } = await params
  const data = await fetchPublicProjectView(token)
  const brand = data?.organizationName?.trim() || portalCopy.brand
  const title = data?.title ? `${data.title} - ${brand}` : `Project timeline - ${brand}`
  const description = data?.organizationName
    ? `${data.organizationName} ${portalCopy.sharedSubtitle}`
    : 'Private client progress link'
  const appId = process.env.NEXT_PUBLIC_IOS_APP_STORE_ID?.trim()
  const deepArg = `oxfield://project/${token}`
  return {
    title,
    description,
    robots: { index: false, follow: false },
    ...(appId
      ? {
          other: {
            'apple-itunes-app': `app-id=${appId}, app-argument=${encodeURIComponent(deepArg)}`,
          },
        }
      : {}),
  }
}

export default async function PublicProjectShortUrlPage({ params }: Props) {
  const { token } = await params
  const ua = headers().get('user-agent')
  const showMobileBanner = isLikelyMobileUserAgent(ua)

  const data = await fetchPublicProjectView(token)

  if (!data) {
    return (
      <div className="flex min-h-screen items-center justify-center bg-content-bg px-4">
        <p className="max-w-md text-center text-text-secondary">{portalCopy.invalidLink}</p>
      </div>
    )
  }

  const deepLink = `oxfield://project/${encodeURIComponent(token)}`
  const androidUrl = process.env.NEXT_PUBLIC_ANDROID_APP_URL?.trim()
  const iosUrl = process.env.NEXT_PUBLIC_IOS_APP_URL?.trim()

  return (
    <div className="min-h-screen bg-content-bg">
      {showMobileBanner ? (
        <div className="md:hidden">
          <AppDownloadBanner deepLink={deepLink} androidUrl={androidUrl} iosUrl={iosUrl} />
        </div>
      ) : null}
      <ClientProjectPortal token={token} initial={data} />
    </div>
  )
}
