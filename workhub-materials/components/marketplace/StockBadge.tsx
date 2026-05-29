import { Badge } from '@/components/ui/badge';
import { cn } from '@/lib/utils';

interface StockBadgeProps {
  stock: number;
  className?: string;
}

export function StockBadge({ stock, className }: StockBadgeProps) {
  if (stock === 0)
    return <Badge variant="destructive" className={className}>Esgotado</Badge>;
  if (stock <= 5)
    return <Badge variant="outline" className={cn('bg-orange-100 text-orange-700 border-orange-300', className)}>Últimas {stock} unid.</Badge>;
  return <Badge variant="outline" className={cn('bg-green-100 text-green-700 border-green-300', className)}>Em stock</Badge>;
}
