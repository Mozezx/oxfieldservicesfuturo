import { InvoicePublicPayPage } from '@/components/features/invoices/public/InvoicePublicPayPage'

export const metadata = {
  title: 'Pagar cobrança | OX',
  description: 'Página segura de pagamento OX Field Services',
}

export default async function PayInvoicePage({
  params,
  searchParams,
}: {
  params: Promise<{ invoiceId: string }>
  searchParams: Promise<{ token?: string }>
}) {
  const { invoiceId } = await params
  const { token } = await searchParams
  return <InvoicePublicPayPage invoiceId={invoiceId} token={token ?? ''} />
}
