'use client'
import { cn } from '@/lib/utils/cn'
import { Loader2 } from 'lucide-react'
import {
  ButtonHTMLAttributes,
  cloneElement,
  isValidElement,
  type ReactElement,
} from 'react'

type ButtonVariant = 'primary' | 'secondary' | 'ghost' | 'danger' | 'outline'
type ButtonSize = 'sm' | 'md' | 'lg'

interface ButtonProps extends ButtonHTMLAttributes<HTMLButtonElement> {
  variant?: ButtonVariant
  size?: ButtonSize
  isLoading?: boolean
  /** Renderiza o único filho (ex. `Link`) com as classes do botão em vez de `<button>`. */
  asChild?: boolean
}

const variantClasses: Record<ButtonVariant, string> = {
  primary:   'bg-accent text-white font-semibold hover:bg-accent-hover shadow-sm',
  secondary: 'border border-border text-text-primary bg-surface hover:bg-surface-hover',
  ghost:     'text-text-secondary hover:text-text-primary hover:bg-surface-hover',
  danger:
    'bg-error-muted text-error border border-error/30 hover:brightness-95',
  outline: 'border-2 border-border text-text-primary bg-transparent hover:bg-surface-hover',
}

const sizeClasses: Record<ButtonSize, string> = {
  sm: 'px-3 py-1.5 text-sm',
  md: 'px-4 py-2 text-sm',
  lg: 'px-6 py-3 text-base',
}

export function Button({
  variant = 'primary',
  size = 'md',
  isLoading,
  children,
  className,
  disabled,
  asChild,
  ...props
}: ButtonProps) {
  const classes = cn(
    'inline-flex items-center justify-center gap-2 rounded-btn transition-colors focus:outline-none focus:ring-2 focus:ring-accent/50 disabled:opacity-50 disabled:cursor-not-allowed',
    variantClasses[variant],
    sizeClasses[size],
    className,
  )

  if (asChild && isValidElement(children)) {
    const child = children as ReactElement<{ className?: string }>
    return cloneElement(child, {
      className: cn(classes, child.props.className),
    })
  }

  return (
    <button
      {...props}
      disabled={disabled || isLoading}
      className={classes}
    >
      {isLoading && <Loader2 className="w-4 h-4 animate-spin" />}
      {children}
    </button>
  )
}
