# Plano: Redesign do Link Público de Projeto (Timeline Web)

**Objetivo:** Atingir o mesmo nível de polish visual da página de timeline do CompanyCam  
**Referência:** https://app.companycam.com/timeline/E8xvFnHvbqPqWbyN  
**Rota atual:** `/p/[token]` — renderizado por `ox-admin/app/p/[token]/page.tsx`  
**Componente principal:** `ox-admin/components/public/ClientProjectPortal.tsx`

---

## Análise de diferenças: OX atual vs. CompanyCam

| Aspecto | CompanyCam (referência) | OX atual |
|---|---|---|
| Atribuição ("X shared with you") | Linha de destaque no topo, antes de tudo, fundo colorido sutil | Subtítulo pequeno ao lado do logo, na borda do header |
| Título do projeto | H1 grande, após a linha de metadata | H1 grande, correto |
| Metadata (data + endereço) | Uma linha só, acima do título | Duas linhas, acima do título |
| Hero da galeria | Imagem grande quase quadrada (aspect-square ou próximo) | `aspect-[16/10]`, ok mas pode melhorar |
| Thumbnails abaixo do hero | 3 miniaturas iguais, espaçamento generoso | Grid de 3 colunas, espaçamento menor |
| Label de data do grupo | Simples (ex: "2026-05-08"), peso leve | Uppercase tracking-wide, mais pesado visualmente |
| Fundo da página | Branco puro (#fff) | `bg-content-bg` (token customizado, pode variar) |
| Seções abaixo da galeria | Nenhuma — página LIMPA | Faturas pendentes + "Send a message" + "Get updates" |
| Footer | "Project timeline powered by" + logo (link) | "Project timeline powered by" + logo, SEM link |
| Espaçamento geral | Muito generoso, breathing room alto | Razoável, mas headers e seções competem |
| Bordas/separadores | Não usa bordas visíveis entre seções | `border-t border-border` em várias seções |

---

## Etapas de implementação

### Etapa 1 — Linha de atribuição "X shared a project timeline with you"

**Arquivo:** `ox-admin/components/public/ClientProjectPortal.tsx`  
**Arquivo de labels:** `ox-admin/components/public/labels.ts`

**Problema:** A atribuição fica escondida como um subtítulo no canto do header. No CompanyCam ela é uma faixa de destaque no topo da página, separada do conteúdo principal.

**O que fazer:**
- Criar um componente `<SharingBanner>` ou bloco acima do `<header>` com fundo levemente colorido (ex: `bg-blue-50` ou `bg-slate-50`) e border-bottom
- Exibir: `"[orgName] shared a project timeline with you."` em texto `text-sm text-slate-600`
- Retirar a linha de atribuição de dentro do `<header>` (o `<p>` com `sharedSubtitle` na linha 59–62 do arquivo atual)
- Manter o logo da organização dentro desta faixa, não no header

**Estrutura visual esperada:**
```
┌─────────────────────────────────────────────────┐
│  [Logo]  Empresa X shared a project timeline     │  ← SharingBanner (bg-slate-50)
│          with you.                               │
└─────────────────────────────────────────────────┘
  Created May 7, 2026  •  389 R. Castanhal...
  
  sdfsdf                                            ← H1 grande
```

---

### Etapa 2 — Header limpo: metadata + título

**Arquivo:** `ox-admin/components/public/ClientProjectPortal.tsx` (linhas 65–81)

**O que fazer:**
- Remover o `border-b border-border pb-6` do header principal — sem separador visual
- A metadata line (data + localização) deve ter `text-sm text-slate-400` (mais sutil, como no CompanyCam)
- Usar separador `•` entre data e endereço (já existe — manter)
- O `<h1>` deve ter mais margem superior em relação à metadata: de `pt-4` para `pt-2`
- Adicionar `mt-1` entre metadata e título para deixar mais arejado

---

### Etapa 3 — Galeria: hero maior e grid de thumbnails repaginado

**Arquivo:** `ox-admin/components/public/PublicTimelineGallery.tsx`

**3a — Aspect ratio do hero:**
- Para 1 imagem: mudar de `aspect-[16/10]` para `aspect-square` (mais próximo do CompanyCam que usa imagens 4032x4032)
- Para 4+ imagens: hero com `aspect-[4/3]` ou `aspect-square` — mais impactante que `16/10`

**3b — Thumbnails:**
- Aumentar `gap-2` para `gap-3` nas grids de miniaturas — mais respiro
- Manter `aspect-square` nas tiles
- Aumentar `rounded-lg` para `rounded-xl` nas tiles para look mais moderno

**3c — Label de data do grupo:**
- Mudar de `text-sm font-medium uppercase tracking-wide text-text-secondary` para `text-sm font-normal text-slate-400 mb-3`
- O formato da data deve ser `"8 de maio"` ou `"May 8"` (sem o ano, já que o contexto é recente) — ajustar `dayLabel()` para formato sem ano se o ano for o atual
- Remover `uppercase tracking-wide` — no CompanyCam a data é simples e sutil

**3d — Espaçamento entre grupos de dia:**
- Aumentar `space-y-12` para `space-y-16` no container principal de grupos

**3e — Lightbox:**
- O lightbox atual já é bom. Melhorias menores:
  - Adicionar `max-w-5xl` na imagem no lightbox para não ocupar 100% em telas muito largas
  - Tornar o fundo `bg-black/90` (mais opaco que `bg-black/85`)
  - Mostrar nome da fase + data da foto no caption do lightbox (já tem `phaseName`, adicionar `item.uploadedAt` formatado)

---

### Etapa 4 — Redesign do fundo e tokens de cor

**Arquivo:** `ox-admin/app/globals.css` e/ou `tailwind.config.ts`

**O que fazer:**
- Garantir que `bg-content-bg` resolva para `#ffffff` (branco puro) ou `#f9fafb` (slate-50) na rota `/p/`
- Se o token `content-bg` for compartilhado com o painel admin e não for branco, criar uma exceção só para o layout público
- No arquivo `page.tsx` do portal público: trocar `bg-content-bg` por `bg-white` explicitamente na `<div>` raiz, desacoplando do tema admin

---

### Etapa 5 — Minimizar seções secundárias abaixo da galeria

**Arquivo:** `ox-admin/components/public/ClientProjectPortal.tsx` (linhas 88–137)

**Problema:** Faturas, "Send a message" e "Get updates" aparecem visualmente no mesmo nível da galeria, poluindo a experiência de timeline limpa.

**O que fazer:**

**5a — Faturas pendentes:**
- Manter visível (é uma feature de negócio importante)
- Mas separar com mais espaço: adicionar `mt-16` e um `<hr>` leve antes
- Aplicar um fundo levemente diferente (ex: `bg-slate-50 rounded-xl p-5`) para contextualizar como "ação" separada do conteúdo

**5b — "Send a message":**
- Deixar colapsado por padrão (já está — ok)
- Mudar o botão de `rounded-full border border-border bg-surface` para um estilo mais sutil: apenas texto com ícone (ex: `💬 Send a message to the team` como link-text)
- Remover o `border-t border-border pt-8 mt-12` que cria uma separação visual pesada

**5c — "Get updates" (PublicIdentifyForm):**
- Tornar toda a seção colapsável, como o "Send a message"
- Por padrão exibir apenas o botão/link "Get updates on this project →"
- Só expandir quando clicado

**5d — Divisória visual:**
- Substituir `border-t border-border` por mais espaço em branco (`mt-16` ou `mt-20`) como divisória
- Estilo CompanyCam não usa linhas horizontais visíveis entre seções

---

### Etapa 6 — Footer com link para a OX

**Arquivo:** `ox-admin/components/public/ClientProjectPortal.tsx` (linhas 140–152)

**Problema:** O footer atual não tem link. No CompanyCam o footer tem um link para o site deles com UTM.

**O que fazer:**
- Tornar o logo/nome no footer um link `<a href="https://oxfieldservices.com">` (ou a URL da landing page)
- Adicionar `target="_blank" rel="noopener noreferrer"`
- Opcional: adicionar UTM `?utm_source=public_timeline&utm_medium=footer`
- Aplicar `hover:opacity-70 transition-opacity` no logo para indicar que é clicável
- Aumentar o espaçamento: `mt-20` antes do footer em vez de `mt-16`

---

### Etapa 7 — Banner mobile mais limpo

**Arquivo:** `ox-admin/components/features/projects/AppDownloadBanner.tsx`

**O que fazer:**
- Verificar se o banner mobile não quebra o layout visual da página em dispositivos pequenos
- Garantir que o banner fique sticky no topo (position: fixed) e não empurre o conteúdo para baixo causando layout shift
- Adicionar botão "X" para dispensar o banner e salvar preferência no `localStorage` (uma vez dispensado, não volta)

---

### Etapa 8 — Fase de progresso (opcional — novo recurso)

**Compara com CompanyCam:** O CompanyCam não tem barra de progresso de fases — mas a OX tem esse dado e pode ser um diferencial.

**O que fazer:**
- Adicionar uma barra de progresso sutil abaixo do título (antes da galeria)
- Exemplo: `████████░░  4 of 5 phases completed`
- Usar `bg-green-500` para completadas, `bg-slate-200` para pendentes
- Tamanho fino: `h-1.5 rounded-full`
- Mostrar apenas se houver mais de 1 fase

---

## Resumo dos arquivos a editar

| Arquivo | Tipo de mudança |
|---|---|
| `ox-admin/components/public/ClientProjectPortal.tsx` | Principal — layout, banner atribuição, seções colapsáveis, footer |
| `ox-admin/components/public/PublicTimelineGallery.tsx` | Aspect ratios, gaps, labels de data, lightbox |
| `ox-admin/components/public/labels.ts` | Ajustar textos, adicionar chaves para novos elementos |
| `ox-admin/app/p/[token]/page.tsx` | Trocar `bg-content-bg` por `bg-white` na raiz |
| `ox-admin/components/features/projects/AppDownloadBanner.tsx` | Sticky + dismiss com localStorage |

---

## Resultado esperado

```
┌─────────────────────────────────────────────────┐
│ [Logo]  Construtora X shared a project with you │  ← fundo slate-50, sutil
└─────────────────────────────────────────────────┘

  Created May 7  •  389 R. Castanhal, Florianópolis
  
  Reforma do Apartamento 13                         ← H1 grande, bold
  
  ████████░░  4 de 5 fases concluídas               ← barra slim (opcional)

  ┌──────────────────────────────────────────────┐
  │              [ Hero image ]                  │  ← aspect-square, full width
  └──────────────────────────────────────────────┘
  ┌────────────┐  ┌────────────┐  ┌────────────┐
  │ thumbnail  │  │ thumbnail  │  │ +12 fotos  │
  └────────────┘  └────────────┘  └────────────┘
  8 de maio


  ┌──────────────────────────────────────────────┐
  │ 💬  Enviar mensagem para a equipe            │  ← link sutil, colapsável
  └──────────────────────────────────────────────┘
  
  📧  Receber atualizações deste projeto →         ← link sutil, colapsável




  Project timeline powered by [OX logo →]          ← link para site, com hover
```
