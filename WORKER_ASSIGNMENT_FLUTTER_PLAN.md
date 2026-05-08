# Plano: Worker Assignment — Mudanças nos Apps Flutter

> **Data:** 2026-05-07  
> **Contexto:** Complemento do `WORKER_ASSIGNMENT_PLAN.md` (backend + ox-admin). Este documento cobre as alterações necessárias nos três apps Flutter (`ox-app-worker`, `ox-app-client`, `ox-app-admin`) para refletir o modelo de multi-worker, crews, task-level assignment, access tiers e notificações.

---

## Estado Atual dos Apps Flutter

| App | Como trata assignments hoje |
|---|---|
| `ox-app-worker` | Worker vê "jobs" — projetos com `Contract` vinculado. Aceita job assinando o `Contract`. |
| `ox-app-client` | Cliente vê projetos com um `workerName` (único). Fases são do projeto, sem responsável individual. |
| `ox-app-admin` | Admin usa `MatchingScreen` para atribuir um único worker via `POST /matching/:id/assign`. |

---

## Fases de Implementação

| Fase | Tema | Dependência |
|------|------|-------------|
| **F1** ✅ | Admin App — Assignments & MatchingPage | WORKER_ASSIGNMENT Fase 1 ✅ |
| **F2** ✅ | Admin App — Crews | WORKER_ASSIGNMENT Fase 2 |
| **F3** ✅ | Worker App — Fases por Worker & Fluxo de Acesso | WORKER_ASSIGNMENT Fases 3 e 4 ✅ |
| **F4** ✅ | Client App — Responsável por Fase & Equipe | WORKER_ASSIGNMENT Fase 3 ✅ |
| **F5** ✅ | Notificações — Novos tipos nos 3 apps | WORKER_ASSIGNMENT Fase 5 ✅ |

---

## F1 — Admin App: Assignments & MatchingPage

### F1.1 — Novo modelo `AssignmentModel`

**Arquivo:** `ox-app-admin/lib/features/matching/matching_provider.dart`

Adicionar ao lado do `MatchingCandidate` existente:

```dart
class AssignmentModel {
  final String id;
  final String workerId;
  final String workerName;
  final String? workerAvatarUrl;
  final double workerRating;
  final String role; // 'lead_worker' | 'field_worker' | 'supervisor'
  final DateTime assignedAt;

  const AssignmentModel({...});

  factory AssignmentModel.fromJson(Map<String, dynamic> json) => ...;
}
```

### F1.2 — Novos endpoints em `api_endpoints.dart`

**Arquivo:** `ox-app-admin/lib/core/api/api_endpoints.dart`

```dart
// Assignments
static String projectAssignments(String projectId) =>
    '/projects/$projectId/assignments';
static String projectUnassign(String projectId, String workerId) =>
    '/projects/$projectId/assignments/$workerId';

// Crews
static const String crews = '/crews';
static String crewDetail(String crewId) => '/crews/$crewId';
static String crewMembers(String crewId) => '/crews/$crewId/members';
static String crewMemberRemove(String crewId, String workerId) =>
    '/crews/$crewId/members/$workerId';
static String assignCrewToProject(String projectId) =>
    '/projects/$projectId/assign-crew';

// Worker access tier
static String workerAccessTier(String workerId) =>
    '/workers/$workerId/access-tier';
```

### F1.3 — Providers de Assignments

**Arquivo novo:** `ox-app-admin/lib/features/assignments/assignments_provider.dart`

```dart
// Lista workers atribuídos ao projeto
final projectAssignmentsProvider =
    FutureProvider.family<List<AssignmentModel>, String>((ref, projectId) async {
  final client = ref.watch(apiClientProvider);
  final res = await client.get(ApiEndpoints.projectAssignments(projectId));
  return (res.data as List).map(AssignmentModel.fromJson).toList();
});

// Notifier para assign/unassign
class AssignmentNotifier extends AsyncNotifier<void> {
  Future<void> assign(String projectId, String workerId, String role) async { ... }
  Future<void> unassign(String projectId, String workerId) async { ... }
}
```

### F1.4 — Atualizar `MatchingScreen`

**Arquivo:** `ox-app-admin/lib/features/matching/matching_screen.dart` (ou equivalente)

Substituir lógica baseada em `Contract` pela nova semântica de `ProjectAssignment`:

