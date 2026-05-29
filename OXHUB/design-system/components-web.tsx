// OX Design System — Componentes base para Next.js
// Copiar para src/components/ui/ de cada projeto web
// Dependências: tailwindcss, lucide-react, clsx

import { type ButtonHTMLAttributes, type InputHTMLAttributes, forwardRef } from 'react'
import { Loader2 } from 'lucide-react'
import { clsx } from 'clsx'

// ─── BUTTON ────────────────────────────────────────────────────────────────

type ButtonVariant = 'primary' | 'secondary' | 'danger' | 'ghost'
type ButtonSize    = 'sm' | 'md' | 'lg'

interface ButtonProps extends ButtonHTMLAttributes<HTMLButtonElement> {
  variant?:   ButtonVariant
  size?:      ButtonSize
  loading?:   boolean
  fullWidth?: boolean
  icon?:      React.ReactNode
}

export function Button({
  variant = 'primary',
  size = 'md',
  loading = false,
  fullWidth = false,
  icon,
  children,
  disabled,
  className,
  ...props
}: ButtonProps) {
  const base = 'inline-flex items-center justify-center gap-2 font-bold rounded-md transition-all duration-100 disabled:opacity-45 disabled:cursor-not-allowed select-none'

  const variants: Record<ButtonVariant, string> = {
    primary:   'bg-primary text-white shadow-md hover:bg-primary-dark active:scale-[0.98]',
    secondary: 'border-[1.5px] border-primary text-primary hover:bg-primary-light active:scale-[0.98]',
    danger:    'border-[1.5px] border-error text-error hover:bg-error-light active:scale-[0.98]',
    ghost:     'text-text-secondary hover:bg-light-surface2 dark:hover:bg-dark-surface2',
  }

  const sizes: Record<ButtonSize, string> = {
    sm: 'h-9 px-4 text-[13px]',
    md: 'h-[52px] px-6 text-[14px]',
    lg: 'h-14 px-8 text-[15px]',
  }

  return (
    <button
      disabled={disabled || loading}
      className={clsx(base, variants[variant], sizes[size], fullWidth && 'w-full', className)}
      {...props}
    >
      {loading ? <Loader2 size={16} className="animate-spin" /> : icon}
      {children}
    </button>
  )
}

// ─── INPUT ─────────────────────────────────────────────────────────────────

interface InputProps extends InputHTMLAttributes<HTMLInputElement> {
  label?:   string
  error?:   string
  hint?:    string
  icon?:    React.ReactNode
}

export const Input = forwardRef<HTMLInputElement, InputProps>(
  ({ label, error, hint, icon, className, id, ...props }, ref) => {
    const inputId = id ?? label?.toLowerCase().replace(/\s+/g, '-')

    return (
      <div className="flex flex-col gap-1.5">
        {label && (
          <label
            htmlFor={inputId}
            className="text-[12px] font-semibold tracking-[0.2px] text-text-secondary dark:text-dark-surface3"
          >
            {label}
          </label>
        )}
        <div className="relative">
          {icon && (
            <span className="absolute left-4 top-1/2 -translate-y-1/2 text-text-tertiary">
              {icon}
            </span>
          )}
          <input
            ref={ref}
            id={inputId}
            className={clsx(
              'h-[52px] w-full rounded-md bg-light-surface2 dark:bg-dark-surface2',
              'px-4 text-[15px] font-normal text-text dark:text-dark-text',
              'border border-transparent dark:border-dark-surface3',
              'focus:outline-none focus:border-[1.5px] focus:border-primary',
              'placeholder:text-text-disabled dark:placeholder:text-dark-textDis',
              'transition-colors duration-100',
              error && 'border-error focus:border-error',
              icon && 'pl-11',
              className,
            )}
            {...props}
          />
        </div>
        {error && <p className="text-[12px] text-error font-medium">{error}</p>}
        {hint && !error && <p className="text-[12px] text-text-tertiary">{hint}</p>}
      </div>
    )
  }
)
Input.displayName = 'Input'

// ─── CARD ──────────────────────────────────────────────────────────────────

interface CardProps {
  children:   React.ReactNode
  className?: string
  padding?:   'sm' | 'md' | 'lg'
}

export function Card({ children, className, padding = 'md' }: CardProps) {
  const paddings = { sm: 'p-3', md: 'p-4', lg: 'p-5' }

  return (
    <div
      className={clsx(
        'rounded-lg bg-light-surface dark:bg-dark-surface',
        'border border-light-surface3 dark:border-dark-surface3',
        paddings[padding],
        className,
      )}
    >
      {children}
    </div>
  )
}

// ─── BADGE ─────────────────────────────────────────────────────────────────

type BadgeVariant = 'primary' | 'success' | 'warning' | 'error' | 'info' | 'neutral'

interface BadgeProps {
  variant?:   BadgeVariant
  children:   React.ReactNode
  className?: string
}

const badgeStyles: Record<BadgeVariant, string> = {
  primary: 'bg-primary-light text-primary-dark',
  success: 'bg-success-light text-success',
  warning: 'bg-warning-light text-warning',
  error:   'bg-error-light text-error',
  info:    'bg-info-light text-info',
  neutral: 'bg-light-surface2 dark:bg-dark-surface2 text-text-secondary',
}

export function Badge({ variant = 'neutral', children, className }: BadgeProps) {
  return (
    <span
      className={clsx(
        'inline-flex items-center px-3 py-1 rounded-full text-[12px] font-bold',
        badgeStyles[variant],
        className,
      )}
    >
      {children}
    </span>
  )
}

// ─── LABEL (overline) ──────────────────────────────────────────────────────

export function SectionLabel({ children, className }: { children: React.ReactNode; className?: string }) {
  return (
    <p className={clsx('text-[11px] font-bold tracking-[1.5px] uppercase text-primary', className)}>
      {children}
    </p>
  )
}

// ─── DIVIDER ───────────────────────────────────────────────────────────────

export function Divider({ className }: { className?: string }) {
  return <hr className={clsx('border-0 border-t border-light-divider dark:border-dark-divider', className)} />
}
