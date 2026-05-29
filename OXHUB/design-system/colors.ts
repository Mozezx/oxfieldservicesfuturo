// OX Design System — Color Tokens para React Native
// Copiar para workhub-app, workhub-app-delivery, workhub-app-measurement
// Uso: import { Colors } from '@/constants/colors'

export const Colors = {
  // Primária
  primary:      '#14B8C8',
  primaryDark:  '#0B5C6B',
  primaryLight: '#E8F4F6',

  // Semânticas
  success:      '#22C55E',
  successLight: '#DCFCE7',
  warning:      '#F59E0B',
  warningLight: '#FEF3C7',
  error:        '#EF4444',
  errorLight:   '#FEF2F2',
  info:         '#3B82F6',
  infoLight:    '#EFF6FF',

  light: {
    bg:        '#F5F7FA',
    surface:   '#FFFFFF',
    surface2:  '#EEF2F6',
    surface3:  '#E4E4E7',
    divider:   '#E4E4E7',
    text:      '#111827',
    textSec:   '#6B7280',
    textTert:  '#9CA3AF',
    textDis:   '#D1D5DB',
    navBg:     'rgba(255,255,255,0.78)',
    navMuted:  '#9CA3AF',
  },

  dark: {
    bg:        '#0A0F1E',
    surface:   '#111827',
    surface2:  '#1A2235',
    surface3:  '#1E2A3E',
    divider:   'rgba(255,255,255,0.06)',
    text:      '#F3F4F6',
    textSec:   '#9CA3AF',
    textTert:  '#6B7280',
    textDis:   '#374151',
    navBg:     'rgba(26,34,53,0.72)',
    navMuted:  '#6B7280',
  },
} as const

// Radius
export const Radius = {
  sm:   8,
  md:   12,
  lg:   16,
  xl:   20,
  full: 999,
} as const

// Spacing
export const Spacing = {
  1:  4,
  2:  8,
  3:  12,
  4:  16,
  5:  20,
  6:  24,
  8:  32,
  10: 40,
} as const

// Tipografia
export const Typography = {
  display: { fontSize: 32, fontWeight: '800' as const, letterSpacing: -1 },
  h1:      { fontSize: 24, fontWeight: '700' as const, letterSpacing: -0.5 },
  h2:      { fontSize: 20, fontWeight: '700' as const, letterSpacing: -0.3 },
  h3:      { fontSize: 17, fontWeight: '600' as const },
  h4:      { fontSize: 15, fontWeight: '600' as const },
  bodyLg:  { fontSize: 16, fontWeight: '400' as const },
  body:    { fontSize: 15, fontWeight: '400' as const },
  bodySm:  { fontSize: 14, fontWeight: '400' as const },
  caption: { fontSize: 12, fontWeight: '600' as const, letterSpacing: 0.2 },
  overline:{ fontSize: 11, fontWeight: '700' as const, letterSpacing: 1.5 },
  fontFamily: 'Inter',
} as const

// Altura padrão de controles (botão, input)
export const CONTROL_HEIGHT = 52
