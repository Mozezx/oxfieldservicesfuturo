// OX Design System — Tailwind Config
// Copiar este arquivo para workhub-web, workhub-materials, workhub-partners,
// workhub-quotation e workhub-dashboard

import type { Config } from 'tailwindcss'

const config: Config = {
  darkMode: 'class',
  content: [
    './src/pages/**/*.{js,ts,jsx,tsx,mdx}',
    './src/components/**/*.{js,ts,jsx,tsx,mdx}',
    './src/app/**/*.{js,ts,jsx,tsx,mdx}',
  ],
  theme: {
    extend: {
      colors: {
        // Primária
        primary: {
          DEFAULT: '#14B8C8',
          dark:    '#0B5C6B',
          light:   '#E8F4F6',
        },

        // Semânticas
        success: {
          DEFAULT: '#22C55E',
          light:   '#DCFCE7',
        },
        warning: {
          DEFAULT: '#F59E0B',
          light:   '#FEF3C7',
        },
        error: {
          DEFAULT: '#EF4444',
          light:   '#FEF2F2',
        },
        info: {
          DEFAULT: '#3B82F6',
          light:   '#EFF6FF',
        },

        // Light mode
        light: {
          bg:       '#F5F7FA',
          surface:  '#FFFFFF',
          surface2: '#EEF2F6',
          surface3: '#E4E4E7',
          divider:  '#E4E4E7',
        },

        // Dark mode
        dark: {
          bg:       '#0A0F1E',
          surface:  '#111827',
          surface2: '#1A2235',
          surface3: '#1E2A3E',
          divider:  'rgba(255,255,255,0.06)',
        },

        // Texto
        text: {
          primary:   '#111827',
          secondary: '#6B7280',
          tertiary:  '#9CA3AF',
          disabled:  '#D1D5DB',
        },
      },

      fontFamily: {
        sans: ['Inter', 'system-ui', 'sans-serif'],
      },

      fontSize: {
        'display': ['32px', { fontWeight: '800', letterSpacing: '-1px', lineHeight: '1.1' }],
        'h1':      ['24px', { fontWeight: '700', letterSpacing: '-0.5px', lineHeight: '1.2' }],
        'h2':      ['20px', { fontWeight: '700', letterSpacing: '-0.3px', lineHeight: '1.3' }],
        'h3':      ['17px', { fontWeight: '600', lineHeight: '1.4' }],
        'h4':      ['15px', { fontWeight: '600', lineHeight: '1.4' }],
        'body-lg': ['16px', { fontWeight: '400', lineHeight: '1.6' }],
        'body':    ['15px', { fontWeight: '400', lineHeight: '1.6' }],
        'body-sm': ['14px', { fontWeight: '400', lineHeight: '1.5' }],
        'caption': ['12px', { fontWeight: '600', letterSpacing: '0.2px', lineHeight: '1.4' }],
        'overline':['11px', { fontWeight: '700', letterSpacing: '1.5px', lineHeight: '1.4' }],
      },

      borderRadius: {
        'sm':   '8px',
        'md':   '12px',
        'lg':   '16px',
        'xl':   '20px',
        'full': '999px',
      },

      boxShadow: {
        'sm':   '0 1px 3px rgba(0,0,0,0.08)',
        'md':   '0 4px 16px rgba(15,76,129,0.16)',
        'lg':   '0 8px 32px rgba(0,0,0,0.12)',
        'none': 'none',
      },

      spacing: {
        '18': '72px',
        '13': '52px', // altura padrão de botão/input
      },

      height: {
        'control': '52px', // altura padrão de botões e inputs
      },
    },
  },
  plugins: [],
}

export default config
