# OX Field Services — Prompt de Redesign Completo para IA de Design

## Contexto do Produto

**Nome:** OX Field Services
**Tipo:** Aplicativo mobile (iOS + Android) para gestão de serviços de campo
**Usuário:** Cliente final que contrata prestadores de serviço (pedreiros, eletricistas, técnicos etc.)
**Objetivo do usuário:** Acompanhar projetos, verificar fases de execução, liberar pagamentos via escrow e avaliar prestadores

---

## Direção Visual Desejada

Design **moderno, premium e profissional** para um app B2B de campo. Inspiração:
- Linear, Notion, Stripe — clareza e hierarquia impecáveis
- Aplicativos de construção como Procore, PlanGrid — seriedade e confiança
- Estética 2024/2025: espaços generosos, tipografia bold, micro-animações sutis

**Paleta de cores (nova — diferente do atual azul claro):**
- Background: `#0F0F12` (quase preto, dark mode) ou `#F8F6F2` (off-white quente, light)
- Primária: `#FF6B35` (laranja construção) ou `#6366F1` (índigo elétrico)
- Acento: `#22D3A5` (verde menta vibrante) para status de sucesso/aprovação
- Superfície: `#1C1C22` (dark) ou `#FFFFFF` (light)
- Texto principal: `#F5F5F7` (dark) ou `#111118` (light)
- Texto secundário: `#8A8A99` em ambos os modos

**Tipografia:**
- Família: **Geist** ou **Plus Jakarta Sans** (peso 400 a 900)
- Títulos grandes: peso 800–900, tamanho 28–36px, line-height apertado (1.0–1.15)
- Corpo: peso 400–500, tamanho 14–16px
- Labels de seção: uppercase, peso 700, letter-spacing 1.5px, tamanho 10–11px

**Border radius:**
- Cards grandes: 24px
- Inputs e botões: 16px
- Chips e badges: 100px (pill)
- Ícone containers: 16px

---

## Telas a Criar (8 telas principais)

---

### TELA 1 — Onboarding (3 slides)

**Estrutura:**
- Fundo: gradiente sutil ou fundo escuro com textura geométrica leve
- Slide 1: ícone de lista/projetos + título "Gerencie seus projetos" + subtítulo curto
- Slide 2: ícone de equipe/pessoas + título "Acompanhe sua equipe" + subtítulo
- Slide 3: ícone de escudo/cadeado + título "Pagamentos seguros com escrow" + subtítulo
- Indicadores de página: pill ativo (48px largo) + dots inativos (10px)
- Botão primário fullwidth no rodapé: "Próximo" / "Começar"
- Link "Pular" discreto no canto superior direito

**Elementos visuais únicos:**
- Cada slide tem uma ilustração minimalista 3D ou ícone superdimensionado (96×96px) com fundo em gradiente e sombra colorida (glow effect)
- Círculos decorativos sutis nos cantos (blur alto, baixa opacidade)

---

### TELA 2 — Login

**Estrutura:**
- Logo da empresa centralizado (110px, fundo circular com glow)
- Título bold: "Entrar na sua conta"
- Subtítulo: "Bem-vindo de volta"
- Campo email com ícone de envelope prefixado
- Campo senha com ícone de cadeado + toggle de visibilidade
- Link "Esqueceu a senha?" alinhado à direita
- Botão primário fullwidth: "Entrar"
- Divisor "ou continue com" + botões Google e Facebook lado a lado
- Rodapé: "Não tem conta? Cadastre-se →"

**Visual:**
- Fundo com gradiente suave do background ao surface
- Card flutuante centralizado (no light mode) ou sem card (full bleed no dark)
- Inputs com fundo levemente elevado, border sutil
- Botão com gradiente da cor primária + sombra colorida (glow)

---

### TELA 3 — Lista de Projetos (Home)

**Estrutura:**
- Header colapsável expandido (height 140px):
  - Saudação "Olá, [Nome] 👋" em bold 26px
  - Subtítulo: "X projetos ativos"
  - Avatar do usuário à direita (44px circular com borda)
- Chips de filtro horizontal: "Todos" | "Ativos" | "Encerrados"
  - Chip selecionado: cor primária com fundo suave, pill shape
- Seção "Atividade recente": carrossel horizontal de fotos de obra (72×72px, radius 12px)
- Lista de cards de projetos (separação por 12px)
- FAB no canto inferior direito: ícone de link/corrente, cor accent, sombra

**Card de Projeto (componente):**
- Radius 24px, sombra sutil
- Foto cover à esquerda (64×64px, radius 12px) ou placeholder com ícone
- Título do projeto bold 16px, 2 linhas max
- Badge de status (pill): cores semânticas
  - `in_execution`: azul/índigo
  - `active_escrow`: laranja
  - `contract_signed`: púrpura
  - `matched`: ciano
  - `closed`: cinza
  - `draft`: cinza claro
- Linha de info: ícone € + valor + separador · + ícone calendário + data
- Barra de progresso das fases (se houver)
- Chevron direito discreto

---

### TELA 4 — Detalhe do Projeto

