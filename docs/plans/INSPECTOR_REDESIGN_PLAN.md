# Plano de Redesign do App Inspector

> **Objetivo:** Trazer o app `ox-app-inspector` ao mesmo nível visual e funcional dos apps cliente e worker — tema claro/escuro persistente, traduções em 4 idiomas, barra de navegação glassmorphic flutuante, tela de fases em execução com localização, e mensagens de erro agradáveis.

---

## Sumário de Milestones

| # | Milestone | Status |
|---|-----------|--------|
| M1 | Sistema de Tema (Dark / Light + Persistência) | ✅ |
| M2 | Localização e Traduções (4 idiomas) | ✅ |
| M3 | Barra de Navegação Glassmorphic Flutuante | ✅ |
| M4 | Tela de Fases em Execução com Localização | ✅ |
| M5 | Mensagens de Erro Agradáveis (widgets globais) | ✅ |

---

## M1 — Sistema de Tema (Dark / Light + Persistência)

### Problema atual
O inspector usa apenas tema claro com `AppColors` estático (sem `ThemeExtension`).
Ícones e textos ficam fundidos no dark mode porque não há tokens adaptativos por tema.

### Referência
Worker implementa corretamente em:
- `ox-app-worker/lib/core/theme/app_theme_colors.dart` — `AppThemeColors` ThemeExtension com 9 tokens
- `ox-app-worker/lib/core/theme/theme_provider.dart` — `ThemeModeNotifier` com persistência via `SharedPreferences`

### Arquivos a criar

**`ox-app-inspector/lib/core/theme/app_theme_colors.dart`**
```dart
// Copiar exatamente de ox-app-worker/lib/core/theme/app_theme_colors.dart
// Mantém os mesmos 9 tokens: scaffold, surface, surface2, surface3,
// textStrong, textMuted, divider, navBg, navMuted
// Extensão: BuildContext.ox → AppThemeColors
```

**`ox-app-inspector/lib/core/theme/theme_provider.dart`**
```dart
// Copiar de ox-app-worker/lib/core/theme/theme_provider.dart
// Trocar chave SharedPreferences: 'ox_worker_theme_mode' → 'ox_inspector_theme_mode'
// Exporta: themeModeProvider (StateNotifierProvider<ThemeModeNotifier, ThemeMode>)
```

### Arquivos a modificar

**`ox-app-inspector/lib/core/theme/app_theme.dart`**
- Adicionar método estático `dark` (além de `light`)
- Usar `Material3: true`
- Registrar `AppThemeColors.light` e `AppThemeColors.dark` como `extensions` do ThemeData
- Garantir que `ColorScheme` tenha `onSurface`, `onPrimary`, `onBackground` corretos nos dois temas — isso previne fusão de ícones/textos

Estrutura esperada:
```dart
class AppTheme {
  static ThemeData get light => _build(AppThemeColors.light, Brightness.light);
  static ThemeData get dark  => _build(AppThemeColors.dark,  Brightness.dark);

  static ThemeData _build(AppThemeColors c, Brightness brightness) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: brightness,
      surface: c.surface,
    ).copyWith(onSurface: c.textStrong);

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: c.scaffold,
      extensions: [c],
      // AppBarTheme, CardTheme, InputDecorationTheme, etc.
    );
  }
}
```

**`ox-app-inspector/lib/app.dart`**
- Consumir `themeModeProvider` via `ref.watch`
- Passar `theme: AppTheme.light`, `darkTheme: AppTheme.dark`, `themeMode: themeMode` ao `MaterialApp.router`

**Tela de Perfil (`inspector_profile_screen.dart`)**
- Adicionar toggle de tema (ícone sol/lua ou Switch) que chama `ref.read(themeModeProvider.notifier).toggle()`

### Critérios de conclusão
- [ ] Toggle funcional e persistente entre sessões
- [ ] Nenhum texto branco em fundo branco (light) nem texto preto em fundo preto (dark)
- [ ] Todos os ícones visíveis nos dois temas
- [ ] `context.ox.textStrong`, `context.ox.surface`, etc. acessíveis em qualquer widget

---

## M2 — Localização e Traduções (4 idiomas)

### Problema atual
O inspector tem `locale: const Locale('pt')` hardcoded. Strings da UI estão em português fixo no código.
A infraestrutura (`flutter_localizations`, `intl`) está no `pubspec.yaml` mas nunca foi configurada.

