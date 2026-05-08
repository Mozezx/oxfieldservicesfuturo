# Plano de Redesign Completo — ox-app-worker
> Inspiração: CompanyCam · Backend: ox-backend existente · Estado: Flutter Riverpod + GoRouter

---

## Visão Geral

Redesign completo da UI/UX do app worker para uma experiência **camera-first** e **field-first**, inspirada no CompanyCam. O app deve ser rápido, visual e focado no trabalho em campo — captura de fotos, execução de fases e comunicação com o cliente.

### Princípios de Design

| Princípio | Descrição |
|-----------|-----------|
| **Camera-first** | Capturar evidência deve ter 1 toque |
| **Visual** | Projetos e fases com thumbnails de fotos |
| **Offline-ready** | Tudo que for possível funciona sem internet |
| **Informação contextual** | O worker vê só o que precisa agora |

---

## Sistema de Design

### Paleta de Cores

```dart
// Primária — laranja vibrante (igual CompanyCam)
primary:       #FF6B35   // Botões, FAB, badges ativos
primaryDark:   #E55A25   // Estados pressed

// Neutros
background:    #FFFFFF   // Fundo principal
surface:       #F4F4F5   // Cards, inputs
surfaceAlt:    #E4E4E7   // Divisores, hover

// Texto
textPrimary:   #18181B   // Títulos
textSecondary: #71717A   // Labels, metadados
textTertiary:  #A1A1AA   // Placeholders

// Semânticas
success:       #22C55E   // Fase concluída, pago
warning:       #F59E0B   // Pendente, atenção
error:         #EF4444   // Problema, overdue
info:          #3B82F6   // Info, sync
```

### Tipografia

```dart
// Font: Inter (Google Fonts)
displayLarge:  Inter 28sp, Bold    // "Welcome, Moisés"
headlineLarge: Inter 22sp, SemiBold  // Título de seção
titleLarge:    Inter 18sp, SemiBold  // Card título
titleMedium:   Inter 16sp, Medium    // Subtítulo
bodyLarge:     Inter 15sp, Regular   // Corpo principal
bodyMedium:    Inter 14sp, Regular   // Corpo secundário
labelLarge:    Inter 14sp, Medium    // Botões, chips
labelSmall:    Inter 11sp, Medium    // Badges, metadados
```

### Componentes Base

```
OxCard          — Card branco, shadow leve, borderRadius 12
OxChip          — Filter chip com estado selecionado
OxStatusBadge   — Badge colorida (ASSIGNED TO YOU, etc.)
OxAvatar        — Avatar circular com fallback initials
OxBottomNav     — Bottom navigation com FAB central
OxPhotoGrid     — Grid de fotos 3 colunas com overlay
OxEmptyState    — Ilustração + CTA para listas vazias
OxLoadingShimmer — Skeleton loader para conteúdo
OxSnackBar      — Feedback de ações (sucesso/erro)
```

---

## Arquitetura de Navegação

```
GoRouter:
  /splash
  /onboarding
  /auth
    /login
    /register
    /forgot-password
  /home                       ← ShellRoute (bottom nav)
    /                         ← HomeTab
    /projects                 ← ProjectsTab
    /camera                   ← CameraTab (FAB abre CameraScreen)
    /notifications            ← NotificationsTab
    /profile                  ← ProfileTab
  /projects/:id               ← ProjectDetailScreen (full screen)
    /phases/:phaseId          ← PhaseExecutionScreen
    /evidence/:evidenceId     ← EvidenceDetailScreen
  /tools                      ← ToolsScreen
  /payments                   ← PaymentsScreen
```

### Bottom Navigation Bar

```
[ Home ] [ Projetos ] [  📷  ] [ Notif ] [ Perfil ]
                       (FAB laranja grande)
```

---

## Telas — Especificações Detalhadas

---

### 1. SplashScreen ✅

