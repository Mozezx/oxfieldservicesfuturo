import { CheckCircle2 } from 'lucide-react'

export const metadata = {
  title: 'Pagamento concluído | OX',
}

export default async function PayInvoiceSuccessPage({
  params,
}: {
  params: Promise<{ invoiceId: string }>
}) {
  await params
  return (
    <div className="min-h-screen flex flex-col items-center justify-center bg-content-bg px-4 text-center">
      <CheckCircle2 className="h-16 w-16 text-success mb-4" aria-hidden />
      <h1 className="text-xl font-semibold text-text-primary mb-2">Pagamento em processamento</h1>
      <p className="text-sm text-text-secondary max-w-md">
        Se utilizou um método com redirecionamento (ex.: alguns bancos ou carteiras), o estado será
        atualizado em breve. Pode fechar esta página ou voltar ao link que recebeu por e-mail para
        ver o recibo.
      </p>
    </div>
  )
}