### Referência
- `ox-app-worker/lib/l10n/` — gerado pelo Flutter (`flutter gen-l10n`)
- `ox-app-worker/lib/core/l10n/locale_provider.dart` — `LocaleNotifier` com persistência e sync de backend
- `ox-app-worker/lib/core/l10n/language_selector_widget.dart` — sheet de seleção de idioma

### Idiomas suportados
`pt` (Português), `en` (English), `es` (Español), `nl` (Nederlands)

### Passo a passo

#### 2.1 — Criar arquivos `.arb`

Criar pasta `ox-app-inspector/lib/l10n/` e os 4 arquivos `.arb`:

**`app_pt.arb`** (base, todas as chaves)
```json
{
  "@@locale": "pt",
  "appTitle": "OX Inspetor",
  "navHome": "Início",
  "navMap": "Mapa",
  "navReviews": "Revisões",
  "navNotifications": "Notif.",
  "navProfile": "Perfil",
  "navActivePhases": "Em Execução",
  "languageSelectorTitle": "Idioma",
  "themeToggleLight": "Tema Claro",
  "themeToggleDark": "Tema Escuro",
  "loginTitle": "Entrar",
  "loginEmailLabel": "E-mail",
  "loginPasswordLabel": "Senha",
  "loginButton": "Entrar",
  "logoutButton": "Sair",
  "errorGeneric": "Algo deu errado. Tente novamente.",
  "errorNoInternet": "Sem conexão com a internet.",
  "errorNotFound": "Não encontrado.",
  "errorUnauthorized": "Acesso negado.",
  "errorServerError": "Erro no servidor. Tente mais tarde.",
  "emptyStateNoReviews": "Nenhuma revisão pendente.",
  "emptyStateNoNotifications": "Nenhuma notificação.",
  "emptyStateNoActivePhases": "Nenhuma fase em execução no momento.",
  "emptyStateNoMapData": "Sem dados de localização disponíveis.",
  "phaseStatusInProgress": "Em andamento",
  "phaseStatusCompleted": "Concluída",
  "phaseStatusPending": "Pendente",
  "activePhasesSectionTitle": "Fases em Execução",
  "activePhasesMapTitle": "Localização das Fases",
  "reviewScreenTitle": "Revisão de Fase",
  "profileScreenTitle": "Perfil",
  "notificationsScreenTitle": "Notificações"
}
```

**`app_en.arb`**, **`app_es.arb`**, **`app_nl.arb`** — mesmo conjunto de chaves traduzidas.

#### 2.2 — Configurar `l10n.yaml`

Criar `ox-app-inspector/l10n.yaml`:
```yaml
arb-dir: lib/l10n
template-arb-file: app_pt.arb
output-localization-file: app_localizations.dart
output-class: AppLocalizations
output-dir: lib/l10n
nullable-getter: false
```

Rodar: `flutter gen-l10n` dentro de `ox-app-inspector/`

#### 2.3 — Criar `locale_provider.dart`

Criar `ox-app-inspector/lib/core/l10n/locale_provider.dart`:
- Copiar de `ox-app-worker/lib/core/l10n/locale_provider.dart`
- Trocar chave SharedPreferences: `'ox_locale'` → `'ox_inspector_locale'`
- `supportedLocales`: `[pt, en, es, nl]`

#### 2.4 — Criar `language_selector_widget.dart`

Criar `ox-app-inspector/lib/core/l10n/language_selector_widget.dart`:
- Copiar de `ox-app-worker/lib/core/l10n/language_selector_widget.dart` inteiramente
- Usa `context.ox` para cores (disponível após M1)

#### 2.5 — Atualizar `app.dart`

```dart
// Adicionar ao MaterialApp.router:
locale: ref.watch(localeProvider),
localizationsDelegates: AppLocalizations.localizationsDelegates,
supportedLocales: AppLocalizations.supportedLocales,
```

#### 2.6 — Substituir strings hardcoded

Percorrer todos os arquivos em `ox-app-inspector/lib/` e substituir:
- Strings da nav bar em `main_shell.dart`
- Labels de telas (`AppBar.title`)
- Mensagens de erro e estado vazio

### Critérios de conclusão
- [ ] `flutter gen-l10n` gera sem erros
- [ ] App troca idioma em tempo real sem reiniciar
- [ ] Seleção de idioma persiste entre sessões
- [ ] Todas as strings visíveis ao usuário vêm de `AppLocalizations`
- [ ] `LanguageSelectorWidget` disponível na tela de Perfil

