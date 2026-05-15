# Plano de Redesign — OX Worker App
> Baseado no protótipo Figma Make: https://www.figma.com/make/LItQdcg7gCKnt8Q1Wf3fM1
> Data: 2026-05-15

---

## Visão Geral

Migrar o visual do worker app para o novo design (teal moderno, temas claro/escuro, barra flutuante estilo cliente) **sem alterar lógica de negócio, providers, rotas ou integrações Supabase**. Apenas camada de apresentação (widgets, cores, layouts).

**Princípio:** cada fase termina com o app compilável e funcional.

---

## Fase 1 — Sistema de Cores e Temas

**Ficheiros afetados:**
- `lib/core/theme/app_colors.dart`
- `lib/core/theme/app_theme.dart` (criar/actualizar)

### 1.1 — Novos tokens de cor

Substituir as cores actuais por duas paletas (light/dark) que espelham o design:

| Token | Light | Dark |
|---|---|---|
| `surface1` (scaffold) | `#F5F7FA` | `#0A0F1E` |
| `surface2` (card) | `#FFFFFF` | `#111827` |
| `surface3` (subtle) | `#EEF2F6` | `#1A2235` |
| `textStrong` | `#111827` | `#F3F4F6` |
| `textMuted` | `#6B7280` | `#9CA3AF` |
| `divider` | `rgba(17,24,39,0.06)` | `rgba(255,255,255,0.06)` |
| `navBg` | `rgba(255,255,255,0.78)` | `rgba(26,34,53,0.72)` |
| `navMuted` | `#9CA3AF` | `#6B7280` |
| `primary` (teal) | `#14B8C8` | `#14B8C8` |
| `primaryDark` | `#0B5C6B` | `#0B5C6B` |
| `success` | `#22C55E` | `#22C55E` |
| `warning` | `#F59E0B` | `#F59E0B` |
| `error` | `#EF4444` | `#EF4444` |
| `info` | `#3B82F6` | `#3B82F6` |

### 1.2 — ThemeMode via Riverpod

- Criar `lib/core/theme/theme_provider.dart` com `StateProvider<ThemeMode>`
- Persistir escolha em `SharedPreferences` (key: `theme_mode`)
- Expor via `ref.watch(themeModeProvider)` no `app.dart`

**Preservar:** nada de lógica a alterar, só adicionar provider de estado.

---

## Fase 2 — Barra de Navegação Flutuante

**Ficheiro afetado:** `lib/core/router/main_shell.dart`

### Comportamento actual (a preservar)
- 5 destinos: Home, Projects, Camera (FAB), Tools, Profile
- `StatefulShellRoute` do GoRouter — não tocar nas rotas

### Novo layout visual

```
         [Camera FAB pulsante]
 ┌──────────────────────────────────┐
 │  🏠 Home   📁 Projetos  ─  🔧 Ferram.  👤 Perfil  │
 └──────────────────────────────────┘
   pill flutuante, blur, sombra, bordas 32px
```

**Detalhes de implementação:**

```dart
// Substituir BottomNavigationBar por Stack com:
Stack(
  children: [
    // Conteúdo da tab
    child,
    // FAB câmara (centro, acima da nav)
    Positioned(
      bottom: 80,   // acima da nav bar
      child: _CameraFab(),  // teal #14B8C8 + anel pulsante
    ),
    // Barra flutuante
    Positioned(
      bottom: 24,
      left: 24,
      right: 24,
      child: _FloatingNavBar(),
    ),
  ],
)
```

**`_FloatingNavBar` specs:**
- `ClipRRect` com `BorderRadius.circular(32)`
- `BackdropFilter(filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16))`
- Background: `navBg` (com opacidade)
- `BoxDecoration` border: `Border.all(color: Colors.white.withOpacity(0.1))`
- Sombra: `BoxShadow(color: Color(0x59000000), blurRadius: 32, offset: Offset(0, 12))`
- 4 itens (Home, Projects, Tools, Profile) + espaço central para FAB
- Item activo: pill `#14B8C81F` + ícone + label em teal `#14B8C8`
- Item inactivo: só ícone em `navMuted`, sem label
- Animação: `AnimatedContainer` 200ms `easeOutCubic`

