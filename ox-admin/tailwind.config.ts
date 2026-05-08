import type { Config } from 'tailwindcss'

const config: Config = {
  content: [
    './app/**/*.{ts,tsx}',
    './components/**/*.{ts,tsx}',
    './lib/**/*.{ts,tsx}',
  ],
  theme: {
    extend: {
      colors: {
        // Sidebar (dark navy)
        'sidebar-bg':     '#1E293B',
        'sidebar-text':   '#94A3B8',
        'sidebar-hover':  '#334155',
        'sidebar-active': '#EFF6FF',
        'sidebar-border': '#334155',
        // Content area (light)
        'content-bg':     '#F8FAFC',
        surface:          '#FFFFFF',
        'surface-hover':  '#F1F5F9',
        // Accent (professional blue)
        accent:           '#2563EB',
        'accent-hover':   '#1D4ED8',
        'accent-muted':   '#EFF6FF',
        // Text
        'text-primary':   '#0F172A',
        'text-secondary': '#64748B',
        'text-muted':     '#94A3B8',
        'text-disabled':  '#CBD5E1',
        // Borders
        border:           '#E2E8F0',
        divider:          '#F1F5F9',
        // Status
        success:          '#16A34A',
        'success-muted':  '#DCFCE7',
        warning:          '#D97706',
        'warning-muted':  '#FEF3C7',
        error:            '#DC2626',
        'error-muted':    '#FEE2E2',
        info:             '#0891B2',
        'info-muted':     '#CFFAFE',
        // Login page uses bg-primary for full-screen dark background
        primary:          '#1E293B',
      },
      fontFamily: {
        sans: ['Inter', 'system-ui', 'sans-serif'],
      },
      borderRadius: {
        card:  '8px',
        btn:   '6px',
        input: '6px',
      },
    },
  },
  plugins: [],
}

export default config
