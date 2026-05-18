# Plano — App de Controle de Qualidade (ox-app-inspector)

> **Status:** ✅ Implementado em 2026-05-15

App Flutter dedicado ao inspetor de qualidade. Espelha a arquitetura do `ox-app-worker` (GoRouter + Riverpod + mesmo sistema de tema) com uma tela nova: **validação de fases**.

---

## Estimativa geral

| Parte | Complexidade | Tempo estimado |
|---|---|---|
| Migração DB + enum | Baixa | 1–2h |
| Backend (transições + notif + endpoints) | Média | 4–6h |
| App worker (botão + badge + feedback) | Baixa | 2–3h |
| App inspetor (mapa + lista + validação) | Alta | 8–14h |
| **Total** | **Média-Alta** | **~15–25h** |

---

## Fase 1 — Banco de dados ✅

### M1 — Recolocar `under_review` no PhaseStatus ✅

```sql
-- Adiciona under_review entre in_progress e completed
ALTER TYPE "PhaseStatus" ADD VALUE 'under_review' AFTER 'in_progress';
```

**Transições resultantes:**
```
pending → in_progress → under_review → completed
                              ↓ (rejeição)
                         in_progress
```

### M2 — Role `inspector` no UserRole ✅

```sql
ALTER TYPE "UserRole" ADD VALUE 'inspector';
```

O inspetor é um utilizador com `role = inspector`. Não precisa de modelo separado nesta fase — atribuição por projeto pode ser adicionada depois.

---

## Fase 2 — Backend (`ox-backend`) ✅

### B1 — Atualizar transições de fase

Ficheiro: `src/modules/phases/phases.service.ts` → `isValidPhaseTransition()`

```
pending      → [in_progress]
in_progress  → [under_review]
under_review → [completed, in_progress]   ← inspector aprova ou rejeita
completed    → []
```

### B2 — Emitir evento `phase.under_review`

Em `updateStatus()`, ao transitar para `under_review`:
```ts
this.eventEmitter.emit('phase.under_review', { phaseId: id, projectId: phase.projectId });
```

O listener já conhece o tipo `phase_under_review` no enum `NotificationType` — só precisa ser ligado em `notifications.listeners.ts` para enviar push ao inspetor responsável.

### B3 — Endpoint de aprovação/rejeição do inspetor

`PATCH /phases/:id/review`

```ts
// dto
{
  action: 'approve' | 'reject';
  comment?: string;          // obrigatório se reject
}
```

- `approve` → status `completed`, emite `phase_validated`
- `reject` → status `in_progress`, salva `rejectionComment` na fase, emite `phase_rejected`

> Adicionar campo `rejectionComment String?` na tabela `ProjectPhase` (migração M3).

### B4 — Endpoint de listagem para o inspetor

`GET /inspector/pending-reviews`

Retorna fases com `status = under_review` incluindo:
- dados da fase (nome, id, projectId)
- coordenadas do projeto (via evidências ou campo futuro no Project)
- projeto (nome, endereço)
- worker que submeteu

### B5 — Permissões

Atualizar guards para permitir que `role = inspector` acesse:
- `GET /inspector/pending-reviews`
- `PATCH /phases/:id/review`
- `GET /projects/:id` (leitura)
- `GET /phases/:projectId` (leitura)

---

## Fase 3 — App worker (`ox-app-worker`) ✅

### W1 — Botão "Enviar para Revisão"

Em `phase_execution_screen.dart`: mostrar botão primário quando `phase.status == 'in_progress'`.  
Ação: `PATCH /phases/:id/status` com `{ status: 'under_review' }`.

### W2 — Badge de estado `under_review`

Em `projects_tab.dart` e `phase_execution_screen.dart`: exibir chip/badge "Em revisão" (cor âmbar) quando status for `under_review`. Fase fica bloqueada — sem upload de evidência enquanto aguarda.

### W3 — Feedback de rejeição

Se `phase.status == 'in_progress'` e `phase.rejectionComment != null`: mostrar banner vermelho com o comentário do inspetor no topo da `phase_execution_screen.dart`.

---

## Fase 4 — App inspetor (`ox-app-inspector`) ✅

Novo diretório na raiz: `ox-app-inspector/`. Estrutura espelha `ox-app-worker/`.

### Estrutura de pastas

```
ox-app-inspector/
├── lib/
│   ├── core/
│   │   ├── api/          # cliente HTTP (reutiliza padrão do worker)
│   │   ├── auth/         # Supabase auth
│   │   ├── router/
│   │   │   ├── app_router.dart
│   │   │   └── main_shell.dart
│   │   ├── theme/        # copia AppTheme/AppColors do worker
│   │   └── widgets/      # widgets partilhados
│   ├── features/
│   │   ├── auth/
│   │   │   └── login_screen.dart
│   │   ├── home/
│   │   │   └── home_tab.dart          # resumo: total pendentes, aprovados hoje
│   │   ├── map/
│   │   │   └── inspector_map_screen.dart   # mapa com pins das obras
│   │   ├── reviews/
│   │   │   ├── pending_reviews_tab.dart    # lista de fases under_review
│   │   │   ├── phase_review_screen.dart    # TELA PRINCIPAL — validação
│   │   │   └── reviews_provider.dart
│   │   ├── notifications/
│   │   │   └── notifications_screen.dart
│   │   └── profile/
│   │       └── inspector_profile_screen.dart
│   ├── l10n/
│   └── main.dart
└── pubspec.yaml
```

