import createMiddleware from 'next-intl/middleware'
import { createServerClient } from '@supabase/ssr'
import { NextResponse, type NextRequest } from 'next/server'
import { getSupabasePublishableOrAnonKey, getSupabaseUrl } from '@/lib/supabase/public-env'
import { routing } from './i18n/routing'

const intlMiddleware = createMiddleware(routing)

function stripLocale(pathname: string): { locale: string; pathWithoutLocale: string } {
  const segments = pathname.split('/').filter(Boolean)
  const first = segments[0]
  if (routing.locales.includes(first as (typeof routing.locales)[number])) {
    return {
      locale: first,
      pathWithoutLocale: '/' + segments.slice(1).join('/') || '/',
    }
  }
  return { locale: routing.defaultLocale, pathWithoutLocale: pathname }
}

export async function middleware(request: NextRequest) {
  const pathname = request.nextUrl.pathname

  if (pathname.startsWith('/firebase-messaging-sw')) {
    return NextResponse.next()
  }
  if (pathname.startsWith('/.well-known/')) {
    return NextResponse.next()
  }
  if (pathname === '/gallery' || pathname.startsWith('/gallery/')) {
    return NextResponse.next()
  }
  if (pathname === '/pay' || pathname.startsWith('/pay/')) {
    return NextResponse.next()
  }
  if (pathname === '/project' || pathname.startsWith('/project/')) {
    return NextResponse.next()
  }
  if (pathname === '/p' || pathname.startsWith('/p/')) {
    return NextResponse.next()
  }

  const response = intlMiddleware(request)

  if (response.status >= 300 && response.status < 400) {
    return response
  }

  const { pathWithoutLocale } = stripLocale(pathname)
  const key = getSupabasePublishableOrAnonKey()
  const supabaseUrl = getSupabaseUrl()

  if (!key || !supabaseUrl) {
    return response
  }

  const supabase = createServerClient(
    supabaseUrl,
    key,
    {
      cookies: {
        getAll() {
          return request.cookies.getAll()
        },
        setAll(cookiesToSet: { name: string; value: string; options?: Record<string, unknown> }[]) {
          cookiesToSet.forEach(({ name, value, options }) => {
            response.cookies.set(name, value, options)
          })
        },
      },
    },
  )

  const {
    data: { user },
  } = await supabase.auth.getUser()

  const isAuthPage = pathWithoutLocale === '/login' || pathWithoutLocale.startsWith('/login')
  // '/' aqui é o dashboard em /{locale}/ (única page em [locale]); não é landing pública — exige login.
  const isPublic =
    isAuthPage ||
    pathWithoutLocale === '/gallery' ||
    pathWithoutLocale.startsWith('/gallery/') ||
    pathWithoutLocale === '/pay' ||
    pathWithoutLocale.startsWith('/pay/') ||
    pathWithoutLocale === '/project' ||
    pathWithoutLocale.startsWith('/project/') ||
    pathWithoutLocale === '/p' ||
    pathWithoutLocale.startsWith('/p/')

  if (!user && !isPublic) {
    const url = request.nextUrl.clone()
    const { locale } = stripLocale(pathname)
    url.pathname = `/${locale}/login`
    return NextResponse.redirect(url)
  }

  if (user && isAuthPage) {
    const url = request.nextUrl.clone()
    const { locale } = stripLocale(pathname)
    url.pathname = `/${locale}/projects`
    return NextResponse.redirect(url)
  }

  if (pathWithoutLocale === '/tools/requisitions') {
    const url = request.nextUrl.clone()
    const { locale } = stripLocale(pathname)
    url.pathname = `/${locale}/store-worker/orders`
    return NextResponse.redirect(url)
  }

  return response
}

export const config = {
  matcher: [
    // Exclude all Next internals (chunks, HMR, RSC), static assets, and favicon so auth middleware
    // never runs on /_next/* or /favicon.ico (avoids stray 4xx/5xx on scripts and icon).
    '/((?!api|_next|favicon.ico|firebase-messaging-sw|.*\\.(?:svg|png|jpg|jpeg|gif|webp|ico)$).*)',
  ],
}