```dart
// ANTES (pré-pivot):
// isFirstAssign: status == 'matched' && contract == null
// isSwap: status == 'contract_signed' && contract != null

// DEPOIS:
final hasLeadWorker = assignments.any((a) => a.role == 'lead_worker');
final canAssign = !hasLeadWorker && project.status != 'closed';
final canSwap = hasLeadWorker && project.status != 'closed' && !workStarted;
// workStarted = qualquer fase com status != 'pending'
```

Adicionar lista de workers já atribuídos acima dos candidatos:

```
┌────────────────────────────────────────────┐
│  Equipe atual                              │
│  [img] João Silva   Lead Worker  [Remover] │
│  [img] Ana Costa    Field Worker [Remover] │
├────────────────────────────────────────────┤
│  Adicionar worker                          │
│  🔍 [Buscar candidatos...]                 │
│  ○ Carlos M. ⭐4.6 ✓ disponível           │
└────────────────────────────────────────────┘
```

**Dropdown de role** ao confirmar atribuição:
```dart
DropdownButton<String>(
  value: selectedRole,
  items: ['lead_worker', 'field_worker', 'supervisor']
      .map((r) => DropdownMenuItem(value: r, child: Text(roleLabel(r))))
      .toList(),
  onChanged: (r) => setState(() => selectedRole = r!),
)
```

### F1.5 — Worker detail: campo `accessTier`

**Arquivo:** `ox-app-admin/lib/features/workers/worker_detail_screen.dart` (ou equivalente)

Adicionar toggle abaixo das skills:

```dart
// Seção Visibilidade
Text('Visibilidade de Projetos'),
RadioListTile<String>(
  title: Text('Standard — acessa todos os projetos'),
  value: 'standard',
  groupValue: worker.accessTier,
  onChanged: (v) => _updateAccessTier(v!),
),
RadioListTile<String>(
  title: Text('Restricted — somente projetos atribuídos'),
  value: 'restricted',
  groupValue: worker.accessTier,
  onChanged: (v) => _updateAccessTier(v!),
),
```

### F1.6 — Workers list: badge de projetos ativos

**Arquivo:** `ox-app-admin/lib/features/workers/workers_list_screen.dart`

Adicionar coluna/chip `activeAssignmentsCount` na listagem:
```dart
Chip(
  label: Text('${worker.activeAssignmentsCount} projetos'),
  backgroundColor: worker.activeAssignmentsCount > 0
      ? AppColors.primary.withOpacity(0.15)
      : AppColors.grey100,
)
```

Incluir `activeAssignmentsCount: int` no modelo `AdminWorker` / `WorkerListItem`.

### F1.7 — Dashboard: widget projetos sem workers

**Arquivo:** `ox-app-admin/lib/features/dashboard/dashboard_screen.dart`

```dart
// Provider
final projectsWithoutWorkersProvider = FutureProvider<int>((ref) async {
  final res = await client.get('/projects?noAssignments=true&active=true');
  return (res.data as List).length;
});

// Widget
if (count > 0)
  AlertCard(
    icon: Icons.warning_amber_rounded,
    message: '$count projetos ativos sem workers atribuídos',
    onTap: () => context.push('/projects?filter=noWorkers'),
  )
```

---

## F2 — Admin App: Crews

### F2.1 — Modelos

**Arquivo novo:** `ox-app-admin/lib/features/crews/crews_provider.dart`

```dart
class CrewModel {
  final String id;
  final String name;
  final String? description;
  final List<CrewMemberModel> members;
  final int memberCount;
}

class CrewMemberModel {
  final String workerId;
  final String workerName;
  final String? avatarUrl;
  final DateTime addedAt;
}
```

### F2.2 — Providers

```dart
final crewsProvider = FutureProvider<List<CrewModel>>((ref) async {
  final res = await client.get(ApiEndpoints.crews);
  return (res.data as List).map(CrewModel.fromJson).toList();
});

class CrewNotifier extends AsyncNotifier<void> {
  Future<void> create(String name, String? description) async { ... }
  Future<void> addMember(String crewId, String workerId) async { ... }
  Future<void> removeMember(String crewId, String workerId) async { ... }
  Future<void> assignToProject(String projectId, String crewId, String role) async { ... }
  Future<void> delete(String crewId) async { ... }
}
```

### F2.3 — Tela de Crews

**Arquivo novo:** `ox-app-admin/lib/features/crews/crews_screen.dart`

Layout de duas colunas (similar ao design no plano principal):
- Coluna esquerda: lista de crews com member count + botão "Nova Equipe"
- Coluna direita: membros da equipe selecionada + botão "Adicionar Membro"

