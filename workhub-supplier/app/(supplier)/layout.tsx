'use client';

import Link from 'next/link';
import { usePathname } from 'next/navigation';
import { useEffect, useState } from 'react';
import { useTheme } from 'next-themes';
import {
  BarChart3,
  Package,
  ShoppingBag,
  DollarSign,
  LogOut,
  Store,
  Sun,
  Moon,
} from 'lucide-react';

const NAV = [
  { href: '/dashboard', label: 'Visão Geral', icon: BarChart3 },
  { href: '/produtos', label: 'Produtos', icon: Package },
  { href: '/pedidos', label: 'Pedidos', icon: ShoppingBag },
  { href: '/financeiro', label: 'Financeiro', icon: DollarSign },
];

export default function SupplierLayout({ children }: { children: React.ReactNode }) {
  const pathname = usePathname();
  const { theme, setTheme } = useTheme();
  const [mounted, setMounted] = useState(false);

  useEffect(() => { setMounted(true); }, []);

  return (
    <div className="flex min-h-screen bg-background">
      <aside
        className="w-[224px] fixed inset-y-0 left-0 z-20 flex flex-col border-r border-border"
        style={{ background: 'var(--color-sidebar)' }}
      >
        {/* Brand */}
        <div className="h-[56px] flex items-center px-5 gap-3 border-b border-border flex-shrink-0">
          <div
            className="w-7 h-7 flex items-center justify-center flex-shrink-0"
            style={{ background: 'var(--color-primary)' }}
          >
            <span
              className="font-bold text-[10px] tracking-tight leading-none"
              style={{
                color: 'var(--color-primary-foreground)',
                fontFamily: 'var(--font-dm-mono), monospace',
              }}
            >
              OX
            </span>
          </div>
          <div className="flex flex-col leading-none">
            <span
              className="text-[11px] font-bold tracking-[0.14em] uppercase text-foreground"
              style={{ fontFamily: 'var(--font-barlow), sans-serif' }}
            >
              OXHUB
            </span>
            <span className="text-[8px] tracking-[0.12em] uppercase text-muted-foreground mt-[2px]">
              Supplier
            </span>
          </div>
        </div>

        {/* Navigation */}
        <nav className="flex-1 px-3 py-5 space-y-[2px] overflow-y-auto">
          <p className="text-[9px] font-bold tracking-[0.18em] uppercase text-muted-foreground/50 px-2 pb-2.5">
            Menu
          </p>
          {NAV.map(({ href, label, icon: Icon }) => {
            const active =
              pathname === href ||
              (href !== '/dashboard' && pathname.startsWith(href));
            return (
              <Link
                key={href}
                href={href}
                className="relative flex items-center gap-2.5 px-3 py-[9px] rounded-md text-[13px] transition-colors duration-150"
                style={
                  active
                    ? {
                        color: 'var(--color-primary)',
                        background: 'color-mix(in oklch, var(--color-primary) 10%, transparent)',
                        fontWeight: 500,
                      }
                    : {
                        color: 'var(--color-muted-foreground)',
                      }
                }
                onMouseEnter={(e) => {
                  if (!active) {
                    (e.currentTarget as HTMLElement).style.color = 'var(--color-foreground)';
                    (e.currentTarget as HTMLElement).style.background =
                      'color-mix(in oklch, var(--color-foreground) 5%, transparent)';
                  }
                }}
                onMouseLeave={(e) => {
                  if (!active) {
                    (e.currentTarget as HTMLElement).style.color = 'var(--color-muted-foreground)';
                    (e.currentTarget as HTMLElement).style.background = 'transparent';
                  }
                }}
              >
                {active && (
                  <span
                    className="absolute left-0 top-1/2 -translate-y-1/2 w-[3px] h-[18px] rounded-r-full"
                    style={{ background: 'var(--color-primary)' }}
                  />
                )}
                <Icon className="h-[15px] w-[15px] flex-shrink-0" />
                {label}
              </Link>
            );
          })}
        </nav>

        {/* Footer */}
        <div className="px-3 py-3 border-t border-border space-y-[2px] flex-shrink-0">
          <Link
            href="/cadastro"
            className="flex items-center gap-2.5 px-3 py-[9px] rounded-md text-[13px] text-muted-foreground transition-colors duration-150 hover:text-foreground"
            onMouseEnter={(e) => {
              (e.currentTarget as HTMLElement).style.background =
                'color-mix(in oklch, var(--color-foreground) 5%, transparent)';
            }}
            onMouseLeave={(e) => {
              (e.currentTarget as HTMLElement).style.background = 'transparent';
            }}
          >
            <Store className="h-[15px] w-[15px]" />
            Minha loja
          </Link>

          {mounted && (
            <button
              className="w-full flex items-center gap-2.5 px-3 py-[9px] rounded-md text-[13px] text-muted-foreground transition-colors duration-150"
              onClick={() => setTheme(theme === 'dark' ? 'light' : 'dark')}
              onMouseEnter={(e) => {
                (e.currentTarget as HTMLElement).style.color = 'var(--color-foreground)';
                (e.currentTarget as HTMLElement).style.background =
                  'color-mix(in oklch, var(--color-foreground) 5%, transparent)';
              }}
              onMouseLeave={(e) => {
                (e.currentTarget as HTMLElement).style.color = 'var(--color-muted-foreground)';
                (e.currentTarget as HTMLElement).style.background = 'transparent';
              }}
            >
              {theme === 'dark' ? (
                <Sun className="h-[15px] w-[15px]" />
              ) : (
                <Moon className="h-[15px] w-[15px]" />
              )}
              {theme === 'dark' ? 'Modo claro' : 'Modo escuro'}
            </button>
          )}

          <button
            className="w-full flex items-center gap-2.5 px-3 py-[9px] rounded-md text-[13px] text-muted-foreground transition-colors duration-150"
            onMouseEnter={(e) => {
              (e.currentTarget as HTMLElement).style.color = 'var(--color-destructive)';
              (e.currentTarget as HTMLElement).style.background =
                'color-mix(in oklch, var(--color-destructive) 8%, transparent)';
            }}
            onMouseLeave={(e) => {
              (e.currentTarget as HTMLElement).style.color = 'var(--color-muted-foreground)';
              (e.currentTarget as HTMLElement).style.background = 'transparent';
            }}
          >
            <LogOut className="h-[15px] w-[15px]" />
            Sair
          </button>
        </div>
      </aside>

      <main className="flex-1 ml-[224px] min-h-screen">{children}</main>
    </div>
  );
}
