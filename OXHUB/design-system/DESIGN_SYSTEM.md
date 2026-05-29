# OX Design System
**Fonte da verdade para todos os projetos do ecossistema OXHUB / WORKHUB**

> Baseado no tema do `ox-app-worker` (Flutter). Todos os novos projetos web (Next.js) e mobile (React Native) devem usar estes tokens.

---

## IDENTIDADE VISUAL

- **Família:** Inter (Google Fonts)
- **Ícones:** Lucide Icons
- **Cor principal:** Teal `#14B8C8`
- **Estilo:** Clean, profissional, europeu, mobile-first
- **Modo:** Light + Dark

---

## PALETA DE CORES

### Primária
| Token | Hex | Uso |
|-------|-----|-----|
| `primary` | `#14B8C8` | Botões, links, foco, destaques |
| `primary-dark` | `#0B5C6B` | Hover, pressed state, dark accents |
| `primary-light` | `#E8F4F6` | Backgrounds de destaque suave |

### Backgrounds — Light Mode
| Token | Hex | Uso |
|-------|-----|-----|
| `bg-app` | `#F5F7FA` | Fundo geral da tela |
| `surface` | `#FFFFFF` | Cards, modais, inputs |
| `surface-2` | `#EEF2F6` | Inputs fill, row hover |
| `surface-3` | `#E4E4E7` | Bordas, separadores visuais |

### Backgrounds — Dark Mode
| Token | Hex | Uso |
|-------|-----|-----|
| `bg-app` | `#0A0F1E` | Fundo geral da tela |
| `surface` | `#111827` | Cards, modais |
| `surface-2` | `#1A2235` | Inputs fill, row hover |
| `surface-3` | `#1E2A3E` | Bordas sutis |
| `nav-bg` | `#1A2235 / 72%` | Navbar com blur |

### Texto — Light Mode
| Token | Hex | Uso |
|-------|-----|-----|
| `text-primary` | `#111827` | Títulos, texto principal |
| `text-secondary` | `#6B7280` | Labels, subtítulos |
| `text-tertiary` | `#9CA3AF` | Placeholders, dicas |
| `text-disabled` | `#D1D5DB` | Campos desabilitados |

### Texto — Dark Mode
| Token | Hex | Uso |
|-------|-----|-----|
| `text-primary` | `#F3F4F6` | Títulos, texto principal |
| `text-secondary` | `#9CA3AF` | Labels, subtítulos |
| `text-tertiary` | `#6B7280` | Placeholders |

### Semânticas (ambos os modos)
| Token | Hex | Light bg | Uso |
|-------|-----|----------|-----|
| `success` | `#22C55E` | `#DCFCE7` | Confirmação, concluído |
| `warning` | `#F59E0B` | `#FEF3C7` | Atenção, pendente |
| `error` | `#EF4444` | `#FEF2F2` | Erros, perigo |
| `info` | `#3B82F6` | `#EFF6FF` | Informação |

### Divider
| Modo | Valor |
|------|-------|
| Light | `#E4E4E7` / `rgba(17,24,39,0.06)` |
| Dark | `rgba(255,255,255,0.06)` |

---

## TIPOGRAFIA

**Fonte:** Inter (Google Fonts)  
**Escala:**

| Role | Size | Weight | Letter-spacing | Uso |
|------|------|--------|---------------|-----|
| `display` | 32px | 800 | -1px | Títulos de tela grande |
| `h1` | 24px | 700 | -0.5px | Título de página |
| `h2` | 20px | 700 | -0.3px | Seção principal |
| `h3` | 17px | 600 | 0 | Card title, subseção |
| `h4` | 15px | 600 | 0 | Rótulo destacado |
| `body-lg` | 16px | 400 | 0 | Texto corrido largo |
| `body` | 15px | 400 | 0 | Texto corrido padrão |
| `body-sm` | 14px | 400 | 0 | Texto secundário |
| `caption` | 12px | 600 | 0.2px | Labels, chips, badges |
| `overline` | 11px | 700 | 1.5px | Seção labels, tags |

---

## ESPAÇAMENTO

Base: **4px**

| Token | px | Uso típico |
|-------|----|-----------|
| `space-1` | 4px | Gap mínimo |
| `space-2` | 8px | Gap interno pequeno |
| `space-3` | 12px | Gap entre elementos |
| `space-4` | 16px | Padding de card, input |
| `space-5` | 20px | Gap de seção |
| `space-6` | 24px | Padding de tela |
| `space-8` | 32px | Separação de seções |
| `space-10` | 40px | Seções grandes |

**Padding de tela (mobile):** 20px horizontal  
**Padding de tela (desktop):** 24–32px horizontal  

---

## BORDER RADIUS