### Navegação (GoRouter)

4 branches no `StatefulShellRoute`:

| Index | Ícone | Rota | Descrição |
|---|---|---|---|
| 0 | `home_outlined` | `/home` | Dashboard resumo |
| 1 | `map_outlined` | `/map` | Mapa de obras |
| 2 | `fact_check_outlined` | `/reviews` | Lista de pendências ← core |
| 3 | `person_outlined` | `/profile` | Perfil do inspetor |

Rotas de detalhe:
- `/reviews/:phaseId` → `PhaseReviewScreen`

### Tela principal — `PhaseReviewScreen`

Esta é a tela que não existe no app worker.

**Layout (scroll vertical):**

```
┌─────────────────────────────────────┐
│  ← Fase 3: Instalação elétrica      │  AppBar
│     Projeto: Edifício Central        │
├─────────────────────────────────────┤
│  [Mapa miniatura com pin da obra]   │  MapWidget (non-interactive, 160px)
├─────────────────────────────────────┤
│  Worker: João Silva                 │
│  Submetido: há 2h                   │
├─────────────────────────────────────┤
│  EVIDÊNCIAS                         │  Título de secção
│  [Foto] [Foto] [Foto] [Vídeo]       │  GridView horizontal
│  GPS: -23.55, -46.63  ✓ Verificado  │
├─────────────────────────────────────┤
│  CHECKLIST                          │
│  ✓ Cabos fixados                    │
│  ✓ Disjuntores testados             │
│  ✓ Foto do quadro                   │
├─────────────────────────────────────┤
│  COMENTÁRIO DO INSPETOR (opcional   │
│  para aprovação, obrigatório para   │
│  rejeição)                          │
│  ┌───────────────────────────────┐  │
│  │ TextField multilinha          │  │
│  └───────────────────────────────┘  │
├─────────────────────────────────────┤
│  [    REJEITAR    ] [  ✓ APROVAR  ] │  2 botões full-width
└─────────────────────────────────────┘
```

**Comportamento:**
- Aprovar → `POST /phases/:id/review` `{ action: 'approve', comment? }` → snackbar verde → volta para lista
- Rejeitar → valida que comentário não está vazio → `POST /phases/:id/review` `{ action: 'reject', comment }` → snackbar laranja → volta para lista
- Loading state nos botões durante request
- Fotos abrem em fullscreen viewer ao tap

### Tela do mapa — `InspectorMapScreen`

- Usa `flutter_map` (mesmo pacote do worker)
- Pins agrupados por proximidade (clustering)
- Cor do pin: âmbar (`under_review`)
- Tap no pin → bottom sheet com nome do projeto + número de fases pendentes + botão "Ver fases"
- Bottom sheet "Ver fases" → navega para lista filtrada por projeto

### Tab de pendências — `PendingReviewsTab`

- `ListView` de cards, ordenada por data de submissão (mais antiga primeiro)
- Card mostra: nome da fase, projeto, worker, tempo aguardando, foto thumbnail da última evidência
- Pull-to-refresh
- Badge no ícone da navbar com contagem de pendentes

### Provider — `reviewsProvider`

```dart
// FutureProvider que busca GET /inspector/pending-reviews
final pendingReviewsProvider = FutureProvider.autoDispose<List<PendingReview>>((ref) async {
  final api = ref.read(apiClientProvider);
  return api.getPendingReviews();
});
```

Invalidado após cada ação de aprovar/rejeitar.

---

## Ordem de implementação recomendada

```
M1 → M2 → M3          (migrações, ~1h)
B1 → B2 → B3 → B5     (backend core, ~4h)
W1 → W2 → W3          (worker app, ~2h)
B4                     (endpoint do inspetor, ~1h)
[criar ox-app-inspector/]
  → auth + router + main_shell
  → PendingReviewsTab + reviewsProvider
  → PhaseReviewScreen (core)
  → InspectorMapScreen
  → home_tab + profile
  → notificações push
```

---

## Decisões abertas

| # | Questão | Impacto |
|---|---|---|
| D1 | O inspetor é atribuído a um projeto ou vê tudo? | Se por projeto: precisa tabela `InspectorAssignment` (M4 futura) |
| D2 | Rejeição devolve para `in_progress` ou novo status `revision_needed`? | Simplicidade vs. rastreabilidade |
| D3 | O inspetor pode visitar a obra fisicamente e registar GPS da visita? | Feature futura (evidência do inspetor) |
| D4 | Notificação para o worker quando fase é rejeitada — com o comentário no push? | Privacidade vs. UX |
