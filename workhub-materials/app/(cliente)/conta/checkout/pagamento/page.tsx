'use client';

import { Suspense, useState } from 'react';
import { useSearchParams, useRouter } from 'next/navigation';
import { loadStripe } from '@stripe/stripe-js';
import {
  Elements,
  PaymentElement,
  useStripe,
  useElements,
} from '@stripe/react-stripe-js';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { ArrowLeft, Lock } from '@phosphor-icons/react';
import Link from 'next/link';

const stripePromise = loadStripe(
  process.env.NEXT_PUBLIC_STRIPE_PUBLISHABLE_KEY!,
);

function PaymentForm({ orderId }: { orderId: string }) {
  const stripe = useStripe();
  const elements = useElements();
  const router = useRouter();
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!stripe || !elements) return;

    setLoading(true);
    setError(null);

    const { error: stripeError } = await stripe.confirmPayment({
      elements,
      confirmParams: {
        return_url: `${window.location.origin}/conta/pedidos/${orderId}?paid=1`,
      },
    });

    // Só chega aqui em caso de erro (sucesso faz redirect automático)
    if (stripeError) {
      setError(stripeError.message ?? 'Ocorreu um erro no pagamento.');
      setLoading(false);
    }
  };

  return (
    <form onSubmit={handleSubmit} className="space-y-6">
      <PaymentElement
        options={{
          layout: 'tabs',
        }}
      />

      {error && (
        <p className="text-sm text-destructive bg-destructive/10 px-4 py-3 rounded-lg">
          {error}
        </p>
      )}

      <Button
        type="submit"
        className="w-full"
        size="lg"
        disabled={!stripe || !elements || loading}
      >
        <Lock weight="fill" className="h-4 w-4 mr-2" />
        {loading ? 'Processando...' : 'Confirmar pagamento'}
      </Button>

      <p className="text-xs text-center text-muted-foreground">
        Pagamento seguro processado pelo Stripe. Os seus dados estão protegidos.
      </p>
    </form>
  );
}

function PaymentPageInner() {
  const params = useSearchParams();
  const clientSecret = params.get('secret');
  const orderId = params.get('orderId') ?? '';

  if (!clientSecret) {
    return (
      <div className="max-w-lg mx-auto py-16 text-center space-y-4">
        <p className="text-muted-foreground">Sessão de pagamento inválida ou expirada.</p>
        <Button asChild variant="outline">
          <Link href="/conta/pedidos">Ver meus pedidos</Link>
        </Button>
      </div>
    );
  }

  return (
    <div className="max-w-lg mx-auto py-8 px-4 space-y-6">
      <div className="flex items-center gap-3">
        <Button variant="ghost" size="icon" asChild>
          <Link href="/conta/checkout">
            <ArrowLeft weight="bold" className="h-4 w-4" />
          </Link>
        </Button>
        <h1 className="text-2xl font-bold">Pagamento</h1>
      </div>

      <Card>
        <CardHeader>
          <CardTitle className="text-base flex items-center gap-2">
            <Lock weight="fill" className="h-4 w-4 text-primary" />
            Dados do cartão
          </CardTitle>
        </CardHeader>
        <CardContent>
          <Elements
            stripe={stripePromise}
            options={{
              clientSecret,
              appearance: {
                theme: 'stripe',
                variables: {
                  colorPrimary: '#14B8C8',
                  borderRadius: '8px',
                },
              },
            }}
          >
            <PaymentForm orderId={orderId} />
          </Elements>
        </CardContent>
      </Card>
    </div>
  );
}

export default function PaymentPage() {
  return (
    <Suspense fallback={<div className="py-16 text-center text-muted-foreground">Carregando...</div>}>
      <PaymentPageInner />
    </Suspense>
  );
}