**Rota nova** em `app_router.dart`:
```dart
GoRoute(
  path: '/crews',
  builder: (ctx, state) => const CrewsScreen(),
),
```

**Nova tab no shell** de navegação admin (adicionar ao lado de Workers).

### F2.4 — Atribuição de Crew no MatchingScreen

Adicionar tab **"Atribuir Equipe"** no modal de seleção de workers:

```
[ Worker Individual ] [ Equipe / Crew ]
─────────────────────────────────────
○ Equipe Norte  (4 membros)
  João S. · Ana C. · Carlos M. · Rita L.
  
○ Equipe Sul    (3 membros)
  Pedro A. · Marta B. · Luiz C.
─────────────────────────────────────
Role para todos: [Field Worker ▼]
[Cancelar]                [Confirmar]
```

---

## F3 — Worker App: Fases por Worker & Access Tiers ✅

### F3.1 — Atualizar `JobModel` ✅

**Arquivo:** `ox-app-worker/lib/features/jobs/jobs_provider.dart`

```dart
class JobModel {
  // Campos existentes mantidos
  final String id;
  final String title;
  final String status;
  // ...

  // NOVO: role do worker neste projeto
  final String? assignmentRole; // 'lead_worker' | 'field_worker' | 'supervisor'
  
  // NOVO: múltiplos workers (apenas contagem/preview)
  final int teamSize;
  
  // contractId torna-se opcional — só existe para lead_worker
  final String? contractId;
}
```

### F3.2 — Fluxo de aceitação do job ✅

**Arquivo:** `ox-app-worker/lib/features/jobs/jobs_provider.dart` — `JobActionNotifier`

O fluxo atual (assinar `Contract`) deve ser adaptado:
- `field_worker` e `supervisor`: **não assinam contrato** — o admin já os atribuiu via `ProjectAssignment`. O job simplesmente aparece como ativo.
- `lead_worker`: mantém o fluxo de assinatura de contrato (ou simplificado pós-PAYMENTS_PIVOT).

```dart
Future<void> acceptJob(String projectId) async {
  final job = await _getJobDetail(projectId);
  
  if (job.assignmentRole == 'lead_worker' && job.contractId != null) {
    // Fluxo legado: assinar contrato
    await client.post('/contracts/${job.contractId}/sign');
  }
  // Para outros roles: assignment já ativo, só invalidar providers
  ref.invalidate(activeJobsProvider);
  ref.invalidate(availableJobsProvider);
}
```

### F3.3 — Execution Dashboard: fases do worker ✅

**Arquivo:** `ox-app-worker/lib/features/execution/execution_provider.dart`

Atualizar `activeJobsProvider` para filtrar fases onde `assignedWorkerId` é o worker atual:

```dart
final myPhasesProvider = FutureProvider.family<List<JobPhaseModel>, String>(
  (ref, projectId) async {
    final res = await client.get('/projects/$projectId/phases?assignedToMe=true');
    return (res.data as List).map(JobPhaseModel.fromJson).toList();
  },
);
```

No backend, o endpoint `/projects/:id/phases?assignedToMe=true` retorna apenas fases com `assignedWorkerId == currentWorkerId` (ou todas se nenhuma fase tiver assignedWorkerId).

**Execução Dashboard** — distinguir visualmente fases "minhas" vs. "do projeto":

```
┌────────────────────────────────────┐
│  Reforma Silva — Em Execução       │
│  Sua função: Field Worker          │
├────────────────────────────────────┤
│  SUAS FASES (2)                    │
│  ● Fase 2: Elétrica    🔵 em curso │
│  ○ Fase 4: Acabamento  ⬜ pendente │
├────────────────────────────────────┤
│  PROJETO COMPLETO (5 fases)        │
│  [Ver todas →]                     │
└────────────────────────────────────┘
```

### F3.4 — Job detail: exibir role e equipe ✅

**Arquivo:** `ox-app-worker/lib/features/jobs/job_detail_screen.dart`

Adicionar seção "Minha função" no detail:

```dart
Chip(
  label: Text(roleLabel(job.assignmentRole ?? 'field_worker')),
  backgroundColor: AppColors.primary.withOpacity(0.1),
)

// Se teamSize > 1:
Text('Equipe: ${job.teamSize} workers neste projeto'),
```

### F3.5 — Access Tier: workers `restricted` ✅

O filtro de access tier é **server-side** — o backend já retorna apenas projetos atribuídos para workers `restricted`. Nenhuma lógica extra é necessária no app.

