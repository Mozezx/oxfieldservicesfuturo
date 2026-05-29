import Link from 'next/link';
import { ArrowRight } from '@phosphor-icons/react/dist/ssr';
import { Button } from '@/components/ui/button';

async function getCategories() {
  const res = await fetch(
    `${process.env.NEXT_PUBLIC_API_URL ?? 'http://localhost:3000'}/workhub/categories`,
    { next: { revalidate: 3600 } },
  );
  if (!res.ok) return [];
  return res.json();
}

async function getFeaturedProducts() {
  const res = await fetch(
    `${process.env.NEXT_PUBLIC_API_URL ?? 'http://localhost:3000'}/workhub/materials?featured=true&limit=8`,
    { next: { revalidate: 300 } },
  );
  if (!res.ok) return { items: [] };
  return res.json();
}

export async function HomeCatalog() {
  const [categories, featured] = await Promise.all([getCategories(), getFeaturedProducts()]);

  return (
    <div className="space-y-8">
      {/* Categories */}
      <section>
        <div className="flex items-center justify-between mb-4">
          <h2 className="text-2xl font-bold">Categorias</h2>
          <Button variant="ghost" size="sm" asChild>
            <Link href="/produtos">Ver tudo <ArrowRight className="ml-1 h-4 w-4" /></Link>
          </Button>
        </div>
        <div className="grid grid-cols-2 sm:grid-cols-3 md:grid-cols-5 gap-3">
          {(categories as any[]).slice(0, 10).map((cat: any) => (
            <Link
              key={cat.id}
              href={`/categoria/${cat.slug}`}
              className="flex flex-col items-center gap-2 p-4 rounded-xl border bg-card hover:bg-accent transition-colors text-center"
            >
              <span className="text-3xl">{cat.icon ?? '📦'}</span>
              <span className="text-xs font-medium line-clamp-2">{cat.name}</span>
            </Link>
          ))}
        </div>
      </section>

      {/* Featured products */}
      {featured.items?.length > 0 && (
        <section>
          <div className="flex items-center justify-between mb-4">
            <h2 className="text-2xl font-bold">Produtos em destaque</h2>
            <Button variant="ghost" size="sm" asChild>
              <Link href="/produtos">Ver todos <ArrowRight className="ml-1 h-4 w-4" /></Link>
            </Button>
          </div>
          <div className="grid grid-cols-2 sm:grid-cols-4 gap-4">
            {featured.items.slice(0, 4).map((p: any) => (
              <Link key={p.id} href={`/produtos/${p.id}`} className="group block">
                <div className="aspect-square rounded-lg bg-muted overflow-hidden mb-2">
                  {p.images?.[0] && (
                    // eslint-disable-next-line @next/next/no-img-element
                    <img src={p.images[0]} alt={p.name} className="w-full h-full object-cover group-hover:scale-105 transition-transform" />
                  )}
                </div>
                <p className="text-sm font-medium line-clamp-1">{p.name}</p>
                <p className="text-sm font-bold text-primary">€{p.price.toFixed(2)}</p>
              </Link>
            ))}
          </div>
        </section>
      )}
    </div>
  );
}
