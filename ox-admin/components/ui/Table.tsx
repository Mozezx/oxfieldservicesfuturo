import { cn } from '@/lib/utils/cn'
import { ReactNode } from 'react'

export function Table({ children, className }: { children: ReactNode; className?: string }) {
  return (
    <div className={cn('overflow-x-auto', className)}>
      <table className="w-full min-w-[720px] text-left text-sm">{children}</table>
    </div>
  )
}

export function Thead({ children }: { children: ReactNode }) {
  return (
    <thead className="border-b-2 border-accent/25 bg-surface text-text-secondary text-xs uppercase tracking-wide">
      {children}
    </thead>
  )
}

export function Tbody({ children }: { children: ReactNode }) {
  return (
    <tbody className="divide-y divide-border [&>tr:nth-child(even)]:bg-surface-hover/50">
      {children}
    </tbody>
  )
}

export function Th({ children, className }: { children: ReactNode; className?: string }) {
  return (
    <th className={cn('px-3 py-2.5 font-semibold sm:px-4 sm:py-3', className)}>{children}</th>
  )
}

export function Td({ children, className }: { children: ReactNode; className?: string }) {
  return <td className={cn('px-3 py-2.5 text-text-primary sm:px-4 sm:py-3', className)}>{children}</td>
}

export function Tr({
  children,
  className,
  onClick,
}: {
  children: ReactNode
  className?: string
  onClick?: () => void
}) {
  return (
    <tr
      onClick={onClick}
      className={cn('hover:bg-surface-hover transition-colors', onClick && 'cursor-pointer', className)}
    >
      {children}
    </tr>
  )
}