**`_CameraFab` specs:**
- Círculo 56×56px, background `#14B8C8`
- Ícone `LucideIcons.camera` branco
- Anel pulsante: `AnimationController(vsync, duration: 2s)` → `ScaleTransition` + `FadeTransition`
- Border: 4px `surface1` (para "flutuar" sobre a barra)

---

## Fase 3 — HomeScreen

**Ficheiro:** `lib/features/home/home_tab.dart`

### Preservar (lógica)
- `ref.watch(activeJobProvider)` — job activo real
- `ref.watch(recentActivityProvider)` — actividade real
- `ref.watch(teamProvider)` — equipa real
- Navegação para `JobsDashboardScreen`, `NotificationsScreen`, `WorkerProjectsMapScreen`

### Alterar (visual)

**Header:**
```dart
Row(
  mainAxisAlignment: MainAxisAlignment.spaceBetween,
  children: [
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(formattedDate, style: TextStyle(fontSize: 13, color: textMuted)),
        Text('Bom dia, $firstName', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
      ],
    ),
    // Bell com badge vermelho circular
    _NotificationBell(count: unreadCount, onTap: () => context.push('/notifications')),
  ],
)
```

**Active Job Card** (substituir card actual):
```dart
Container(
  decoration: BoxDecoration(
    gradient: LinearGradient(
      colors: [Color(0xFF0B5C6B), Color(0xFF14B8C8)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    borderRadius: BorderRadius.circular(16),
  ),
  child: Column(
    children: [
      // status chip "EM ANDAMENTO"
      // project name + phase info
      // progress bar branca
      // botão "Continuar" branco com texto teal
    ],
  ),
)
```

**Quick Actions** (4 botões em grid 2×2 ou row):
- Ícone: `LucideIcons.camera`, `LucideIcons.wrench`, `LucideIcons.map`, `LucideIcons.refreshCw`
- Background ícone: `#14B8C81A` (teal 10%)
- Card: `surface2`, `BorderRadius.circular(16)`

**Actividade Recente:**
- Lista com `Divider` entre items
- Ícone circular colorido + texto + tempo relativo
- Manter dados reais do provider

**Equipa activa:**
- Avatares em stack sobrepostos (offset -10px por avatar)
- Cores por inicial do nome

---

## Fase 4 — ProjectsScreen

**Ficheiro:** `lib/features/projects/projects_tab.dart`

### Preservar
- `ref.watch(workerProjectsProvider)` — lista real
- Filtros existentes (All/Active/Completed) — só redesenhar chips
- Navegação para `ProjectOverviewScreen`

### Alterar (visual)

**Search bar:**
```dart
Row(
  children: [
    Expanded(
      child: Container(
        decoration: BoxDecoration(color: surface2, borderRadius: BorderRadius.circular(12)),
        child: TextField(/* Search icon + placeholder */),
      ),
    ),
    SizedBox(width: 8),
    // Botão filtro quadrado teal
    Container(color: Color(0xFF14B8C8), child: Icon(LucideIcons.slidersHorizontal, color: Colors.white)),
  ],
)
```

**Segmented filter:**
- Container pill com background `surface2`
- Tab activa: background `#14B8C8`, texto branco
- Tab inactiva: texto `textMuted`

**Project Card:**
```dart
Container(
  decoration: BoxDecoration(
    color: surface2,
    borderRadius: BorderRadius.circular(16),
    border: Border(left: BorderSide(color: statusColor, width: 4)),
  ),
  child: Column(
    children: [
      // Nome + cliente + status chip
      // Progress bar teal
      // Date range
    ],
  ),
)
```
- Status chip: `background: statusColor.withOpacity(0.15)`, `color: statusColor`, pill shape

**Empty state:**
- Ícone `LucideIcons.folderKanban` em circle `surface2`
- Texto muted

---

## Fase 5 — ProjectDetailScreen / PhaseExecutionScreen

**Ficheiros:**
- `lib/features/projects/project_overview_screen.dart`
- `lib/features/execution/phase_execution_screen.dart`

### Preservar
- `ref.watch(projectProvider(projectId))` — dados reais do projeto
- `ref.watch(phasesProvider(projectId))` — fases reais
- `ref.watch(checklistProvider(phaseId))` — checklist real (5 itens)
- `onSubmitPhase()` — lógica de submissão
- Upload de evidências

