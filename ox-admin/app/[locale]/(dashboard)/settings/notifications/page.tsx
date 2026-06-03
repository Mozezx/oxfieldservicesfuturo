import { redirect } from 'next/navigation'

// A aba "Notificações" das Settings foi removida (redundante com o item da
// sidebar). Mantemos a rota apenas para redirecionar links salvos ao inbox.
export default async function SettingsNotificationsRedirect({
  params,
}: {
  params: Promise<{ locale: string }>
}) {
  const { locale } = await params
  redirect(`/${locale}/notifications`)
}