| Token | px | Uso |
|-------|----|-----|
| `radius-sm` | 8px | Badges, tags pequenas |
| `radius-md` | 12px | Botões, inputs, chips |
| `radius-lg` | 16px | Cards, modais |
| `radius-xl` | 20px | Drawers, sheets |
| `radius-full` | 999px | Avatares, pills |

---

## SOMBRAS

| Token | Valor | Uso |
|-------|-------|-----|
| `shadow-sm` | `0 1px 3px rgba(0,0,0,0.08)` | Cards sutis |
| `shadow-md` | `0 4px 16px rgba(15,76,129,0.16)` | Botão primário ativo |
| `shadow-lg` | `0 8px 32px rgba(0,0,0,0.12)` | Modais, dropdowns |
| `shadow-none` | `none` | Elevação zero (padrão dos cards) |

> Cards usam **elevation 0** — sem sombra por padrão. Bordas e fundos definem hierarquia.

---

## COMPONENTES

### Botão Primário
- Height: **52px**
- Border-radius: **12px**
- Background: `primary (#14B8C8)`
- Text: branco, 14px, 700
- Shadow: `shadow-md` quando habilitado
- Disabled: opacity 0.45

### Botão Secundário (Outline)
- Height: **52px**
- Border-radius: **12px**
- Border: 1.5px `primary`
- Text: `primary`, 14px, 700

### Botão Destrutivo
- Height: **52px**
- Border-radius: **12px**
- Border: 1.5px `error`
- Text: `error`, 14px, 700

### Input
- Height: **52px** (1 linha)
- Border-radius: **12px**
- Fill: `surface-2`
- Border: none (light) / 1px `surface-3` (dark)
- Border focus: 1.5px `primary`
- Label: 12px, 600, `text-secondary`, acima do campo
- Hint: `text-disabled`
- Padding: 16px horizontal

### Card
- Background: `surface`
- Border-radius: **16px**
- Elevation: 0 (sem sombra)
- Padding interno: 16–20px

### Badge / Chip
- Border-radius: **20px** (pill)
- Padding: 6px 12px
- Font: 12px, 700
- Variantes: primary, success, warning, error, neutral

### Status Badge
| Status | Cor | Background |
|--------|-----|-----------|
| Ativo / Concluído | `success #22C55E` | `#DCFCE7` |
| Pendente / Atenção | `warning #F59E0B` | `#FEF3C7` |
| Erro / Cancelado | `error #EF4444` | `#FEF2F2` |
| Informação | `info #3B82F6` | `#EFF6FF` |
| Neutro | `text-secondary` | `surface-2` |

### Avatar
- Border-radius: full (círculo)
- Tamanhos: 32px / 40px / 48px / 64px
- Fallback: iniciais sobre `primary-light`

### Divider
- Height: 1px
- Color: `divider` (adaptativo por modo)

---

## GRADIENTES

| Nome | Valor | Uso |
|------|-------|-----|
| `gradient-hero` | `#FFF → #F8F8F8` (top→bottom) | Hero sections |
| `gradient-accent` | `#0B242A → #0B242A` | Destaques escuros |
| `gradient-surface` | `#F4F4F5 → #FFF` | Backgrounds suaves |
| `gradient-overlay` | `transparent → rgba(0,0,0,0.95)` | Overlay sobre foto |

---

## ÍCONES

