'use client'
import { createBrowserClient } from '@supabase/ssr'
import {
  getSupabasePublishableOrAnonKey,
  getSupabaseUrl,
  isSupabaseConfigured,
} from './public-env'

export function isSupabaseBrowserConfigured(): boolean {
  return isSupabaseConfigured()
}

/** Sessão no browser; `null` se o bundle não tiver NEXT_PUBLIC_* (ex.: imagem Docker sem build-args). */
export async function getBrowserAuthSession() {
  const url = getSupabaseUrl()
  const key = getSupabasePublishableOrAnonKey()
  if (!url || !key) return null
  const supabase = createBrowserClient(url, key)
  const { data } = await supabase.auth.getSession()
  return data.session ?? null
}

export function createClient() {
  const url = getSupabaseUrl()
  const key = getSupabasePublishableOrAnonKey()
  if (!url || !key) {
    throw new Error(
      'Missing Supabase public key: set NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY (or NEXT_PUBLIC_SUPABASE_ANON_KEY).',
    )
  }
  return createBrowserClient(url, key)
}
