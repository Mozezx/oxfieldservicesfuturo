# ATRIBUIÇÃO DE EQUIPE A FASES + TEMPO PARALELO — Plano de Implementação

> Permitir **vários trabalhadores na mesma fase** (mesma obra) sem inflar o tempo
> total da obra, com **rastreamento individual por geofence** para cada um, faixa
> de **atribuição de equipe** no dispatch e escolha de um **líder/responsável**
> pelo envio de evidências (início/fim) e submissão à inspeção de qualidade.

**Status:** rascunho para aprovação
**Criado:** 2026-06-01
**Stack alvo:** NestJS + Prisma + Supabase (backend) · Next.js (ox-admin) · Flutter + Riverpod (ox-app-worker) · ox-app inspector
**Pré-requisito:** módulos `time-tracking`, `crews`, `dispatch`, `phases` já existentes (ver §2).

---

## 1. Problema e objetivo

### 1.1 Cenário real
Numa obra só há **instalação de piso**, mas **4 trabalhadores** trabalham juntos.
Hoje, para colocar os 4 em campo, é preciso **criar 4 fases iguais** (uma por
worker) — nada prático. Pior: o time tracking **soma o tempo das 4 sessões**, então
uma obra de ~6 h aparece como ~24 h, **inflando o tempo total**.

### 1.2 O que queremos
1. **Uma única fase** pode ter **vários trabalhadores** atribuídos (não 4 fases).
2. Cada worker tem **sessão de tempo individual**, com geofence detectando entrada/saída
   de cada um (já suportado pelo schema — ver §2.3).
3. O **tempo total da obra NÃO é inflado**: passa a ser o **tempo de relógio (wall-clock)**
   — a janela real em que houve trabalho —, e não a soma das 4 sessões.
4. Mantemos também **horas-homem (soma)** e o **tempo individual de cada worker**
   para custo/folha (decisão do utilizador: *Wall-clock + man-hours*).
5. No dispatch existe uma **faixa de equipe** (horizontal, paralela às faixas de workers).
   Arrastar uma fase para a faixa de uma equipe → **atribui a mesma fase a todos os
   membros** da equipe.
6. É possível **escolher o líder/responsável** pelo:
   - envio de **evidências de começo e fim** da obra;
   - **submissão à inspeção de qualidade** (app inspector).
7. **Não pode quebrar** o fluxo atual de 1 worker por fase.

### 1.3 Regra de visibilidade no dispatch (decisão do utilizador)
- A fase de equipe aparece **na faixa da equipe** (avatares dos membros empilhados,
  coroa no líder).
- Quando um worker é **removido da equipe** (durante/depois da obra), a fase passa a
  aparecer **na faixa individual dele**, em modo **registro** (read-only, estilo
  esmaecido/tracejado), preservando o tempo que ele rastreou — para fins de registro.
- Fases atribuídas a **um único worker** (caminho legado/individual) continuam
  exatamente como hoje, na faixa do worker.

---

## 2. Arquitetura atual (o que já existe)

