import { createClient } from '@/lib/supabase/server'
import { redirect } from 'next/navigation'
import { FeedClient, type FeedNotificationItem } from './FeedClient'

const API_BASE = process.env.NEXT_PUBLIC_API_URL ?? 'http://localhost:3000'

export default async function FeedPage({
  params,
}: {
  params: Promise<{ locale: string }>
}) {
  const { locale } = await params
  const supabase = await createClient()
  const {
    data: { session },
  } = await supabase.auth.getSession()

  if (!session?.access_token) {
    redirect(`/${locale}/login`)
  }

  const sinceIso = new Date(Date.now() - 24 * 60 * 60 * 1000).toISOString()
  const authHeaders: Record<string, string> = {
    Authorization: `Bearer ${session.access_token}`,
  }
  if (/ngrok/i.test(API_BASE)) {
    authHeaders['ngrok-skip-browser-warning'] = 'true'
  }

  const notifUrl = `${API_BASE}/notifications?limit=40&since=${encodeURIComponent(sinceIso)}`
  const ctxUrl = `${API_BASE}/notifications/feed-context`

  let initialItems: FeedNotificationItem[] = []
  let initialNextCursor: string | null = null
  let organizationId: string | null = null
  let userId: string | null = null
  try {
    const [notifRes, ctxRes] = await Promise.all([
      fetch(notifUrl, { headers: authHeaders, cache: 'no-store' }),
      fetch(ctxUrl, { headers: authHeaders, cache: 'no-store' }),
    ])

    if (notifRes.ok) {
      const json = (await notifRes.json()) as {
        items?: FeedNotificationItem[]
        nextCursor?: string | null
      }
      initialItems = json.items ?? []
      initialNextCursor = json.nextCursor ?? null
    }

    if (ctxRes.ok) {
      const ctx = (await ctxRes.json()) as { organizationId?: string | null; userId?: string }
      organizationId = ctx.organizationId ?? null
      userId = ctx.userId ?? null
    }
  } catch {
    // Do not break page rendering if API is temporarily unreachable.
  }

  return (
    <FeedClient
      locale={locale}
      initialItems={initialItems}
      initialNextCursor={initialNextCursor}
      sinceIso={sinceIso}
      organizationId={organizationId}
      userId={userId}
    />
  )
}
