'use client';

import { useEffect, useState } from 'react';
import { useForm } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';
import { useMutation } from '@tanstack/react-query';
import { api } from '@/lib/api';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Card, CardContent, CardHeader, CardTitle, CardDescription } from '@/components/ui/card';
import { toast } from 'sonner';

const schema = z.object({
  name: z.string().min(2, 'Nome obrigatório'),
  phone: z.string().optional(),
  address: z.string().optional(),
  city: z.string().optional(),
});

type FormData = z.infer<typeof schema>;

export default function PerfilPage() {
  const [me, setMe] = useState<any>(null);

  useEffect(() => {
    api.get('/auth/me').then((r: any) => setMe(r.data)).catch(() => null);
  }, []);

  const { register, handleSubmit, formState: { errors } } = useForm<FormData>({
    resolver: zodResolver(schema),
    values: me
      ? { name: me.name ?? '', phone: me.phone ?? '', address: me.address ?? '', city: me.city ?? '' }
      : undefined,
  });

  const mutation = useMutation({
    mutationFn: (data: FormData) => api.patch('/auth/me', data).then((r: any) => r.data),
    onSuccess: () => toast.success('Perfil atualizado'),
    onError: (err: any) => toast.error(err?.response?.data?.message ?? 'Erro ao atualizar'),
  });

  const passwordMutation = useMutation({
    mutationFn: (data: { current: string; next: string }) =>
      api.post('/auth/change-password', data).then((r: any) => r.data),
    onSuccess: () => {
      toast.success('Senha alterada');
      (document.getElementById('current-pw') as HTMLInputElement).value = '';
      (document.getElementById('next-pw') as HTMLInputElement).value = '';
    },
    onError: (err: any) => toast.error(err?.response?.data?.message ?? 'Erro ao alterar senha'),
  });

  return (
    <div className="max-w-xl mx-auto py-8 px-4 space-y-6">
      <h1 className="text-2xl font-bold">Meu perfil</h1>

      <Card>
        <CardHeader>
          <CardTitle className="text-base">Dados pessoais</CardTitle>
        </CardHeader>
        <CardContent>
          <form onSubmit={handleSubmit(data => mutation.mutate(data))} className="space-y-4">
            <div className="space-y-1">
              <label className="text-sm font-medium">Nome completo *</label>
              <Input {...register('name')} />
              {errors.name && <p className="text-xs text-destructive">{errors.name.message}</p>}
            </div>
            <div className="space-y-1">
              <label className="text-sm font-medium">Telefone</label>
              <Input {...register('phone')} placeholder="+32 xxx xx xx xx" />
            </div>
            <div className="grid grid-cols-2 gap-3">
              <div className="space-y-1">
                <label className="text-sm font-medium">Endereço</label>
                <Input {...register('address')} />
              </div>
              <div className="space-y-1">
                <label className="text-sm font-medium">Cidade</label>
                <Input {...register('city')} />
              </div>
            </div>
            {me?.email && (
              <p className="text-xs text-muted-foreground">Email: {me.email}</p>
            )}
            <Button type="submit" disabled={mutation.isPending}>
              {mutation.isPending ? 'Salvando...' : 'Salvar'}
            </Button>
          </form>
        </CardContent>
      </Card>

      <Card>
        <CardHeader>
          <CardTitle className="text-base">Alterar senha</CardTitle>
          <CardDescription>Mínimo 8 caracteres</CardDescription>
        </CardHeader>
        <CardContent>
          <form
            onSubmit={e => {
              e.preventDefault();
              const form = e.currentTarget;
              const current = (form.elements.namedItem('current-pw') as HTMLInputElement).value;
              const next = (form.elements.namedItem('next-pw') as HTMLInputElement).value;
              if (next.length < 8) { toast.error('A nova senha deve ter ao menos 8 caracteres'); return; }
              passwordMutation.mutate({ current, next });
            }}
            className="space-y-4"
          >
            <div className="space-y-1">
              <label className="text-sm font-medium">Senha atual</label>
              <Input id="current-pw" name="current-pw" type="password" />
            </div>
            <div className="space-y-1">
              <label className="text-sm font-medium">Nova senha</label>
              <Input id="next-pw" name="next-pw" type="password" />
            </div>
            <Button type="submit" variant="outline" disabled={passwordMutation.isPending}>
              {passwordMutation.isPending ? 'Alterando...' : 'Alterar senha'}
            </Button>
          </form>
        </CardContent>
      </Card>
    </div>
  );
}
