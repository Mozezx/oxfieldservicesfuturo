import { permanentRedirect } from 'next/navigation'

export default async function LegacyProjectPublicPage({
  params,
}: {
  params: Promise<{ token: string }>
}) {
  const { token } = await params
  permanentRedirect(`/p/${encodeURIComponent(token)}`)
}
