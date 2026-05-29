'use client';

import { useForm } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { api, getMaterial, getCategories } from '@/lib/api';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Card, CardContent } from '@/components/ui/card';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { toast } from 'sonner';
import { useRouter, useParams } from 'next/navigation';
import Image from 'next/image';
import { Trash2 } from 'lucide-react';

const schema = z.object({
  name: z.string().min(2),
  slug: z.string().min(2),
  categoryId: z.string().min(1),
  price: z.string().transform(v => parseFloat(v)).pipe(z.number().positive()),
  unit: z.string().min(1),
  description: z.string().optional(),
  sku: z.string().optional(),
  brand: z.string().optional(),
  stock: z.string().optional().transform(v => parseInt(v ?? '0', 10)).pipe(z.number().int().min(0)),
});

type FormInput = z.input<typeof schema>;
type FormOutput = z.output<typeof schema>;

function EditForm({ product, categories, id }: { product: any; categories: any[]; id: string }) {
  const router = useRouter();
  const qc = useQueryClient();

  const { register, handleSubmit, setValue, formState: { errors } } = useForm<FormInput, unknown, FormOutput>({
    resolver: zodResolver(schema),
    defaultValues: {
      name: product.name,
      slug: product.slug,
      categoryId: product.categoryId,
      price: String(product.price),
      unit: product.unit,
      description: product.description ?? '',
      sku: product.sku ?? '',
      brand: product.brand ?? '',
      stock: String(product.stock),
    },
  });

  const updateMutation = useMutation({
    mutationFn: (data: FormOutput) => api.patch(`/workhub/materials/${id}`, data).then((r: any) => r.data),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['material', id] });
      toast.success('Produto atualizado');
      router.push('/produtos');
    },
    onError: (err: any) => toast.error(err?.response?.data?.message ?? 'Erro ao atualizar'),
  });

  const deleteMutation = useMutation({
    mutationFn: () => api.delete(`/workhub/materials/${id}`).then((r: any) => r.data),
    onSuccess: () => {
      toast.success('Produto removido');
      router.push('/produtos');
    },
    onError: (err: any) => toast.error(err?.response?.data?.message ?? 'Erro ao remover'),
  });

  return (
    <div className="max-w-2xl">
      <div className="flex items-center justify-between mb-6">
        <h1 className="text-2xl font-bold">Editar produto</h1>
        <Button
          variant="destructive"
          size="sm"
          onClick={() => {
            if (confirm('Tem certeza que deseja remover este produto?')) {
              deleteMutation.mutate();
            }
          }}
          disabled={deleteMutation.isPending}
        >
          <Trash2 className="h-4 w-4 mr-2" />
          Remover
        </Button>
      </div>

      {product?.images?.[0] && (
        <div className="relative h-40 w-full rounded-lg overflow-hidden bg-muted mb-4">
          <Image src={product.images[0]} alt={product.name} fill className="object-cover" />
        </div>
      )}

      <Card>
        <CardContent className="pt-6">
          <form onSubmit={handleSubmit(data => updateMutation.mutate(data))} className="space-y-4">
            <div className="space-y-1">
              <label className="text-sm font-medium">Nome *</label>
              <Input {...register('name')} />
              {errors.name && <p className="text-xs text-destructive">{errors.name.message}</p>}
            </div>

            <div className="space-y-1">
              <label className="text-sm font-medium">Slug (URL) *</label>
              <Input {...register('slug')} />
              {errors.slug && <p className="text-xs text-destructive">{errors.slug.message}</p>}
            </div>

            <div className="grid grid-cols-2 gap-3">
              <div className="space-y-1">
                <label className="text-sm font-medium">Categoria *</label>
                <Select defaultValue={product?.categoryId} onValueChange={(val: string | null) => val && setValue('categoryId', val)}>
                  <SelectTrigger>
                    <SelectValue placeholder="Selecionar..." />
                  </SelectTrigger>
                  <SelectContent>
                    {categories.map((c: any) => (
                      <SelectItem key={c.id} value={c.id}>{c.name}</SelectItem>
                    ))}
                  </SelectContent>
                </Select>
                {errors.categoryId && <p className="text-xs text-destructive">{errors.categoryId.message}</p>}
              </div>

              <div className="space-y-1">
                <label className="text-sm font-medium">Unidade *</label>
                <Select defaultValue={product?.unit} onValueChange={(val: string | null) => val && setValue('unit', val)}>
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
                <Input {...register('price')} type="number" step="0.01" inputMode="decimal" />
                {errors.price && <p className="text-xs text-destructive">{errors.price.message as string}</p>}
              </div>
              <div className="space-y-1">
                <label className="text-sm font-medium">Estoque</label>
                <Input {...register('stock')} type="number" min={0} />
              </div>
              <div className="space-y-1">
                <label className="text-sm font-medium">SKU</label>
                <Input {...register('sku')} />
              </div>
            </div>

            <div className="space-y-1">
              <label className="text-sm font-medium">Marca</label>
              <Input {...register('brand')} />
            </div>

            <div className="space-y-1">
              <label className="text-sm font-medium">Descrição</label>
              <Input {...register('description')} />
            </div>

            <div className="flex gap-3 pt-2">
              <Button type="submit" disabled={updateMutation.isPending}>
                {updateMutation.isPending ? 'Salvando...' : 'Salvar alterações'}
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

export default function EditProdutoPage() {
  const params = useParams();
  const id = params.id as string;

  const { data: product, isLoading } = useQuery({
    queryKey: ['material', id],
    queryFn: () => getMaterial(id),
  });

  const { data: categories = [] } = useQuery({ queryKey: ['categories'], queryFn: getCategories });

  if (isLoading || !product) {
    return <p className="text-muted-foreground p-6">Carregando...</p>;
  }

  return <EditForm product={product} categories={categories as any[]} id={id} />;
}