---

## M3 — Barra de Navegação Glassmorphic Flutuante

### Problema atual
O inspector usa `BottomNavigationBar` estático com fundo sólido.
Worker e cliente têm nav flutuante com efeito glassmorphic (blur + semi-transparência) e animação de item ativo.

### Referência
`ox-app-worker/lib/core/router/main_shell.dart` — implementação completa com `BackdropFilter`, `ClipRRect`, e `AnimatedContainer` por item.

### Design da nova nav bar do Inspector

O inspector **não precisa** de camera FAB como o worker — a barra será simplificada: 5 itens (Início, Mapa, Revisões, Notificações, Perfil) sem FAB central.

Layout visual:
```
┌─────────────────────────────────────────────────────┐
│  [●Início]  [  Mapa  ]  [Revisões]  [Notif.]  [Perfil] │  ← glassmorphic pill
└─────────────────────────────────────────────────────┘
```
- Item ativo: ícone + label com `AnimatedContainer` pill de cor `primary.withOpacity(0.15)`
- Item inativo: só ícone, cor `context.ox.navMuted`
- Badge vermelho em "Notificações" quando há notificações não lidas

### Arquivos a modificar

**`ox-app-inspector/lib/core/router/main_shell.dart`** — reescrever completamente:

```dart
// Estrutura de referência:
// - Scaffold com extendBody: true e resizeToAvoidBottomInset: false
// - Body em Stack com Positioned.fill (navegação) + Positioned bottom (nav bar)
// - _FloatingNavBar com BackdropFilter + ClipRRect + border branca 12% alpha
// - _NavItem com AnimatedContainer (200ms easeOutCubic), pill ativo
// - Usar context.ox.navBg e context.ox.navMuted (requer M1)
// - Labels via AppLocalizations (requer M2)
// - Padding inferior: MediaQuery.of(context).padding.bottom + 12
```

Itens da nav:
```dart
// index 0: LucideIcons.layoutDashboard — t.navHome
// index 1: LucideIcons.mapPin          — t.navMap
// index 2: LucideIcons.clipboardCheck  — t.navReviews (+ badge)
// index 3: LucideIcons.bell            — t.navNotifications (+ badge unread)
// index 4: LucideIcons.circleUser      — t.navProfile
```

**Badge de notificações:**
- Adicionar provider `unreadNotificationsCountProvider` em `notifications_provider.dart`
- Mostrar badge vermelho (círculo 16px, texto "9+" se ≥ 10) no ícone Notificações

### Critérios de conclusão
- [ ] Nav bar flutua com efeito glassmorphic em light e dark
- [ ] Item ativo anima suavemente com pill colorido
- [ ] Texto e ícone do item ativo têm cor `AppColors.primary`
- [ ] Ícones inativos usam `context.ox.navMuted` (sem fusão com fundo)
- [ ] Badge de notificações aparece e desaparece corretamente
- [ ] SafeArea respeitada (padding inferior do sistema)
- [ ] Nav labels localizadas (requer M2)

---

## M4 — Tela de Fases em Execução com Localização

### Contexto
O inspector precisa monitorar quais fases de projetos estão atualmente **em execução** pelos workers, e ver a localização geográfica de cada fase ativa. Isso é a principal função diferencial do inspetor.

### Novo fluxo de navegação
A tab "Mapa" atual (`InspectorMapScreen`) será expandida/substituída por uma nova tab **"Em Execução"** que combina:
- **Lista de fases ativas** (com projeto, worker designado, status, horário de início)
- **Mapa com marcadores** de cada fase ativa (lat/lng do worker ou do local do projeto)

### Modelo de dados esperado (API)

O backend deve expor um endpoint (ou usar Supabase realtime):

```
GET /inspections/active-phases
Response: [
  {
    id: string,
    phaseName: string,
    projectName: string,
    workerName: string,
    workerAvatar?: string,
    status: 'in_progress',
    startedAt: DateTime,
    latitude?: double,
    longitude?: double,
    address?: string,
  }
]
```

Se o backend ainda não expõe isso, adicionar endpoint em `ox-backend`.

### Arquivos a criar

**`ox-app-inspector/lib/features/active_phases/active_phases_provider.dart`**
```dart
// StateNotifierProvider<ActivePhasesNotifier, AsyncValue<List<ActivePhase>>>
// - Fetches GET /inspections/active-phases via ApiClient
// - Realtime update via Supabase channel (tabela phase_executions)
// - Expõe: List<ActivePhase>, loading, error states
// - Auto-refresh a cada 30s como fallback
```

