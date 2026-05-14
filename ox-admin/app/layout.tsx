import type { Metadata } from 'next'
import Script from 'next/script'
import { Toaster } from 'react-hot-toast'
import { QueryProvider } from '@/components/providers/QueryProvider'
import { ADMIN_THEME_STORAGE_KEY } from '@/lib/admin-theme-constants'
import './globals.css'

export const metadata: Metadata = {
  title: 'OX Admin Panel',
  description: 'OX Field Services admin dashboard',
  icons: {
    icon: [{ url: '/ox-logo.svg', type: 'image/svg+xml' }],
    shortcut: '/ox-logo.svg',
    apple: '/ox-logo.svg',
  },
}

const themeBootstrapScript = `(function(){try{var k=${JSON.stringify(ADMIN_THEME_STORAGE_KEY)};var t=localStorage.getItem(k);if(t==='light'||t==='dark')document.documentElement.setAttribute('data-theme',t);else document.documentElement.setAttribute('data-theme','dark');}catch(e){document.documentElement.setAttribute('data-theme','dark');}})();`

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="en" suppressHydrationWarning>
      <body>
        <Script id="ox-admin-theme" strategy="beforeInteractive">
          {themeBootstrapScript}
        </Script>
        <QueryProvider>
          {children}
          <Toaster
            position="top-right"
            toastOptions={{
              style: {
                background: '#0D3F52',
                color: '#fff',
                border: '1px solid #1A5570',
                borderRadius: '12px',
              },
            }}
          />
        </QueryProvider>
      </body>
    </html>
  )
}
