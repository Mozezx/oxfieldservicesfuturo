'use client';

import { useForm } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';
import { useMutation, useQuery } from '@tanstack/react-query';
import { api, getCategories } from '@/lib/api';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Card, CardContent } from '@/components/ui/card';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { toast } from 'sonner';
import { useRouter } from 'next/navigation';

const schema = z.object({
  name: z.string().min(2),
  slug: z.string().min(2),
  categoryId: z.string().min(1, 'Categoria obrigatória'),
  price: z.string().transform(v => parseFloat(v)).pipe(z.number().positive('Preço deve ser maior que 0')),
  unit: z.string().min(1, 'Unidade obrigatória'),
  description: z.string().optional(),
  sku: z.string().optional(),
  brand: z.string().optional(),
  stock: z.string().optional().transform(v => parseInt(v ?? '0', 10)).pipe(z.number().int().min(0)),
});

type FormInput = z.input<typeof schema>;
type FormOutput = z.output<typeof schema>;

export default function NovoProdutoPage() {
  const router = useRouter();
  const { data: categories = [] } = useQuery({ queryKey: ['categories'], queryFn: getCategories });

  const { register, handleSubmit, setValue, watch, formState: { errors } } = useForm<FormInput, unknown, FormOutput>({
    resolver: zodResolver(schema),
  });

  const mutation = useMutation({
    mutationFn: (data: FormOutput) => api.post('/workhub/materials', data).then((r: any) => r.data),
    onSuccess: () => {
      toast.success('Produto cadastrado!');
      router.push('/produtos');
    },
    onError: (err: any) => toast.error(err?.response?.data?.message ?? 'Erro ao cadastrar produto'),
  });

  const nameValue = watch('name');
  const autoSlug = nameValue
    ? nameValue.toLowerCase().replace(/\s+/g, '-').replace(/[^a-z0-9-]/g, '')
    : '';

  return (
    <div className="max-w-2xl">
      <h1 className="text-2xl font-bold mb-6">Novo produto</h1>
      <Card>
        <CardContent className="pt-6">
          <form onSubmit={handleSubmit(data => mutation.mutate(data))} className="space-y-4">
            <div className="space-y-1">
              <label className="text-sm font-medium">Nome *</label>
              <Input {...register('name')} placeholder="Ex: Tinta branca interior 10L" />
              {errors.name && <p className="text-xs text-destructive">{errors.name.message}</p>}
            </div>

            <div className="space-y-1">
              <label className="text-sm font-medium">Slug (URL) *</label>
              <Input
                {...register('slug')}
                placeholder="tinta-branca-interior-10l"
                defaultValue={autoSlug}
                onFocus={e => { if (!e.target.value) setValue('slug', autoSlug); }}
              />
              {errors.slug && <p className="text-xs text-destructive">{errors.slug.message}</p>}
            </div>

            <div className="grid grid-cols-2 gap-3">
              <div className="space-y-1">
                <label className="text-sm font-medium">Categoria *</label>
                <Select onValueChange={(val: string | null) => val && setValue('categoryId', val)}>
                  <SelectTrigger>
                    <SelectValue placeholder="Selecionar..." />
                  </SelectTrigger>
                  <SelectContent>
                    {(categories as any[]).map((c: any) => (
                      <SelectItem key={c.id} value={c.id}>{c.name}</SelectItem>
                    ))}
                  </SelectContent>
                </Select>
                {errors.categoryId && <p className="text-xs text-destructive">{errors.categoryId.message}</p>}
              </div>

              <div className="space-y-1">
                <label className="text-sm font-medium">Unidade *</label>
                <Select onValueChange={(val: string | null) => val && setValue('unit', val)}>
                  <SelectTrigger>
                    <SelectValue placeholder="Selecionar..." />
                  </SelectTrigger>
                  <SelectContent>
                    {['unidade', 'm²', 'litro', 'kg', 'caixa', 'm³', 'rolo', 'par'].map(u => (
                      <SelectItem key={u} value={u}>{u}</SelectItem>
                    ))}
                  </SelectContent>
                </Select>
                {errors.unit && <p className="text-xs text-destructive">{errors.unit.message}</p>}
              </div>
            </div>

            <div className="grid grid-cols-3 gap-3">
              <div className="space-y-1">
                <label className="text-sm font-medium">Preço (€) *</label>
                <Input {...register('price')} type="number" step="0.01" placeholder="0.00" inputMode="decimal" />
                {errors.price && <p className="text-xs text-destructive">{errors.price.message as string}</p>}
              </div>
              <div className="space-y-1">
                <label className="text-sm font-medium">Estoque</label>
                <Input {...register('stock')} type="number" min={0} defaultValue="0" />
              </div>
              <div className="space-y-1">
                <label className="text-sm font-medium">SKU</label>
                <Input {...register('sku')} placeholder="Código interno" />
              </div>
            </div>

            <div className="space-y-1">
              <label className="text-sm font-medium">Marca</label>
              <Input {...register('brand')} placeholder="Ex: Levis, Sikkens" />
            </div>

            <div className="space-y-1">
              <label className="text-sm font-medium">Descrição</label>
              <Input {...register('description')} placeholder="Descrição do produto" />
            </div>

            <div className="flex gap-3 pt-2">
              <Button type="submit" disabled={mutation.isPending}>
                {mutation.isPending ? 'Salvando...' : 'Criar produto'}
              </Button>
              <Button type="button" variant="outline" onClick={() => router.back()}>
                Cancelar
              </Button>
            </div>
          </form>
        </CardContent>
      </Card>
    </div>
  );
}