**`ox-app-inspector/lib/features/active_phases/active_phase.dart`**
```dart
// Model: ActivePhase com fromJson + copyWith
// Campos: id, phaseName, projectName, workerName, workerAvatar,
//         status, startedAt, latitude?, longitude?, address?
```

**`ox-app-inspector/lib/features/active_phases/active_phases_screen.dart`**

Layout com `DefaultTabController` de 2 tabs:

```
Tab 1 — Lista
┌────────────────────────────────┐
│ ● Fase: Instalação Elétrica    │
│   Projeto: Edifício Bela Vista │
│   Worker: João Silva           │
│   Iniciou: 14:32 · há 23 min  │
│   📍 Rua das Flores, 123       │
└────────────────────────────────┘

Tab 2 — Mapa
[mapa com marcadores das fases ativas]
[tap no marcador → bottom sheet com detalhes da fase]
```

Dependência de mapa: verificar se o projeto já usa `google_maps_flutter` ou `flutter_map`.

**`ox-app-inspector/lib/features/active_phases/active_phase_card.dart`**
```dart
// Card com:
// - Indicador de status (bolinha animada pulsante se 'in_progress')
// - phaseName em textStrong, projectName em textMuted
// - Avatar do worker (CircleAvatar com initial se sem foto)
// - Tempo decorrido desde startedAt (atualiza a cada minuto)
// - Endereço ou "Sem localização"
// - onTap → push para ActivePhaseDetailScreen (futuro)
```

**`ox-app-inspector/lib/features/active_phases/active_phases_map.dart`**
```dart
// Widget de mapa com:
// - Marcadores coloridos (primary) para cada fase com lat/lng
// - Tap no marcador → showModalBottomSheet com ActivePhaseCard compacto
// - Marcadores sem localização omitidos (sem crash)
// - Fallback: "Nenhuma fase com localização disponível" (OxEmptyState)
```

### Atualizar roteamento

**`ox-app-inspector/lib/core/router/app_router.dart`**
- Trocar branch do "Mapa" por branch "Em Execução" (`/active-phases`)
- O mapa de localização vira uma tab dentro de `active_phases_screen.dart`

**`ox-app-inspector/lib/core/router/main_shell.dart`**
- Nav item index 1: `LucideIcons.activity` (ou `LucideIcons.play`) → `t.navActivePhases`
- (O item "Mapa" some ou fica embutido dentro da tela)

### Critérios de conclusão
- [ ] Lista de fases em execução carrega e atualiza em tempo real
- [ ] Loading state exibido com shimmer ou CircularProgressIndicator
- [ ] Mapa mostra marcadores nas posições corretas
- [ ] Fases sem localização aparecem na lista mas não no mapa
- [ ] Tap num marcador abre bottom sheet com detalhes
- [ ] Estado vazio com mensagem amigável quando não há fases ativas
- [ ] Erro de rede tratado com `OxErrorState` (M5)

---

## M5 — Mensagens de Erro Agradáveis (widgets globais)

### Problema atual
Erros são tratados com `print()`, `ScaffoldMessenger.of(context).showSnackBar(SnackBar(Text('...')))` com estilos inconsistentes, ou simplesmente ignorados.

### Solução: biblioteca de widgets de feedback

Criar `ox-app-inspector/lib/core/widgets/` com 4 componentes:

---

### 5.1 — `ox_error_state.dart` — estado de erro de tela inteira

```dart
// Usado quando uma tela inteira falha ao carregar.
// Props: message, onRetry (VoidCallback?), icon (IconData?)
//
// Layout:
// [ícone grande — LucideIcons.wifiOff ou alertCircle]
// [título — "Algo deu errado"]
// [subtítulo — message]
// [botão "Tentar novamente" — só se onRetry != null]
//
// Usa context.ox.textStrong/textMuted para cores adaptativas
```

Exemplo de uso:
```dart
if (state.hasError)
  OxErrorState(
    message: t.errorNoInternet,
    icon: LucideIcons.wifiOff,
    onRetry: () => ref.invalidate(myProvider),
  )
```

---

### 5.2 — `ox_empty_state.dart` — estado vazio de lista

```dart
// Props: message, icon, action (Widget?)
//
// Layout centralizado:
// [ícone 48px em cor textMuted]
// [message em textMuted, tamanho 14, fonte Inter]
// [action opcional — ex: botão "Recarregar"]
```