### 2.1 Fase ↔ Worker é **1:1**
[`ProjectPhase.assignedWorkerId`](ox-backend/prisma/schema.prisma#L531-L532) é um FK único
nullable. Todo o backend e UI assume **um** worker por fase:
- Dispatch agrupa por `phasesByWorker` ([dispatch.service.ts:154-166](ox-backend/src/modules/dispatch/dispatch.service.ts#L154-L166)).
- Reatribuição via PATCH `assignedWorkerId` ([phases.service.ts:398-558](ox-backend/src/modules/phases/phases.service.ts#L398-L558)).

### 2.2 Projeto ↔ Worker já é **N:N** (reaproveitável)
[`ProjectAssignment`](ox-backend/prisma/schema.prisma#L454-L473) liga vários workers a um
projeto com papéis (`lead_worker`, `field_worker`, `supervisor`). Já existem **equipes**:
[`Crew`/`CrewMember`](ox-backend/prisma/schema.prisma#L475-L502) + módulo completo
[`crews/`](ox-backend/src/modules/crews/) com [`assignCrewToProject`](ox-backend/src/modules/crews/crews.service.ts#L297-L434).
**Porém isso atribui ao _projeto_, não à _fase_** — é a peça que falta.

### 2.3 Time tracking já é **por-worker-por-fase**
[`PhaseTimeSession`](ox-backend/prisma/schema.prisma#L1186-L1211) tem `workerId` — o schema
**já permite várias sessões por fase**. O bloqueio é só de regra de negócio:
- `startSession` rejeita quem não é o `assignedWorker`: [time-tracking.service.ts:39-41](ox-backend/src/modules/time-tracking/time-tracking.service.ts#L39-L41).
- `appendSegment` (abrir segmento) idem: [time-tracking.service.ts:196-202](ox-backend/src/modules/time-tracking/time-tracking.service.ts#L196-L202).

### 2.4 ⚠️ Bug de inflação (causa-raiz)
[`StatsService.refresh`](ox-backend/src/modules/time-tracking/stats.service.ts#L8-L26) faz
`aggregate({ where: { session: { phaseId } }, _sum: durationMs })` — **soma os segmentos de
TODAS as sessões** da fase. Com 4 workers, o total quadruplica. É exatamente o ponto a corrigir.

### 2.5 Evidências / inspeção
- Qualquer participante sobe evidência ([evidence.service.ts](ox-backend/src/modules/phases/evidence.service.ts)).
- Worker move `in_progress → under_review`; inspector/admin aprova (`completed`) — máquina de
  estados em [phases.service.ts:167-318](ox-backend/src/modules/phases/phases.service.ts#L167-L318).
- **Não há** hoje o conceito de "responsável pelo envio". É o que vamos adicionar (o **líder**).

---

## 3. Decisões de design

| # | Decisão | Racional |
|---|---|---|
| D1 | Nova tabela join **`PhaseAssignment`** (fase ↔ vários workers). | Não quebra o 1:1; é aditivo. |
| D2 | `ProjectPhase.assignedWorkerId` passa a significar **"líder/responsável"** e é **espelho denormalizado** do `PhaseAssignment` com `role=lead`. | Todo o código legado que lê `assignedWorkerId` continua funcionando (vê o líder). |
| D3 | `PhaseTimeStats.totalActiveMs` muda de **soma** para **wall-clock (união de intervalos)**. | Não infla. Para fase de 1 worker o valor é **idêntico** ao de hoje (união de segmentos sem overlap == soma). 100% retrocompatível. |
| D4 | Adicionar `PhaseTimeStats.laborSumMs` (soma = horas-homem) e `activeWorkerCount`. | Atende ao "Wall-clock + man-hours". Tempo individual já vive em `PhaseTimeSession.totalActiveMs`. |
| D5 | Só o **líder** envia evidências de início/fim e submete à inspeção (`under_review`). Membros rastreiam tempo e podem subir evidências de apoio. | Requisito explícito do utilizador. |
| D6 | Faixa de equipe no dispatch usa as `Crew` existentes. Drop de fase na faixa → cria `PhaseAssignment` para todos os membros ativos. | Reusa infra de equipes. |
| D7 | Remover membro da equipe-na-fase é **soft-remove** (`removedAt`) → a fase vira **registro** na faixa individual dele. | Requisito de registro (§1.3). Preserva tempo rastreado. |

---

## 4. Modelo de dados (Prisma)

### 4.1 Novo enum + modelo
```prisma
enum PhaseAssignmentRole {
  lead     // responsável: evidências início/fim + submeter à inspeção
  member   // membro: rastreia tempo; pode subir evidências de apoio
}

model PhaseAssignment {
  id         String              @id @default(uuid())
  phaseId    String
  phase      ProjectPhase        @relation(fields: [phaseId], references: [id], onDelete: Cascade)
  workerId   String
  worker     Worker              @relation(fields: [workerId], references: [id], onDelete: Cascade)
  role       PhaseAssignmentRole @default(member)

  /// Origem: equipe a partir da qual a fase foi atribuída (null = atribuição individual).
  crewId     String?
  crew       Crew?               @relation(fields: [crewId], references: [id], onDelete: SetNull)

  assignedAt DateTime            @default(now())
  assignedBy String
  /// Soft-remove. Quando != null, o worker saiu da equipe-na-fase mas o registro
  /// (e o tempo rastreado) é preservado → vira chip "registro" na faixa individual.
  removedAt  DateTime?
  removedBy  String?

  @@unique([phaseId, workerId])
  @@index([phaseId, removedAt])
  @@index([workerId, removedAt])
  @@map("phase_assignments")
}
```

### 4.2 Relações a adicionar nos modelos existentes
```prisma
// model ProjectPhase  → assignments  PhaseAssignment[]
// model Worker        → phaseAssignments PhaseAssignment[]
// model Crew          → phaseAssignments PhaseAssignment[]
```
`assignedWorkerId` / `assignedWorker` permanecem (D2 — espelho do líder).

### 4.3 Invariantes
- Para qualquer fase com membros ativos, existe **exatamente 1** `PhaseAssignment`
  ativo com `role=lead`, e `phase.assignedWorkerId` **espelha** o `workerId` desse líder.
- Fase sem nenhum `PhaseAssignment` ativo → `assignedWorkerId = null` (pool / bandeja).
- Mudar o líder = transação que troca o `role` e atualiza `assignedWorkerId` no mesmo passo.

### 4.4 Migração + backfill
1. `prisma migrate dev --name phase_assignments` (criar enum, tabela, relações).
2. **Backfill** (script SQL na própria migração, idempotente):
   ```sql
   INSERT INTO phase_assignments (id, "phaseId", "workerId", role, "assignedAt", "assignedBy")
   SELECT gen_random_uuid(), p.id, p."assignedWorkerId", 'lead', now(), '<system>'
   FROM "ProjectPhase" p
   WHERE p."assignedWorkerId" IS NOT NULL
   ON CONFLICT ("phaseId","workerId") DO NOTHING;
   ```
   (usar um userId "sistema" real ou o `clientId`/admin do projeto; ajustar no script).
3. Regenerar tipos: `mcp__supabase-local__generate_typescript_types` (dev usa DB local — ver memória *Dev DB/Storage Split*; aplicar também no remoto).

---

## 5. Backend

### 5.1 Time tracking — relaxar guards (suporte multi-worker)
Arquivo: [time-tracking.service.ts](ox-backend/src/modules/time-tracking/time-tracking.service.ts)

- **Novo helper** `assertActivePhaseMember(phaseId, workerId): Promise<void>`:
  ```ts
  const m = await this.prisma.phaseAssignment.findFirst({
    where: { phaseId, workerId, removedAt: null },
    select: { id: true },
  });
  if (!m) throw new ForbiddenException('Worker não atribuído a esta fase');
  ```
- `startSession` (L39): trocar o check de `assignedWorker.user.id` por
  `assertActivePhaseMember(phaseId, worker.id)`. A sessão é criada com o **workerId do
  chamador** (não mais `phase.assignedWorker.id`). Resolver `worker` por `userId`.
- `appendSegment` (abrir segmento, L196-202): trocar
  `phase.assignedWorkerId !== session.workerId` por `assertActivePhaseMember(session.phaseId, session.workerId)`.
- `pauseWorkerSessionsForPhase` (L329) — mantém-se, agora chamada quando um **membro** é
  removido (soft-remove) para fechar o segmento aberto dele preservando o acumulado.
- `closeActiveSessions` (L309) — inalterada: ao `under_review`/`completed` fecha **todas**
  as sessões ativas da fase (de todos os membros). ✔️

### 5.2 Stats — wall-clock (união) + horas-homem
Arquivo: [stats.service.ts](ox-backend/src/modules/time-tracking/stats.service.ts) — reescrever `refresh`:

```ts
async refresh(phaseId: string): Promise<void> {
  const segments = await this.prisma.phaseTimeSegment.findMany({
    where: { session: { phaseId }, endedAt: { not: null } },
    select: { startedAt: true, endedAt: true, durationMs: true, session: { select: { workerId: true } } },
    orderBy: { startedAt: 'asc' },
  });

  // (a) horas-homem = soma (comportamento antigo, agora separado)
  const laborSumMs = segments.reduce((acc, s) => acc + (s.durationMs ?? 0n), 0n);

  // (b) wall-clock = união de intervalos [startedAt, endedAt] entre TODAS as sessões
  let wallClockMs = 0n;
  let curStart: number | null = null;
  let curEnd = 0;
  for (const s of segments) {              // já ordenado por startedAt
    const a = s.startedAt.getTime();
    const b = s.endedAt!.getTime();
    if (curStart === null) { curStart = a; curEnd = b; continue; }
    if (a <= curEnd) { curEnd = Math.max(curEnd, b); }     // overlap → estende
    else { wallClockMs += BigInt(curEnd - curStart); curStart = a; curEnd = b; }
  }
  if (curStart !== null) wallClockMs += BigInt(curEnd - curStart);

  const activeWorkerCount = new Set(segments.map(s => s.session.workerId)).size;
  const geofencePauseCount = await this.prisma.phaseTimeSegment.count({
    where: { session: { phaseId }, endReason: 'GEOFENCE_EXIT' },
  });

  await this.prisma.phaseTimeStats.upsert({
    where: { phaseId },
    create: { phaseId, totalActiveMs: wallClockMs, laborSumMs, activeWorkerCount, geofencePauseCount },
    update: { totalActiveMs: wallClockMs, laborSumMs, activeWorkerCount, geofencePauseCount },
  });
}
```
- `PhaseTimeStats` ganha `laborSumMs BigInt @default(0)` e `activeWorkerCount Int @default(0)`.
- **Retrocompat:** 1 worker → segmentos não se sobrepõem → `wallClockMs == laborSumMs == valor de hoje`.

### 5.3 `getTimeSummary` — breakdown por worker
Arquivo: [time-tracking.service.ts:372-403](ox-backend/src/modules/time-tracking/time-tracking.service.ts#L372-L403).
Estender o retorno com:
```ts
{
  totalActiveMs,            // = wall-clock (não infla)
  laborSumMs,              // horas-homem
  activeWorkerCount,
  isRunning, currentSegmentStartedAt, geofencePauseCount,
  perWorker: [{ workerId, name, avatarUrl, totalActiveMs, isRunning }]  // tempo individual
}
```
`listSessions` ([L405-422](ox-backend/src/modules/time-tracking/time-tracking.service.ts#L405-L422)) já traz worker — reusar para montar `perWorker`.

### 5.4 Atribuir/gerir equipe na fase (novos endpoints)
Novo serviço/método em `phases` (ou um sub-módulo `phase-assignments`). Endpoints sob o
controller de phases existente:

| Método | Rota | Ação |
|---|---|---|
| `POST` | `/projects/:projectId/phases/:phaseId/assign-crew` | Body `{ crewId, leadWorkerId? }`. Cria `PhaseAssignment(member)` para cada membro ativo da crew; define líder (`leadWorkerId` ou 1º membro); espelha `assignedWorkerId`; garante `ProjectAssignment` ativo de cada um (reusar lógica de [phases.service.ts:447-465](ox-backend/src/modules/phases/phases.service.ts#L447-L465)). |
| `POST` | `/projects/:projectId/phases/:phaseId/members` | Body `{ workerId, role? }`. Adiciona 1 worker à fase. |
| `DELETE` | `/projects/:projectId/phases/:phaseId/members/:workerId` | **Soft-remove** (`removedAt`); chama `pauseWorkerSessionsForPhase`; se era líder, promove outro membro (ou exige `leadWorkerId`). |
| `PATCH` | `/projects/:projectId/phases/:phaseId/lead` | Body `{ workerId }`. Troca o líder (transação D3/D2). |

Regras:
- Status do projeto deve estar em `ASSIGNABLE_PROJECT_STATUSES` (reusar conjunto do dispatch).
- Worker indisponível → pular (como em `assignCrewToProject`).
- Emitir eventos `worker.assigned_to_project` / `worker.removed_from_project` (notificações já existem).
- Invalidar cache `projects:list:` e dispatch (front via React Query).

### 5.5 Compatibilizar PATCH de fase existente
[phases.service.ts `updatePhaseForProject`](ox-backend/src/modules/phases/phases.service.ts#L398-L558):
quando o admin seta `assignedWorkerId` (caminho 1:1 atual), criar/atualizar o `PhaseAssignment`
correspondente como **lead** e remover (soft) assignments antigos que não sejam o novo líder
(no caso individual). Manter o comportamento de pausar a sessão do worker antigo (já existe, L517-525).
> **Limpeza:** remover os blocos `#region agent log` (fetch p/ 127.0.0.1:7725) ao mexer no arquivo
> ([L404-406](ox-backend/src/modules/phases/phases.service.ts#L404-L406) e [L472-474](ox-backend/src/modules/phases/phases.service.ts#L472-L474)) — são logs de sessão de debug.

### 5.6 Dispatch board — faixas de equipe + registro
Arquivo: [dispatch.service.ts `getBoard`](ox-backend/src/modules/dispatch/dispatch.service.ts#L72-L181).

Acrescentar ao retorno:
- `crews`: equipes da org (id, nome, membros com `{ workerId, name, avatarUrl }`).
- Incluir `assignments` (ativos) ao buscar phases: `include: { assignments: { where: { removedAt: null }, include: { worker: {...} } } }`.
- Classificação de cada fase para a UI:
  - **team** → tem `crewId` (mesma crew) nos assignments ativos **ou** > 1 membro ativo → vai para `phasesByCrew[crewId]`.
  - **individual** → exatamente 1 membro ativo sem crew → `phasesByWorker[workerId]` (como hoje).
  - **registro** → para cada `PhaseAssignment` com `removedAt != null` cujo worker tem sessão/tempo na fase: incluir em `phasesByWorker[workerId]` com flag `record: true`.
- DTO de fase no front ganha: `members: {workerId,name,avatarUrl,role}[]`, `crewId?`, `isTeam`, `record?`.

### 5.7 Evidências / inspeção — gating do líder
- `updateStatus` ([phases.service.ts:209-233](ox-backend/src/modules/phases/phases.service.ts#L209-L233)):
  transição para **`under_review`** passa a exigir que o worker seja o **líder** da fase
  (`PhaseAssignment role=lead` ativo) **ou** admin/inspector. Membros não-líderes recebem 403.
  `in_progress` continua liberado para qualquer membro (qualquer um pode iniciar o cronômetro).
- Upload de evidência ([evidence.service.ts](ox-backend/src/modules/phases/evidence.service.ts)):
  qualquer **membro ativo** pode subir (evidência de apoio). As evidências de **início/fim**
  são marcadas/produzidas pelo líder (gating é de UI no worker app — §7.2). Estender
  `assertEvidenceInUserOrg` para reconhecer membros da fase via `PhaseAssignment`
  (hoje só reconhece `assignedWorker` — [L414-419](ox-backend/src/modules/phases/evidence.service.ts#L414-L419)).

---

## 6. ox-admin — Dispatch (faixa de equipe)

> **UI:** invocar a skill `/frontend-design` antes de implementar (instrução global).

### 6.1 Dados
- [useDispatch.ts](ox-admin/lib/queries/useDispatch.ts): estender `DispatchBoard` com `crews`,
  `phasesByCrew`, e os campos novos de `DispatchPhase` (`members`, `crewId`, `isTeam`, `record`).
- Novos hooks: `useAssignCrewToPhase`, `useAddPhaseMember`, `useRemovePhaseMember`, `useSetPhaseLead`
  (com optimistic update no padrão do `useReassignPhase`).

### 6.2 Layout
[DispatchPage.tsx](ox-admin/components/features/dispatch/DispatchPage.tsx): acima das faixas de
workers, um grupo **"Equipes"** (colapsável) com uma faixa por crew, reusando o eixo de horas
([TimelineHourAxis](ox-admin/components/features/dispatch/WorkerRow.tsx#L249-L268)) e o mesmo
sistema de grid/drag (dnd-kit).
- Novo componente `CrewRow.tsx` (espelho de [WorkerRow.tsx](ox-admin/components/features/dispatch/WorkerRow.tsx)),
  droppable `crew-{crewId}`.
- [WorkersSidebar.tsx](ox-admin/components/features/dispatch/WorkersSidebar.tsx): seção de equipes
  com nome + contagem de membros.

### 6.3 Drag & drop
[handleDragEnd](ox-admin/components/features/dispatch/DispatchPage.tsx#L161-L278): quando o
`over` for `type: 'crew-row'`, chamar `useAssignCrewToPhase({ projectId, phaseId, crewId, scheduleTimes })`
em vez de `reassign`. Reusar `resolveTimelineDropPct`/`pctToScheduleTimes` para o horário.

### 6.4 Card de fase de equipe
[PhaseCard.tsx](ox-admin/components/features/dispatch/PhaseCard.tsx): quando `isTeam`, mostrar
**avatares empilhados** dos membros (coroa 👑 no líder) em vez de um só. Quando `record`,
estilo **tracejado/esmaecido** + tag "Registro" e o tempo individual do worker; não-arrastável
(ou arrastável para re-adicionar à equipe).

### 6.5 Modal de gestão da fase de equipe
[PhaseDetailModal.tsx](ox-admin/components/features/dispatch/PhaseDetailModal.tsx) ganha aba/seção
**"Equipe"**:
- lista de membros com seletor de **líder** (radio/coroa) → `useSetPhaseLead`;
- adicionar membro (busca de workers) / remover membro;
- breakdown de tempo: **duração da obra (wall-clock)**, **horas-homem**, e **tempo por worker**
  (consumir `getTimeSummary.perWorker`).
- [PhaseTimePanel](ox-admin/components/features/projects/PhaseTimePanel/) idem no detalhe do projeto.

---

## 7. ox-app-worker (Flutter)

### 7.1 Visibilidade da fase para membros
- Backend: [phases.service.ts `findByProject`](ox-backend/src/modules/phases/phases.service.ts#L33-L90)
  — o filtro `assignedToMe` (hoje `assignedWorkerId === worker.id`, L82-86) passa a incluir
  **membros ativos** (`PhaseAssignment.removedAt == null`).
- Worker app ([home_tab.dart](ox-app-worker/lib/features/home/home_tab.dart) e lista de fases):
  remover qualquer suposição de "1 fase = 1 worker"; a fase aparece para todos os membros.

### 7.2 Cronômetro (membros)
- [time_session_notifier.dart](ox-app-worker/lib/features/execution/time/notifiers/time_session_notifier.dart):
  **sem mudança estrutural** — cada device já abre sua própria sessão com o `workerUserId` logado.
  Só depende dos guards do backend relaxados (§5.1). Confirmar que `startSession` usa o worker do
  token, não o `assignedWorker` da fase.
- Mensagem de erro "Worker não atribuído" continua válida para quem não é membro.

### 7.3 Líder: evidências início/fim + submeter à inspeção
- A fase expõe `myRole` (`lead` | `member`) no payload.
- **Membro:** vê cronômetro + pode subir evidência de apoio; **não** vê "Concluir/Enviar para inspeção".
- **Líder:** vê os botões de **evidência de início**, **evidência de fim** e **"Enviar para inspeção"**
  (transição `under_review`). Backend reforça (§5.7) — UI só esconde.
- l10n: novas chaves em [app_*.arb](ox-app-worker/lib/l10n/) (pt/en/es/nl): `phaseTeamLeadBadge`,
  `phaseMemberCannotSubmit`, `phaseStartEvidence`, `phaseEndEvidence`, etc.

---

## 8. App Inspector
Impacto **mínimo**: a fila de inspeção continua recebendo fases em `under_review`. A única
diferença é que a submissão veio do **líder**. Garantir que a tela de detalhe mostre, se útil,
"equipe (N) — líder: <nome>".

---

## 9. i18n (ox-admin)
Novas chaves em [messages/{en,es,nl,pt}.json](ox-admin/messages/): `dispatch.teams`,
`dispatch.assignToCrew`, `phase.team`, `phase.lead`, `phase.member`, `phase.record`,
`phase.wallClock`, `phase.manHours`, `phase.perWorker`, `phase.changeLead`, `phase.addMember`,
`phase.removeMember`. (4 idiomas — padrão do repo.)

---

## 10. Retrocompatibilidade
- Fase de 1 worker: cria 1 `PhaseAssignment(lead)`; dispatch a mostra na faixa do worker como hoje;
  `totalActiveMs` (wall-clock) == valor atual. **Sem regressão.**
- Código legado lendo `assignedWorkerId` lê **o líder** — semântica preservada.
- Endpoints/headers existentes inalterados; tudo novo é aditivo.

---

## 11. Marcos (checklist)

- [x] **M1 — Schema & migração:** `PhaseAssignment` + enum + relações + `laborSumMs`/`activeWorkerCount`; migração + backfill; tipos regenerados.
- [x] **M2 — Stats wall-clock + man-hours:** reescrever `StatsService.refresh`; testes de união de intervalos.
- [x] **M3 — Guards multi-worker:** `assertActivePhaseMember` em `startSession`/`appendSegment`; sessão usa worker do token.
- [x] **M4 — Endpoints de equipe na fase:** assign-crew / add / remove(soft) / set-lead; compat do PATCH de fase; remover `#region agent log`.
- [x] **M5 — Gating do líder:** `under_review` só líder/admin/inspector; `assertEvidenceInUserOrg` reconhece membros.
- [x] **M6 — Dispatch board backend:** `crews`, `phasesByCrew`, classificação team/individual/registro.
- [x] **M7 — ox-admin dispatch UI:** faixa de equipe (`CrewRow`), drag→assign-crew, card com avatares/coroa, chip "registro".
- [x] **M8 — ox-admin modal de equipe:** gerir membros/líder + breakdown wall-clock/man-hours/por-worker.
- [x] **M9 — Worker app:** visibilidade para membros, `myRole`, gating de evidências início/fim + submissão (líder).
- [x] **M10 — Inspector + i18n + QA:** rótulos de equipe/líder; chaves 4 idiomas; testes E2E do cenário dos 4 pisos.

> Conforme preferência registrada: marcar ✅ cada marco no momento em que for implementado.

### Recomendações de modelo por marco

| Marco | Modelo | Estratégia de execução |
|---|---|---|
| M1–M3 | Sonnet | ✅ Concluídos |
| **M4** | Sonnet | Mecânico — criar endpoints/DTOs/service seguindo padrões existentes (`crews.service.ts`). Pode rodar junto com M6 no mesmo agente. |
| **M5** | Sonnet | Toca lógica de **autorização** (máquina de estados de fase + `assertEvidenceInUserOrg`). Rodar **separado** e revisar antes de mergear. |
| **M6** | Sonnet | Query building + classificação team/individual/registro. Independente de M4 — pode rodar em paralelo no mesmo agente que M4. |
| **M7** | Sonnet | UI dispatch (Next.js). Invocar skill `/frontend-design` antes de implementar (instrução global). |
| **M8** | Sonnet | Modal de equipe + breakdown de tempo. Também UI — idem `/frontend-design`. |
| **M9** | Sonnet | Flutter worker app. Sem mudança estrutural no notifier; foco em visibilidade da fase e gating de UI do líder. |
| **M10** | Sonnet | i18n + QA. Mecânico. |

> **Agrupamento recomendado:** M4 + M6 num agente (backend de escrita + leitura, independentes). M5 isolado para revisão de auth. M7 + M8 juntos (ambos UI admin). M9 sozinho (Flutter). M10 por último.

---

## 12. Casos de borda e riscos
- **Líder removido:** promover automaticamente o membro ativo mais antigo (ou bloquear pedindo `leadWorkerId`). Nunca deixar fase com membros mas sem líder.
- **Último membro removido:** `assignedWorkerId = null`; fase volta ao pool (bandeja).
- **Overlap de segmentos do mesmo worker** (não deveria ocorrer): o algoritmo de união trata naturalmente.
- **Sessões fantasma após remoção:** `pauseWorkerSessionsForPhase` fecha o segmento aberto; `appendSegment` passa a rejeitar (worker não é mais membro ativo). Já coberto pela lógica existente.
- **Concorrência ao trocar líder:** envolver troca de role + `assignedWorkerId` em `$transaction`.
- **Geofence indoor / sinal fraco:** comportamento inalterado (já tolera accuracy > 100 m em `startSession`).
- **Folha/custo:** `laborSumMs` (horas-homem) ≠ `totalActiveMs` (relógio) — deixar claro no UI qual alimenta pagamento (decisão futura; ver §14).

## 13. Testes
- **Unit (backend):** união de intervalos (1 worker == soma; N workers sobrepostos; N disjuntos; vazio); `assertActivePhaseMember`; troca de líder mantém invariante D2/D3.
- **Integração:** assign-crew cria N assignments + ProjectAssignments; soft-remove preserva tempo; só líder faz `under_review`.
- **E2E (cenário real):** projeto "piso", 4 workers via equipe, cada um inicia/para em horários sobrepostos → verificar que **wall-clock < soma** e que cada worker tem seu individual; líder envia início/fim e submete; membro não consegue submeter.
- **Flutter:** membro vê fase e cronômetro; membro não vê botão de inspeção.

## 14. Questões em aberto (decisões futuras)
1. **Pagamento/escrow:** o valor da fase (`amount`) com vários workers é dividido como? Por agora **não** alteramos escrow/contratos — só medição de tempo. Definir regra de rateio depois.
2. **Repositório de destino:** confirmar se esta feature vai para o repo de produção ou para o repo "futuro" (ver memória *Repositório Futuro*). Este plano assume o repo atual.
3. **Crew lane vs. obra:** se a mesma equipe estiver em obras diferentes no mesmo dia, a faixa lista as duas — confirmar se quer agrupamento adicional por obra dentro da faixa.