### Alterar (visual)

**Header com imagem:**
```dart
Stack(
  children: [
    // Imagem de capa (se existir), senão gradient teal
    Container(height: 176, /* image or gradient */),
    // Overlay escuro
    Container(decoration: BoxDecoration(gradient: LinearGradient(/* dark overlay */))),
    // Botão back frosted
    Positioned(top: 48, left: 16, child: _FrostedBackButton()),
    // Nome projeto + cliente
    Positioned(bottom: 16, left: 20, right: 20, child: /* project title */),
  ],
)
```

**Phase Timeline:**
- `SingleChildScrollView(scrollDirection: Axis.horizontal)`
- Chips: activa = teal sólido, concluída = verde 15% + texto verde + "✓", futura = `surface2`

**Checklist Card:**
- Container `surface2`, `BorderRadius.circular(16)`
- Cada item: botão full-width, circle animado (verde quando checked), texto com strikethrough
- Usar `AnimatedContainer` para transição de cor do circle
- Preservar `checklistProvider` para persistência

**Botões acção:**
- "Capturar": `surface3` + texto `textStrong`
- "Enviar Fase": `#14B8C8` + texto branco

**Galeria de evidências:**
- `SizedBox(height: 160)` + `ListView.builder(scrollDirection: Axis.horizontal)`
- Cada item: `BorderRadius.circular(16)` + gradient overlay + timestamp

---

## Fase 6 — CameraScreen

**Ficheiro:** `lib/features/camera/camera_screen.dart`

### Preservar
- `CameraController` — câmara nativa real
- Captura de foto/vídeo
- Geolocalização automática
- Upload para Supabase Storage
- Selecção de projecto

### Alterar (visual)

**Top bar:**
- Botão back frosted glass circular
- Chip central com nome do projecto seleccionado (fundo `rgba(255,255,255,0.18)`)

**Reticle overlay:**
- `CustomPaint` ou `Container` com `Border` `rgba(255,255,255,0.3)`, `BorderRadius.circular(16)`

**Bottom tray (antes de capturar):**
- `ClipRRect` + `BackdropFilter` blur → fundo `rgba(20,20,30,0.65)`
- `BorderRadius.circular(24)` no topo
- Flash + Capture (círculo branco grande) + Flip/Video
- Animação entrada: slide from bottom

**Post-capture sheet:**
- Bottom sheet que sobe: `DraggableScrollableSheet` ou `showModalBottomSheet`
- Campos: legenda (TextField), projecto (dropdown existente), localização (auto-filled)
- Botões: "Repetir" (ghost) + "Enviar" (teal)

---

## Fase 7 — ToolsScreen

**Ficheiro:** `lib/features/tools/tools_screen.dart`

### Preservar
- `ref.watch(toolsProvider)` — inventário real
- `onCheckout(toolId)` / `onReturn(toolId)` — lógica real
- `ref.watch(myToolsProvider)` — ferramentas actuais do worker

### Alterar (visual)

**Category chips:**
- `SingleChildScrollView(scrollDirection: Axis.horizontal)`
- Chip activo: teal sólido; inactivo: `surface2`

**"As Minhas" section:**
- `SizedBox(height: 180)` + `ListView.builder(scrollDirection: Axis.horizontal)`
- Card 176px wide: ícone grande em circle colorido + nome + categoria + botão "Devolver" teal outline

**Inventário list:**
- `Container(color: surface2, borderRadius: BorderRadius.circular(16))`
- `Divider` entre items (cor `divider`)
- Cada row: ícone em `surface3`, nome + status chip, botão acção condicional
- Status chip: `color.withOpacity(0.15)` background

---

## Fase 8 — ProfileScreen

**Ficheiro:** `lib/features/profile/worker_profile_screen.dart`

### Preservar
- `ref.watch(workerProfileProvider)` — dados reais
- `ref.watch(paymentsProvider)` — ganhos reais
- Navegação para `PaymentsHistoryScreen`
- Upload de avatar (Supabase Storage)
- Stripe Connect

### Alterar (visual)

