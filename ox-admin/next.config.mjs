import createNextIntlPlugin from 'next-intl/plugin'

const withNextIntl = createNextIntlPlugin('./i18n/request.ts')

function supabaseStorageHostname() {
  const url = process.env.NEXT_PUBLIC_SUPABASE_URL
  if (!url?.trim()) return null
  try {
    return new URL(url.trim()).hostname
  } catch {
    return null
  }
}

const supabaseHost = supabaseStorageHostname()

/** @type {import('next').NextConfig} */
const nextConfig = {
  output: 'standalone',
  experimental: {
    optimizePackageImports: ['lucide-react', 'recharts'],
  },
  images: {
    formats: ['image/avif', 'image/webp'],
    remotePatterns: [
      ...(supabaseHost
        ? [{ protocol: 'https', hostname: supabaseHost, pathname: '/**' }]
        : []),
      // Outros componentes (avatars, etc.); catálogo de ferramentas usa `<img>` direto
      {
        protocol: 'https',
        hostname: 'upload.wikimedia.org',
        pathname: '/wikipedia/commons/**',
      },
      {
        protocol: 'https',
        hostname: 'images.unsplash.com',
        pathname: '/**',
      },
    ],
  },
}

export default withNextIntl(nextConfig)