**Estrutura:**
- Hero SliverAppBar (220px expandida, pinned):
  - Foto de capa (cover evidence) em parallax com overlay gradiente escuro-transparente-escuro
  - Se sem foto: gradiente da cor primária
  - Back button com fundo semi-transparente (blur) no canto superior esquerdo
- Conteúdo scrollável:

**Seção: Cabeçalho**
- Título bold 22px
- Badge de status
- Chips de labels (se houver)

**Seção: Informações** (card com label "INFORMAÇÕES" em uppercase)
- Rows: cada row tem ícone em container (32×32, radius 8, fundo elevado) + "Label: **Valor**"
- Campos: Responsável, Orçamento (€), Prazo, Localização

**Seção: Equipe** (card com label "EQUIPE")
- Nome do líder e número de membros

**Seção: Fases** (label "FASES" + lista)
- Cada fase: container radius 16px
  - Ícone de status à esquerda (44×44px, radius 14px):
    - Pendente: círculo cinza
    - Em andamento: loader azul/índigo com fundo azul claro
    - Concluída: check verde com fundo verde claro
  - Nome da fase bold + badge de status
  - Assignee se houver
  - Chevron à direita
  - Fundo: azul claro suave se em andamento

**Seção: Pagamentos** (card "PAGAMENTOS")
- Row: escrow bloqueado (ícone cadeado)
- Row: valor liberado (ícone check)
- Link "Ver financeiro →"

**Seção: Avaliar prestador** (card com borda warning, apenas quando disponível)
- 5 estrelas interativas
- Campo de comentário
- Botão enviar

**Seção: Timeline** (abaixo das fases)

---

### TELA 5 — Estado Vazio (Sem Projetos)

**Estrutura:**
- Ícone central grande (pasta aberta, 96px) com fundo em gradiente suave
- Título: "Nenhum projeto por aqui"
- Subtítulo: "Use o link do seu contratante para entrar em um projeto"
- Botão primário: "Adicionar por link"

---

### TELA 6 — Loading / Skeleton States

**Para lista de projetos:**
- 3 cards em skeleton: shimmer animado (wave da esquerda para direita)
- Mesma estrutura do card real, substituída por retângulos arredondados cinza

---

### TELA 7 — Bottom Navigation Bar

**5 abas** (ou as que existirem):
- Projetos (casa/home)
- Notificações
- Perfil
- [outras se houver]

**Visual:**
- Fundo branco (light) ou `#1C1C22` (dark) com blur backdrop
- Aba ativa: ícone + label na cor primária, fundo pill suave
- Aba inativa: ícone + label cinza médio
- Borda superior sutil ou sem borda (floating)

---

### TELA 8 — Perfil / Conta

**Estrutura:**
- Avatar grande (84px) + nome bold + email secundário
- Botão "Editar perfil" outline
- Lista de opções em cards: Notificações, Idioma, Sobre, Sair
- Cada opção: ícone colorido em container + label + chevron

---

## Design System (componentes a criar)

### Botão Primário (OxButton)
- Height: 54px
- Padding horizontal: 24px
- Radius: 16px
- Fundo: gradiente horizontal (primária clara → primária escura)
- Sombra: glow colorido `0px 6px 20px` cor primária com 25% opacity
- Texto: Inter/Geist 600, 15px, branco
- Estado desabilitado: opacity 45%
- Com ícone: ícone 18px à esquerda, gap 8px

### Botão Secundário
- Mesmas dimensões
- Fundo transparente + borda 1.5px cor primária
- Texto cor primária

### Botão Danger
- Borda 1.5px vermelho
- Texto vermelho

### Input
- Height: 56px
- Radius: 14px
- Fundo: surface elevado
- Borda: 1px cinza claro (default), 1.5px primária (focused), 1px vermelho (error)
- Prefixo: ícone 18px cinza médio

### Badge / Chip de Status
- Pill shape (radius 100px)
- Padding: 4px 10px
- Texto 12px, peso 600
- Cores semânticas por status

### Section Card
- Radius: 20px
- Padding: 20px
- Fundo surface
- Borda 1px divider
- Sombra: `0 4px 12px` sombra cardShadow (5% opacity)
- Header: ícone 14px + label uppercase 11px, weight 700, letter-spacing 1.2px

---

## Especificações Técnicas

- **Viewport:** 390×844px (iPhone 14 Pro como referência)
- **Safe areas:** 44px top (status bar) + 34px bottom (home indicator)
- **Grid:** 24px de padding horizontal, 12–16px de gap vertical entre elementos
- **Densidade:** 1 projeto por card (não usar grid 2 colunas — espaço para detalhes)
- **Modo:** Criar em **Light Mode** primeiro; entregar variáveis para Dark Mode

---

## Entregáveis Esperados

1. **8 telas completas** em artboards 390×844px
2. **Design System** com todos os componentes listados acima (Auto Layout)
3. **Estilos vinculados:** Color Styles + Text Styles organizados por categoria
4. **Variants dos componentes:** estados (default, hover, focused, disabled, loading)
5. **Prototype:** fluxo Onboarding → Login → Home → Detalhe do Projeto