**Biblioteca:** [Lucide Icons](https://lucide.dev)
- Web: `lucide-react`
- Mobile: `lucide-react-native`
- Tamanho padrão: **18px** (inline), **20px** (standalone), **24px** (nav)
- Stroke width: **1.5px** (padrão Lucide)
- Cor: herda do contexto (text-secondary para ícones decorativos)

---

## ANIMAÇÕES / TRANSIÇÕES

| Tipo | Duração | Easing | Uso |
|------|---------|--------|-----|
| Micro | 100ms | ease-out | Hover, press |
| Padrão | 200ms | ease-out | Mostrar/ocultar, fade |
| Entrada | 300ms | ease-out | Modais, drawers, slides |
| Lenta | 500ms | ease-in-out | Transições de tela |

---

## STACK DE UI — BIBLIOTECAS OBRIGATÓRIAS (Web)

> Estas bibliotecas formam a camada de qualidade visual do produto. **Não substituir por alternativas** sem decisão consciente — cada uma tem papel específico.

---

### 1. Tailwind CSS — Utilitários de estilo
**Versão:** 3.x  
**Instalação:** `npm install -D tailwindcss`  
**Papel:** Base de todos os estilos. Nunca escrever CSS manual quando Tailwind cobre.

- Usar o `tailwind.config.ts` do design system (já criado em `design-system/`)
- Todos os tokens de cor, radius, shadow e tipografia já estão mapeados
- Classes utilitárias direto no JSX — sem CSS modules, sem styled-components
- Dark mode via classe `.dark` no `<html>` (não `media`)

```bash
# Setup em cada projeto Next.js
npx create-next-app@latest nome-do-app --typescript --tailwind --app
# Depois substituir o tailwind.config.ts pelo do design-system/
```

---

### 2. Shadcn/ui — Componentes de base
**Site:** https://ui.shadcn.com  
**Instalação:** `npx shadcn@latest init`  
**Papel:** Componentes acessíveis, headless, estilizáveis com Tailwind. **Não é uma lib de npm** — gera os componentes direto no projeto (você possui o código).

**Componentes prioritários a instalar em cada projeto:**
```bash
npx shadcn@latest add button input card badge
npx shadcn@latest add dialog drawer sheet
npx shadcn@latest add dropdown-menu context-menu
npx shadcn@latest add select command combobox
npx shadcn@latest add table data-table
npx shadcn@latest add tabs navigation-menu
npx shadcn@latest add toast sonner
npx shadcn@latest add avatar skeleton
npx shadcn@latest add progress separator
npx shadcn@latest add calendar date-picker
npx shadcn@latest add form (react-hook-form + zod)
```

**Regra de customização:** Após instalar, sobrescrever as variáveis CSS do shadcn com os tokens do OX Design System no `globals.css`:
```css
:root {
  --primary: 188 75% 43%;        /* #14B8C8 em HSL */
  --primary-foreground: 0 0% 100%;
  --radius: 0.75rem;             /* 12px */
}
```

---

### 3. Radix UI — Primitivos acessíveis
**Site:** https://radix-ui.com  
**Instalação:** `npm install @radix-ui/react-[componente]`  
**Papel:** Base headless do Shadcn. Usar diretamente quando precisar de primitivos que o Shadcn não cobre.

**Quando usar diretamente (além do Shadcn):**
- `@radix-ui/react-tooltip` — tooltips em dashboards e ícones
- `@radix-ui/react-popover` — popovers customizados
- `@radix-ui/react-hover-card` — cards de preview ao hover
- `@radix-ui/react-accordion` — FAQs, seções colapsáveis

**Garantia Radix:** Teclado, foco, ARIA e screen reader funcionam sem configuração.

---

### 4. Framer Motion — Animações
**Instalação:** `npm install framer-motion`  
**Papel:** Animações de entrada, saída, layout e gestos. Nenhuma animação deve ser feita manualmente em CSS quando Framer Motion cobre com mais qualidade.

**Padrões obrigatórios:**

```tsx
// Entrada de página
const pageVariants = {
  hidden:  { opacity: 0, y: 16 },
  visible: { opacity: 1, y: 0, transition: { duration: 0.3, ease: 'easeOut' } },
}

// Entrada de lista (stagger)
const listVariants = {
  hidden:  { opacity: 0 },
  visible: { opacity: 1, transition: { staggerChildren: 0.06 } },
}
const itemVariants = {
  hidden:  { opacity: 0, y: 12 },
  visible: { opacity: 1, y: 0 },
}

// Card hover
<motion.div whileHover={{ y: -2 }} transition={{ duration: 0.15 }}>

// Modal
<AnimatePresence>
  {open && (
    <motion.div
      initial={{ opacity: 0, scale: 0.96 }}
      animate={{ opacity: 1, scale: 1 }}
      exit={{ opacity: 0, scale: 0.96 }}
      transition={{ duration: 0.2 }}
    />
  )}
</AnimatePresence>
```

**Casos de uso no OXHUB:**
- Entrada de cards no dashboard (stagger)
- Abertura de modais e drawers
- Transição entre abas e páginas
- Hover em cards de serviço e parceiros
- Progress bars animadas (obras, orçamentos)
- Números animados em KPIs (contagem)

---

### 5. Recharts — Gráficos (dashboards)
**Instalação:** `npm install recharts`  
**Papel:** Gráficos do OX Management Dashboard e WORKHUB Dashboard.

**Gráficos necessários por módulo:**

| Módulo | Gráfico | Componente Recharts |
|--------|---------|-------------------|
| Dashboard admin | Receita mensal | `AreaChart` |
| Dashboard admin | Obras por status | `PieChart` / `DonutChart` |
| Dashboard admin | Orçamentos vs aprovados | `BarChart` |
| Dashboard admin | Funil de conversão | `FunnelChart` |
| Financeiro | Faturamento acumulado | `AreaChart` |
| Parceiros | Performance | `RadarChart` |

**Paleta de cores para gráficos:**
```tsx
const CHART_COLORS = {
  primary:  '#14B8C8',
  success:  '#22C55E',
  warning:  '#F59E0B',
  error:    '#EF4444',
  info:     '#3B82F6',
  muted:    '#6B7280',
  muted2:   '#1A2235', // dark fill
}
```

**Alternativa:** `@tremor/react` — componentes de dashboard prontos que usam Recharts internamente. Mais rápido para prototipar KPIs e gráficos.
```bash
npm install @tremor/react
# Usar: <AreaChart />, <DonutChart />, <BarChart />, <Metric />, <Card />
```

---

### 6. React Hook Form + Zod — Formulários
**Instalação:** `npm install react-hook-form zod @hookform/resolvers`  
**Papel:** Todos os formulários do sistema. Nunca usar estado manual para forms.

```tsx
// Padrão obrigatório para todos os formulários
import { useForm } from 'react-hook-form'
import { zodResolver } from '@hookform/resolvers/zod'
import { z } from 'zod'

const schema = z.object({
  address:  z.string().min(5, 'Endereço obrigatório'),
  service:  z.string().min(1, 'Selecione um serviço'),
  phone:    z.string().regex(/^\+\d{10,}$/, 'Telefone inválido'),
})

const form = useForm({ resolver: zodResolver(schema) })
```

---

### 7. TanStack Query — Estado servidor
**Instalação:** `npm install @tanstack/react-query`  
**Já usado no `ox-admin` — replicar para todos os projetos web.**

```tsx
// Padrão obrigatório para todas as chamadas de API
const { data, isLoading } = useQuery({
  queryKey: ['quotations', status],
  queryFn:  () => api.get('/workhub/quotations', { params: { status } }),
  staleTime: 30_000,
})
```

---

### 8. next-themes — Dark mode
**Instalação:** `npm install next-themes`  
**Papel:** Toggle light/dark em todos os projetos Next.js.

```tsx
// _app.tsx ou layout.tsx
import { ThemeProvider } from 'next-themes'
<ThemeProvider attribute="class" defaultTheme="dark" enableSystem>
  {children}
</ThemeProvider>
```

---

## STACK DE UI — BIBLIOTECAS MOBILE (React Native / Expo)

### 1. NativeWind — Tailwind para React Native
**Instalação:** `npm install nativewind` + `npm install -D tailwindcss`  
**Papel:** Usar as mesmas classes Tailwind do web no React Native.

```tsx
// Mesmo padrão do web
<View className="flex-1 bg-[#0A0F1E] p-4">
  <Text className="text-lg font-bold text-[#F3F4F6]">Título</Text>
</View>
```

### 2. React Native Reanimated — Animações
**Instalação:** `npx expo install react-native-reanimated`  
**Papel:** Equivalente ao Framer Motion no mobile. Animações de 60fps na thread nativa.

### 3. Expo Router — Navegação
**Instalação:** já incluso no Expo SDK  
**Papel:** Navegação file-based (igual Next.js App Router). Usar em todos os apps.

### 4. React Native Gesture Handler
**Instalação:** `npx expo install react-native-gesture-handler`  
**Papel:** Swipe, long press, drag — interações nativas precisas.

---

## REFERÊNCIAS VISUAIS

> Estes produtos são o benchmark de qualidade que o OXHUB deve alcançar.

| Produto | O que observar |
|---------|---------------|
| **Linear** | Densidade de informação, dark mode, micro-animações, atalhos |
| **Vercel Dashboard** | Tipografia, KPIs, gráficos, layouts de dashboard |
| **Stripe Dashboard** | Tabelas, filtros, modais, estados de loading |
| **Notion** | Hierarquia visual, espaçamento generoso, sem excessos |
| **Raycast** | Comandos, busca, glass effects |
| **Figma** | Painéis laterais, toolbars, overlays |

---

## REGRAS DE USO

1. **Nunca usar cores fora da paleta** — se precisar de uma nova, adicionar ao sistema
2. **Inter em tudo** — sem exceção em nenhum projeto
3. **Lucide para ícones** — consistência visual garantida
4. **Border-radius 12px para interativos, 16px para containers**
5. **Cards sem sombra** — hierarquia por fundo e borda, não por elevação
6. **Altura de botão sempre 52px** — toque confortável em mobile
7. **Labels de input sempre acima do campo** — nunca placeholder como único label
8. **Dark mode obrigatório** — todos os projetos devem suportar desde o início
9. **Shadcn/ui é a base dos componentes web** — nunca criar Button/Input/Modal do zero
10. **Framer Motion para toda animação não-trivial** — sem keyframes CSS manuais
11. **React Hook Form + Zod para todo formulário** — sem `useState` para campos de form
12. **TanStack Query para toda chamada de API** — sem `useEffect` + `fetch` manual
13. **Recharts/Tremor para gráficos** — nunca canvas manual ou libs externas não listadas
14. **NativeWind no mobile** — mesmos tokens Tailwind do web, sem StyleSheet manual