- Logo centralizado em fundo laranja (#FF6B35)
- Animação de fade-in + scale
- Auto-navega: `auth` se não logado, `home` se logado
- Duração: 1.5s

**API:** nenhuma (apenas verifica token local)

---

### 2. Onboarding (3 slides)

**Slide 1 — Campo em foco**
- Ícone: câmera grande
- Título: "Capture o seu trabalho"
- Subtítulo: "Fotos e vídeos organizados por projeto e fase"

**Slide 2 — Transparência**
- Ícone: checklist
- Título: "Trabalhe com clareza"
- Subtítulo: "Veja cada etapa, assine contratos e receba no app"

**Slide 3 — Pagamentos**
- Ícone: carteira
- Título: "Receba pelo que fez"
- Subtítulo: "Pagamentos via Stripe direto na sua conta"

Botão: "Começar" → `/auth/login`

---

### 3. LoginScreen

**Layout:**
```
[Logo OX pequeno]

"Bem-vindo de volta"
"Entre para continuar"

[Campo Email]
[Campo Senha] [👁]

[Botão: Entrar] ← primary laranja, 100% width

[Esqueceu a senha?]

─── ou ───

[Botão: Entrar com Google] ← outlined

"Não tem conta? Cadastre-se"
```

**API:**
- Supabase Auth: `signInWithPassword`
- POST `/auth/sync` — sincroniza perfil após login

---

### 4. RegisterScreen

```
"Crie sua conta"

[Nome completo]
[Email]
[Senha]
[Confirmar senha]

[Botão: Criar conta]

"Já tem conta? Entrar"
```

**API:**
- Supabase Auth: `signUp`
- POST `/auth/sync`

---

### 5. HomeTab — Dashboard

Inspirado diretamente no screenshot do CompanyCam.

```
┌─────────────────────────────────────┐
│ [MT] ☰                      🔍 🔔│
├─────────────────────────────────────┤
│ Bom dia, Moisés 👋                  │
│                                     │
│ ┌──────────────┐ ┌──────────────┐   │
│ │  📁 Meus     │ │  🗺 Mapa de  │   │
│ │   Projetos   │ │  Projetos    │   │
│ └──────────────┘ └──────────────┘   │
├─────────────────────────────────────┤
│ Atividade Recente          Ver tudo │
│                                     │
│ [Feed de atividades]                │
│                                     │
├─────────────────────────────────────┤
│ Meu Trabalho               Ver tudo │
│                                     │
│ [Projects]  [Crews]                 │
│                                     │
│ ● Nearby  Recent  Starred  Company  │
│                                     │
│ ┌─────────────────────────────────┐ │
│ │ [foto]              ASSIGNED ▶  │ │
│ │ Nome do Projeto                 │ │
│ │ 389 Rua...                📷   │ │
│ └─────────────────────────────────┘ │
└─────────────────────────────────────┘
```

**Componentes:**
- `_WelcomeHeader` — avatar + nome + sino notificações
- `_QuickActionsRow` — "Meus Projetos" e "Mapa"
- `_ActivityFeed` — lista de atividades recentes
- `_WorkspaceSection` — tabs Projects/Crews + filter chips + lista de cards
- `ProjectCard` — thumbnail foto, nome, endereço, badge status

**Filter Chips:** Nearby | Recent | Starred | Company

**ProjectCard:**
```
┌────────────────────────────────┐
│ ★          [ASSIGNED TO YOU]   │
│                                │
│       [foto thumb]             │
│                                │
│ Nome do Projeto           📷   │
│ 389 R. Exemplo, SP             │
└────────────────────────────────┘
```

**API:**
- GET `/workers/me/assignments` — projetos atribuídos
- GET `/notifications?unread=true&limit=5` — badge notificações
- GET `/workers/me` — dados do worker

---

### 6. ProjectsTab — Lista de Projetos

```
┌─────────────────────────────────────┐
│ 🔍 Buscar projetos...               │
├─────────────────────────────────────┤
│ [Todos] [Ativos] [Concluídos]       │
├─────────────────────────────────────┤
│                                     │
│ [ProjectCard] × N                   │
│                                     │
│ (lista scrollável)                  │
└─────────────────────────────────────┘
```

**Modos de visualização:** Lista (padrão) | Grid (toggle no header)

**ProjectCard (modo lista):**
```
┌──┬─────────────────────────────┐
│  │ Nome do Projeto             │
│foto│ 📍 Endereço do local       │
│  │ 🔵 Em execução  3 fases     │
└──┴─────────────────────────────┘
```

**API:**
- GET `/workers/me/assignments?include=project`

---

### 7. ProjectDetailScreen

Tela full-screen ao tocar num projeto.

```
┌─────────────────────────────────────┐
│ ← [foto hero do projeto]            │
│                [ASSIGNED TO YOU]    │
├─────────────────────────────────────┤
│ Nome do Projeto                     │
│ 📍 Endereço completo                │
│                                     │
│ ┌───────┐ ┌──────┐ ┌───────────┐   │
│ │Fases  │ │Fotos │ │Documentos │   │
│ └───────┘ └──────┘ └───────────┘   │
├─────────────────────────────────────┤
│ TAB: Fases                          │
│                                     │
│ PhaseTimeline:                      │
│   ✅ Fase 1 — Inspeção inicial      │
│   🔵 Fase 2 — Demolição  ← ATIVA   │
│   ⏳ Fase 3 — Acabamento            │
│                                     │
├─────────────────────────────────────┤
│        [Iniciar / Continuar Fase]   │
└─────────────────────────────────────┘
```

**TAB Fotos:** Grid de todas as evidências do projeto
**TAB Documentos:** Lista de arquivos (blueprints, etc.)

**API:**
- GET `/projects/:id` — detalhes
- GET `/projects/:id/phases` — fases
- GET `/projects/:id/phases/:phaseId/evidence` — fotos
- GET `/projects/:id/documents` — documentos

---

### 8. PhaseExecutionScreen 

Tela principal de trabalho em campo.

```
┌─────────────────────────────────────┐
│ ← Fase 2: Demolição        ⋮ menu  │
│ 🔵 Em andamento                     │
├─────────────────────────────────────┤
│ Checklist                           │
│ ☑ Proteção da área                  │
│ ☐ Remoção de entulho                │
│ ☐ Inspeção final                    │
├─────────────────────────────────────┤
│ Evidências (12)                Ver  │
│ ┌──┬──┬──┬──┐                       │
│ │  │  │  │  │ ← grid 4 thumbs       │
│ └──┴──┴──┴──┘                       │
├─────────────────────────────────────┤
│ ┌──────────────────────────────────┐│
│ │         📷  Adicionar Foto       ││
│ └──────────────────────────────────┘│
│ ┌──────────────────────────────────┐│
│ │      ✅  Concluir Fase           ││
│ └──────────────────────────────────┘│
└─────────────────────────────────────┘
```

**Fluxo de captura:**
1. Worker toca "Adicionar Foto" → CameraScreen abre
2. Captura foto → preview rápido
3. Adiciona legenda (opcional, AI sugere)
4. Upload em background (ou outbox se offline)

**API:**
- GET `/phases/:id` — dados da fase
- PATCH `/phases/:id/status` — atualizar status
- POST `/phases/:id/evidence` — upload de evidência (multipart)
- GET `/phases/:id/evidence` — listar evidências

---

### 9. CameraScreen

Camera nativa full-screen, estilo CompanyCam.

```
┌─────────────────────────────────────┐
│                               ✕     │
│                                     │
│        [VIEWFINDER]                 │
│                                     │
│                                     │
│  [Flash] [Flip]              [Grid] │
│  ────────────────────────────────   │
│  [Galeria] [    ⬤    ] [Vídeo]     │
│              (botão)                │
└─────────────────────────────────────┘
```

- Botão de captura: 72px, branco com borda
- Ao capturar: preview rápido de 1.5s + botão "Usar" / "Tirar de novo"
- GPS capturado automaticamente junto com a foto
- Legenda gerada por IA (opcional, pode editar)
- Upload imediato ou vai para Outbox

---

### 10. EvidenceDetailScreen

Ao tocar numa foto.

```
┌─────────────────────────────────────┐
│ ← Nome da fase                ⋮     │
├─────────────────────────────────────┤
│                                     │
│         [FOTO FULLSCREEN]           │
│                                     │
│ 📍 -23.5505, -46.6333               │
│ 🕐 07/05/2026 às 14:32              │
├─────────────────────────────────────┤
│ Legenda                             │
│ "Demolição do drywall concluída"    │
├─────────────────────────────────────┤
│ Comentários (2)                     │
│                                     │
│ [Avatar] Carlos: "Ótimo, aprovado"  │
│ [Campo: adicionar comentário] 🎤    │
└─────────────────────────────────────┘
```

**API:**
- GET `/phase-evidence/:id`
- POST `/phase-evidence/:id/comments`
- DELETE `/phase-evidence/:id` (swipe para deletar)

---

### 11. NotificationsTab

```
┌─────────────────────────────────────┐
│ Notificações              Marcar lido│
├─────────────────────────────────────┤
│ HOJE                                │
│                                     │
│ 🟠 [ícone] Nova fase atribuída      │
│    Fase 3 — Projeto Alpha  14:20    │
│                                     │
│ ✅ [ícone] Evidência aprovada       │
│    Foto #12 aprovada       13:05    │
│                                     │
│ ONTEM                               │
│                                     │
│ 💰 [ícone] Pagamento recebido       │
│    R$ 1.200,00 depositado  09:00    │
└─────────────────────────────────────┘
```

**Tipos de notificação mapeados:**
- `phase_assigned` — Nova fase atribuída
- `evidence_comment_added` — Comentário em evidência
- `contract_available` — Contrato para assinar
- `payment_released` — Pagamento liberado
- `phase_evidence_uploaded` — Evidência aprovada

**API:**
- GET `/notifications?page=1&limit=20`
- PATCH `/notifications/read-all`
- POST `/notifications/:id/read`

---

### 12. ProfileTab

```
┌─────────────────────────────────────┐
│ [Avatar grande 80px]                │
│ Nome do Worker                      │
│ ⭐ 4.8  ·  127 projetos             │
├─────────────────────────────────────┤
│ HABILIDADES                         │
│ [chip] Elétrica  [chip] Hidráulica  │
│ [chip] Drywall                      │
├─────────────────────────────────────┤
│ CONTA                               │
│ 💳  Conta Bancária (Stripe)    →    │
│ 🔔  Notificações               →    │
│ 🌐  Idioma: Português          →    │
│ 📱  Versão: 2.0.0                   │
├─────────────────────────────────────┤
│ [Botão: Sair]                       │
└─────────────────────────────────────┘
```

**API:**
- GET `/workers/me`
- PATCH `/workers/me`
- GET `/stripe/connect/status`

---

### 13. PaymentsScreen

Acessível via menu no Profile ou link direto.

```
┌─────────────────────────────────────┐
│ ← Pagamentos                        │
├─────────────────────────────────────┤
│ ┌─────────────────────────────────┐ │
│ │ Saldo disponível                │ │
│ │ R$ 3.420,00              Sacar  │ │
│ └─────────────────────────────────┘ │
├─────────────────────────────────────┤
│ Histórico                           │
│                                     │
│ ✅ Projeto Alpha    R$ 1.200  Mai 5 │
│ ✅ Projeto Beta     R$   800  Abr 28│
│ ⏳ Projeto Gamma   R$ 1.400  Pend. │
└─────────────────────────────────────┘
```

**API:**
- GET `/payments/me`
- GET `/payments/me/balance` (Stripe)

---

### 14. ToolsScreen

```
┌─────────────────────────────────────┐
│ ← Ferramentas                       │
├─────────────────────────────────────┤
│ Minhas retiradas (2)                │
│ ┌──┬──────────────────────────────┐ │
│ │  │ Furadeira Bosch              │ │
│ │📷│ Retirada: 05/05 · Devolver  →│ │
│ └──┴──────────────────────────────┘ │
├─────────────────────────────────────┤
│ Catálogo                            │
│ [Todas] [Elétrico] [Manual]         │
│                                     │
│ [Grid de ferramentas]               │
└─────────────────────────────────────┘
```

**API:**
- GET `/tools/checkouts?myCheckouts=true`
- GET `/tools`
- POST `/tools/:id/checkout`
- POST `/tools/:id/return`

---

## Estrutura de Pastas Proposta

```
ox-app-worker/lib/
├── core/
│   ├── design/
│   │   ├── app_colors.dart
│   │   ├── app_typography.dart
│   │   ├── app_theme.dart
│   │   └── widgets/
│   │       ├── ox_card.dart
│   │       ├── ox_chip.dart
│   │       ├── ox_status_badge.dart
│   │       ├── ox_avatar.dart
│   │       ├── ox_bottom_nav.dart
│   │       ├── ox_photo_grid.dart
│   │       ├── ox_empty_state.dart
│   │       ├── ox_loading_shimmer.dart
│   │       └── ox_snackbar.dart
│   ├── api/
│   │   ├── api_client.dart       (existente — manter)
│   │   └── api_endpoints.dart    (existente — manter)
│   ├── auth/
│   ├── location/
│   ├── notifications/
│   ├── offline/
│   │   ├── local_db.dart
│   │   ├── outbox_tray.dart
│   │   └── evidence_sync.dart
│   └── router/
│       └── app_router.dart
│
└── features/
    ├── auth/
    │   ├── login_screen.dart
    │   ├── register_screen.dart
    │   └── forgot_password_screen.dart
    ├── home/
    │   ├── home_tab.dart
    │   ├── widgets/
    │   │   ├── welcome_header.dart
    │   │   ├── quick_actions_row.dart
    │   │   ├── activity_feed.dart
    │   │   ├── project_card.dart
    │   │   └── workspace_section.dart
    │   └── providers/
    │       └── home_provider.dart
    ├── projects/
    │   ├── projects_tab.dart
    │   ├── project_detail_screen.dart
    │   ├── widgets/
    │   │   ├── project_list_card.dart
    │   │   ├── project_hero_header.dart
    │   │   └── phase_timeline.dart
    │   └── providers/
    │       ├── projects_provider.dart
    │       └── project_detail_provider.dart
    ├── execution/
    │   ├── phase_execution_screen.dart
    │   ├── camera_screen.dart
    │   ├── evidence_detail_screen.dart
    │   ├── widgets/
    │   │   ├── phase_checklist.dart
    │   │   ├── evidence_grid.dart
    │   │   ├── evidence_upload_button.dart
    │   │   └── camera_viewfinder.dart
    │   └── providers/
    │       ├── phase_provider.dart
    │       ├── evidence_provider.dart
    │       └── camera_provider.dart
    ├── notifications/
    │   ├── notifications_tab.dart
    │   ├── widgets/
    │   │   └── notification_tile.dart
    │   └── providers/
    │       └── notifications_provider.dart
    ├── profile/
    │   ├── profile_tab.dart
    │   ├── payments_screen.dart
    │   └── providers/
    │       ├── profile_provider.dart
    │       └── payments_provider.dart
    └── tools/
        ├── tools_screen.dart
        ├── widgets/
        │   ├── checkout_card.dart
        │   └── tool_grid_item.dart
        └── providers/
            └── tools_provider.dart
```

---

## Fases de Implementação

### 1. Design System & Scaffold ✅
- [x] Setup do design system: `app_colors.dart` (paleta orange), `app_theme.dart`
- [x] Componentes base: `OxShimmerBox`, `OxEmptyState`, `OxLoadingShimmer` (existentes adaptados)
- [x] Bottom navigation shell com GoRouter (`StatefulShellRoute` 4 branches)
- [x] Rotas base definidas: /home, /projects, /notifications, /profile + detail routes

### 2. Auth & Splash ✅
- [x] `LoginScreen` — layout limpo branco com logo em círculo laranja
- [x] `AppGradients` atualizado para tema laranja
- [x] `RegisterScreen` — branco/laranja com logo, sem gradiente
- [x] `ForgotPasswordScreen` — branco/laranja, icon container primaryLight
- [x] `SplashScreen` — fundo laranja primário, logo + app name animados

### 3. Home Tab ✅
- [x] `HomeTab` completo com header (avatar + greeting), quick actions, activity feed
- [x] `ProjectCard` com gradient placeholder + thumbnail area + status badge
- [x] Filter chips: Recentes, Ativos, Favoritos
- [x] Workspace section com lista de projetos
- [x] Provider com dados reais da API (`activeJobsProvider`, `notificationsListProvider`)

### 4. Projects & Detail ✅
- [x] `ProjectsTab` com busca e filtros (Todos/Ativos/Concluídos)
- [x] `ProjectListCard` com barra de progresso + status badge
- [x] `ProjectDetailScreen` com tabs Fases/Fotos/Docs — job_detail_screen.dart reescrito com NestedScrollView + TabBar
- [x] `PhaseTimeline` visual — `_PhaseTimelineCard` com linha vertical + dots coloridos por status
- [x] Navegação para execução de fase (via `/jobs/:id` existente)

### 5. Execução & Camera ✅
- [x] `PhaseExecutionScreen` — header card colorido por status, grid taller, CTA laranja
- [x] Upload de evidência com GPS — já existia; preservado no redesign
- [x] Modo offline: Outbox tray — já existia; preservado no redesign
- [x] `CameraScreen` — full-screen escura, modos Foto/Vídeo, captura via `image_picker`
- [x] Preview pós-captura — foto full-screen, GPS indicator, badge "Legenda IA após envio", botão "Adicionar à Fase Ativa" (detecta fase `in_progress` automaticamente)

### 6. Notificações & Perfil ✅
- [x] `NotificationsScreen` — agrupamento por data (Hoje/Ontem/data), ícone colorido por tipo
- [x] `ProfileTab` — skills, stripe, idioma já implementados; chips corrigidos
- [x] `PaymentsScreen` — card total com gradiente laranja + ícone; layout polido
- [x] `ToolsScreen` — OxAppBar com TabBar, LucideIcons.wrench, cores consistentes
- [x] `OxAppBar` — adicionado parâmetro `bottom: PreferredSizeWidget?` reutilizável

### 7. Polimento & Testes ⚠️ (parcial)
- [x] Animações de transição — `_slidePage` no GoRouter (fade+slide 280ms) para `/jobs`, `/execution`, `/payments`, `/tools`
- [x] Skeleton loaders — `OxListTileSkeleton`, `OxToolCardSkeleton`, `_JobDetailSkeleton`; usados em notifications, tools, job_detail
- [x] Empty states — `ToolsScreen` com `OxEmptyState` + ícone wrench; strings `toolsEmptySubtitle` adicionadas (pt/en/es)
- [x] `OxAppBar.bottom` — parâmetro adicionado, `preferredSize` ajustado dinamicamente
- [ ] Testes de fluxo offline
- [ ] Ajustes de performance (lazy loading, image caching)

---

## Dependências a Adicionar/Atualizar

```yaml
# pubspec.yaml — adições
dependencies:
  # Design
  google_fonts: ^6.1.0          # Fonte Inter
  shimmer: ^3.0.0               # Skeleton loaders
  cached_network_image: ^3.3.1  # Cache de imagens
  
  # Camera & Media
  camera: ^0.11.0               # Camera nativa (substituir image_picker na captura)
  
  # UX
  flutter_animate: ^4.5.0       # Animações declarativas
  
  # Já existentes — manter
  flutter_riverpod: ^2.5.0
  go_router: ^13.2.0
  dio: ^5.4.0
  supabase_flutter: ^2.3.0
  image_picker: ^1.0.7
  geolocator: ^12.0.0
  sqflite: ^2.3.0
```

---

## Mapeamento API → Tela

| Tela | Endpoint(s) |
|------|------------|
| HomeTab | GET `/workers/me/assignments`, GET `/notifications` |
| ProjectsTab | GET `/workers/me/assignments?include=project` |
| ProjectDetail | GET `/projects/:id`, GET `/projects/:id/phases`, GET `/projects/:id/documents` |
| PhaseExecution | GET `/phases/:id`, PATCH `/phases/:id/status`, POST `/phases/:id/evidence` |
| EvidenceDetail | GET `/phase-evidence/:id`, POST `/phase-evidence/:id/comments` |
| NotificationsTab | GET `/notifications`, PATCH `/notifications/read-all` |
| ProfileTab | GET `/workers/me`, PATCH `/workers/me` |
| PaymentsScreen | GET `/payments/me` |
| ToolsScreen | GET `/tools`, GET `/tools/checkouts`, POST `/tools/:id/checkout` |

---

## Referências Visuais

**CompanyCam:** https://companycam.com
- Header com avatar + notificações
- Quick action cards horizontais
- Project cards com foto + badge de status
- Bottom nav com camera FAB central
- Filter chips no topo de listas
- Feed de atividade na home

---

*Plano criado em 07/05/2026 | ox-app-worker redesign v2.0*