Porém, adicionar mensagem explicativa na tela de jobs vazia:

```dart
if (jobs.isEmpty)
  EmptyState(
    icon: Icons.lock_outline,
    message: 'Nenhum projeto atribuído a você no momento.',
    subtitle: 'Entre em contato com o admin para ser atribuído a um projeto.',
  )
```

---

## F4 — Client App: Responsável por Fase & Equipe

### F4.1 — Atualizar `ProjectPhaseModel`

**Arquivo:** `ox-app-client/lib/features/projects/project_provider.dart`

```dart
class ProjectPhaseModel {
  // Campos existentes mantidos
  final String id;
  final String name;
  final String status;
  // ...

  // NOVO: worker responsável pela fase
  final String? assignedWorkerName;
  final String? assignedWorkerAvatarUrl;
}
```

### F4.2 — Atualizar `PhaseModel`

**Arquivo:** `ox-app-client/lib/features/phases/phase_provider.dart`

```dart
class PhaseModel {
  // Campos existentes mantidos
  // ...

  // NOVO
  final String? assignedWorkerName;
  final String? assignedWorkerAvatarUrl;
}
```

### F4.3 — Phase detail: mostrar responsável

**Arquivo:** `ox-app-client/lib/features/phases/phase_detail_screen.dart`

Adicionar card de responsável acima das evidências:

```dart
if (phase.assignedWorkerName != null)
  ListTile(
    leading: CircleAvatar(
      backgroundImage: phase.assignedWorkerAvatarUrl != null
          ? NetworkImage(phase.assignedWorkerAvatarUrl!)
          : null,
      child: phase.assignedWorkerAvatarUrl == null
          ? const Icon(Icons.person)
          : null,
    ),
    title: Text('Responsável pela fase'),
    subtitle: Text(phase.assignedWorkerName!),
  ),
```

### F4.4 — Project detail: aba/seção "Equipe"

**Arquivo:** `ox-app-client/lib/features/projects/project_detail_screen.dart`

Adicionar ao `ProjectModel`:
```dart
final int teamSize;           // total de workers atribuídos
final String? leadWorkerName; // worker com role lead_worker
```

Exibir no projeto:
```
Equipe: João Silva (responsável) + 2 outros
```

---

## F5 — Notificações: Novos Tipos nos 3 Apps

### F5.1 — Worker App: novos deep links

**Arquivo:** `ox-app-worker/lib/core/router/notification_route_helper.dart` (+ push em `push_notifications_service.dart`)

```dart
// Adicionar cases para novos tipos:
case 'worker_assigned_to_project':
  return '/jobs/${payload['projectId']}';

case 'worker_removed_from_project':
  return '/home'; // volta para lista de jobs
```

### F5.2 — Admin App: novos tipos no painel

**Arquivo:** `ox-app-admin/lib/core/router/notification_route_helper.dart` (+ push; lista em `notifications_screens.dart` com `entityId`/`data` da API)

```dart
case 'worker_assigned_to_project':
case 'worker_removed_from_project':
  return '/projects/${payload['projectId']}';

case 'phase_client_commented':
  return '/projects/${payload['projectId']}';
```

### F5.3 — Client App: comentário de fase (resposta)

**Arquivo:** `ox-app-client/lib/core/router/notification_route_helper.dart` (sem mudanças — F5.3)

O client **não recebe** `phase_client_commented` (ele quem envia). Sem alteração.

Porém, o client pode receber notificação de **resposta ao comentário** (admin responde) se for implementado no futuro — estrutura já preparada com `phase_client_commented` genérico.

---

## Resumo de Arquivos Afetados

### Admin App (`ox-app-admin/`)

| Arquivo | Ação |
|---|---|
| `lib/core/api/api_endpoints.dart` | Adicionar endpoints de assignments, crews, access-tier |
| `lib/features/matching/matching_provider.dart` | Adicionar `AssignmentModel`; atualizar lógica `hasLeadWorker`/`canAssign`/`canSwap` |
| `lib/features/matching/matching_screen.dart` | Lista de equipe atual + dropdown de role + tab Crews |
| `lib/features/assignments/assignments_provider.dart` | **Criar** — providers de assign/unassign |
| `lib/features/workers/worker_detail_screen.dart` | Adicionar toggle `accessTier` + campo `activeAssignmentsCount` |
| `lib/features/workers/workers_list_screen.dart` | Badge de projetos ativos |
| `lib/features/dashboard/dashboard_screen.dart` | Widget projetos sem workers |
| `lib/features/crews/crews_provider.dart` | **Criar** — modelos e providers de crews |
| `lib/features/crews/crews_screen.dart` | **Criar** — tela de gerenciamento de crews |
| `lib/core/router/app_router.dart` | Adicionar rota `/crews` + tab no shell |
| `lib/core/router/notification_route_helper.dart` | Handlers para `worker_assigned_to_project`, `worker_removed_from_project`, `phase_client_commented` |

