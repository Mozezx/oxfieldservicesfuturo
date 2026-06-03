export const dynamic = 'force-dynamic'

import { redirect } from '@/i18n/navigation'

export default function LegacyRequisitionsRedirect() {
  redirect('/store-worker/orders')
}