Exemplo de uso:
```dart
OxEmptyState(
  icon: LucideIcons.clipboardCheck,
  message: t.emptyStateNoReviews,
)
```

---

### 5.3 — `ox_snackbar.dart` — snackbar estilizada global

```dart
// Wrapper estático que encapsula ScaffoldMessenger.
// Métodos: OxSnackbar.error(), OxSnackbar.success(), OxSnackbar.info()
//
// Estilo:
// - error: fundo #EF4444, ícone LucideIcons.xCircle
// - success: fundo AppColors.primary, ícone LucideIcons.checkCircle
// - info: fundo surface2, ícone LucideIcons.info, texto textStrong
// - borderRadius: 12, margin: 16 (floating)
// - duração padrão: 3s
// - dismiss on tap

static void error(BuildContext context, String message) { ... }
static void success(BuildContext context, String message) { ... }
static void info(BuildContext context, String message) { ... }
```

---

### 5.4 — `ox_app_bar.dart` — AppBar consistente (light/dark)

O worker já tem `ox-app-worker/lib/core/widgets/ox_app_bar.dart`.

```dart
// Copiar e adaptar de ox-app-worker/lib/core/widgets/ox_app_bar.dart
// - backgroundColor: context.ox.scaffold
// - foregroundColor: context.ox.textStrong
// - elevation: 0
// - bottom border: Divider com context.ox.divider
// - Evita fundo branco com ícone branco (fusão no light mode)
```

---

### 5.5 — Integração nos erros existentes

Percorrer todas as telas e substituir:
- `Text('Erro...')` isolado → `OxErrorState`
- `SizedBox()` em estado vazio → `OxEmptyState`
- `SnackBar(content: Text('...'))` → `OxSnackbar.error/success/info`
- `AppBar()` raw → `OxAppBar`

### Critérios de conclusão
- [ ] `OxErrorState` tem ícone, mensagem localizada e botão retry funcional
- [ ] `OxEmptyState` é consistente com design do worker/client
- [ ] `OxSnackbar.error` é claramente vermelho e legível em dark e light
- [ ] `OxSnackbar.success` usa cor primary do inspector
- [ ] `OxAppBar` sem fusão de cor em nenhum tema
- [ ] Pelo menos 3 telas migradas para os novos widgets de erro

---

## Ordem de Implementação Recomendada

```
M1 (Tema) → M2 (L10n) → M3 (Nav Bar) → M5 (Erros) → M4 (Fases Ativas)
```

**Por quê essa ordem:**
- M1 deve ser primeiro: todos os outros usam `context.ox` para cores
- M2 antes da nav bar: a nav bar usa `AppLocalizations` para labels
- M3 depois de M1+M2: nav bar depende de tema e localização
- M5 antes de M4: a tela de fases ativas usa `OxErrorState` e `OxEmptyState`
- M4 por último: é a feature mais complexa e depende de todos os anteriores

---

## Dependências do `pubspec.yaml` a verificar

```yaml
dependencies:
  shared_preferences: ^2.x  # para tema + locale persistence (verificar se já está)
  flutter_map: ^x.x.x       # OU google_maps_flutter — para M4 (mapa de fases)
  # intl e flutter_localizations já estão listados — só precisam ser usados
```

---

## Notas de Implementação

### Evitar fusão de texto/ícone em temas
- **Nunca** usar `Colors.white` ou `Colors.black` diretamente nos widgets — usar sempre `context.ox.textStrong` ou `context.ox.textMuted`
- **Nunca** usar `AppColors.*` estático em widget que precisa ser adaptativo — só para cores fixas (primary, error, success)
- Verificar `AppBarTheme.foregroundColor` no `AppTheme._build()` para que ícones da AppBar não fiquem invisíveis

### Consistência com worker/client
- Usar `fontFamily: 'Inter'` em todos os textos customizados
- `borderRadius: BorderRadius.circular(12)` para cards, `circular(32)` para nav bar pill
- Espaçamento: padding de `16` horizontal, `12` vertical em cards

### Supabase Realtime para M4
```dart
// Dentro do ActivePhasesNotifier:
supabase.channel('active-phases')
  .onPostgresChanges(
    event: PostgresChangeEvent.all,
    schema: 'public',
    table: 'phase_executions',
    callback: (_) => _fetch(),
  )
  .subscribe();
```