### Worker App (`ox-app-worker/`)

| Arquivo | Ação |
|---|---|
| `lib/features/jobs/jobs_provider.dart` | Adicionar `assignmentRole`, `teamSize` em `JobModel`; adaptar fluxo de aceitação — **✅ F3** |
| `lib/features/jobs/job_detail_screen.dart` | Mostrar role e team size — **✅ F3** |
| `lib/features/jobs/jobs_dashboard_screen.dart` | Empty state restrito / sem projetos — **✅ F3** |
| `lib/core/api/api_endpoints.dart` | `projectPhases(projectId)` — **✅ F3** |
| `lib/features/execution/execution_provider.dart` | Adicionar `myPhasesProvider` filtrado por `assignedToMe` — **✅ F3** |
| `lib/features/execution/execution_dashboard_screen.dart` | Seção "Suas Fases" + ver todas no projeto — **✅ F3** |
| `lib/core/router/notification_route_helper.dart` | Deep links para `worker_assigned_to_project` / `worker_removed_from_project` — **✅ F5** |

### Client App (`ox-app-client/`)

| Arquivo | Ação |
|---|---|
| `lib/features/projects/project_provider.dart` | Adicionar `assignedWorkerName/AvatarUrl` em `ProjectPhaseModel`; `teamSize`, `leadWorkerName` em `ProjectModel` |
| `lib/features/phases/phase_provider.dart` | Adicionar `assignedWorkerName/AvatarUrl` em `PhaseModel` |
| `lib/features/phases/phase_detail_screen.dart` | Card de responsável pela fase |
| `lib/features/projects/project_detail_screen.dart` | Exibir `teamSize` e `leadWorkerName` |

---

## Ordem de Execução Recomendada

```
[ ] F1 — Admin App: Assignments & MatchingPage
      Depende de: WORKER_ASSIGNMENT Fase 1 ✅
      Arquivos-chave: matching_provider, matching_screen, assignments_provider,
                      worker_detail, dashboard
      ↓
[x] F3 — Worker App: Fases por Worker & Access Tiers ✅
      Depende de: WORKER_ASSIGNMENT Fases 3 e 4 ✅
      Arquivos-chave: jobs_provider, execution_provider, execution_dashboard_screen (+ backend: `GET .../phases?assignedToMe`, `assignmentRole`/`teamSize` no projeto)
      ↓
[x] F4 — Client App: Responsável por Fase ✅
      Depende de: WORKER_ASSIGNMENT Fase 3 ✅
      Arquivos-chave: project_provider, phase_provider, phase_detail_screen
      ↓
[x] F5 — Notificações (3 apps) ✅
      Depende de: WORKER_ASSIGNMENT Fase 5 ✅
      Arquivos-chave: notification_route_helper + push (worker, admin); client sem alteração (F5.3)
      ↓
[x] F2 — Admin App: Crews ✅
      Depende de: WORKER_ASSIGNMENT Fase 2
      Arquivos-chave: crews_provider, crews_screen, app_router
```

---

## Notas de Implementação

### Retrocompatibilidade com `Contract`

- Workers `lead_worker` continuam tendo `contractId` no `JobModel` para o fluxo de assinatura.
- Workers `field_worker`/`supervisor` têm `contractId: null` — o job aparece direto em "ativos" após assignment pelo admin.
- O status `contract_signed` no `activeJobsProvider` deve incluir projetos sem contrato mas com assignment ativo:

```dart
final isActive = job.status == 'in_execution' ||
    job.status == 'active_escrow' ||
    (job.status == 'matched' && job.assignmentRole != null && job.contractId == null);
```

### `assignedToMe` no endpoint de fases

- Se nenhuma fase tiver `assignedWorkerId`, o endpoint retorna todas as fases do projeto (comportamento legado preservado).
- Fase sem `assignedWorkerId` = visível para todos os workers do projeto.

### Campos opcionais no Client App

- `assignedWorkerName` é opcional — projetos criados antes do plano não terão fase com responsável. A UI deve lidar com `null` sem quebrar.
