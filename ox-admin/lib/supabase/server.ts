import { createServerClient } from '@supabase/ssr'
import { cookies } from 'next/headers'
import { getSupabasePublishableOrAnonKey, getSupabaseUrl } from './public-env'

export async function createClient() {
  const cookieStore = await cookies()
  const key = getSupabasePublishableOrAnonKey()
  const url = getSupabaseUrl()
  if (!key || !url) {
    throw new Error(
      'Missing Supabase public key or URL: set NEXT_PUBLIC_SUPABASE_URL and NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY (or NEXT_PUBLIC_SUPABASE_ANON_KEY). Rebuild the admin image if this is Docker production.',
    )
  }
  return createServerClient(
    url,
    key,
    {
      cookies: {
        getAll() { return cookieStore.getAll() },
        setAll(cookiesToSet: { name: string; value: string; options?: Record<string, unknown> }[]) {
          cookiesToSet.forEach(({ name, value, options }) => {
            cookieStore.set(name, value, options)
          })
        },
      },
    },
  )
}