**Header avatar:**
```dart
Stack(
  children: [
    // Circular gradient avatar (ou foto real se existir)
    Container(
      width: 96, height: 96,
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [Color(0xFF0B5C6B), Color(0xFF14B8C8)]),
        shape: BoxShape.circle,
      ),
      child: /* iniciais ou foto */,
    ),
    // Online indicator (verde)
    Positioned(bottom: 0, right: 0, child: _OnlineIndicator()),
  ],
)
```

**Stats row:**
- 3 cards `surface2`, `BorderRadius.circular(16)`
- Número grande (700) + label small muted
- Dados reais: jobs, ganhos mês, horas

**Sections list:**
- Cada item: card `surface2` + ícone em circle `#14B8C81A` + label + chevron
- **Theme toggle inline** — substituir navegação para settings de tema por `Switch` inline usando `themeModeProvider` (Fase 1)
- Sign Out: fundo `#EF44441A`, ícone e texto `#EF4444`

---

## Fase 9 — NotificationsScreen

**Ficheiro:** `lib/features/notifications/notifications_screen.dart`

### Preservar
- `ref.watch(notificationsProvider)` — dados reais
- `onMarkRead(id)`, `onMarkAllRead()`

### Alterar (visual)
- Header com back button + título "Notificações"
- Lista: cada item com ícone circular colorido por tipo, texto + tempo relativo
- Unread: background `surface2`, read: `surface1`
- Botão "Marcar tudo como lido" em texto teal no topo

---

## Ficheiros a NÃO tocar

| Categoria | Ficheiros |
|---|---|
| Rotas | `app_router.dart` |
| Providers | Todos os `*_provider.dart` |
| Repositórios | `*_repository.dart`, `*_service.dart` |
| Modelos | `*_model.dart` |
| Autenticação | `auth_*`, `supabase_*` |
| Localização | `worker_location_tracker.dart` |
| Câmara nativa | Lógica `CameraController` em `camera_screen.dart` |
| Outbox/Sync | `outbox_tray_screen.dart` |
| Onboarding | `onboarding_screen.dart` |

---

## Ordem de Implementação

```
Fase 1 → Fase 2 → Fase 3 → Fase 4 → Fase 5 → Fase 6 → Fase 7 → Fase 8 → Fase 9
  (cores)  (nav)   (home)  (proj)  (detail) (camera) (tools) (perfil) (notif)
```

Cada fase deve terminar com `flutter analyze` sem erros e app a correr no emulador.

---

## Componentes Partilhados a Criar

Criar em `lib/core/widgets/`:

| Widget | Descrição |
|---|---|
| `ox_status_chip.dart` | Chip pill colorido (background 15% opacidade + texto) |
| `ox_progress_bar.dart` | Barra de progresso teal arredondada com percentagem |
| `ox_frosted_button.dart` | Botão circular com backdrop blur (para back buttons) |
| `ox_section_header.dart` | Row com título + botão "Ver tudo" teal |
| `ox_avatar_stack.dart` | Stack de avatares sobrepostos (equipa) |
| `ox_card.dart` | Container `surface2` com `BorderRadius.circular(16)` |

---

## Referência de Cores no Código

```dart
// Em app_colors.dart (novo)
class AppColors {
  // Light
  static const surface1Light = Color(0xFFF5F7FA);
  static const surface2Light = Color(0xFFFFFFFF);
  static const surface3Light = Color(0xFFEEF2F6);
  static const textStrongLight = Color(0xFF111827);
  static const textMutedLight = Color(0xFF6B7280);

  // Dark
  static const surface1Dark = Color(0xFF0A0F1E);
  static const surface2Dark = Color(0xFF111827);
  static const surface3Dark = Color(0xFF1A2235);
  static const textStrongDark = Color(0xFFF3F4F6);
  static const textMutedDark = Color(0xFF9CA3AF);

  // Invariantes
  static const primary = Color(0xFF14B8C8);
  static const primaryDark = Color(0xFF0B5C6B);
  static const success = Color(0xFF22C55E);
  static const warning = Color(0xFFF59E0B);
  static const error = Color(0xFFEF4444);
  static const info = Color(0xFF3B82F6);
}
```

---

## Dependências Flutter a Adicionar (se não existirem)

```yaml
# pubspec.yaml
dependencies:
  shared_preferences: ^2.2.0   # persistência do tema
```

> `lucide_flutter` já está presente no projecto.
> `flutter_riverpod` já está presente.
