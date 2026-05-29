# Plano: Tela de Dispatch Console no `ox-admin`

> Referência visual: `C:\Users\Mozzy\Documents\projetos\ox-field-service\ox-field-services\ox-field-services-empresas\dispatch_scheduling_console\` (`code.html` + `screen.png`)
>
> Objetivo: replicar o **Dispatch Scheduling Console** dentro do `ox-admin` atual, facilitando atribuir worker e trocar workers de **fases** (não do projeto inteiro).

---

## 0.0 Substitui a tela de Matching atual

O Dispatch Console **substitui** a tela atual de `/matching` (lista de projetos "Aguardando worker / Correspondidos / Em execução" com cards [MatchingIndexPage](ox-admin/app/[locale]/(dashboard)/matching/page.tsx)):

- **Rota**: reutilizar `/matching` (sem criar `/dispatch` paralela) — todos os links/bookmarks atuais continuam funcionando
- **Label no menu**: trocar `'matching'` por `'dispatch'` (ou manter o label "Matching" em PT/ES e só mudar conteúdo, a definir com UX). Recomendo **renomear visualmente para "Dispatch"** mantendo a rota `/matching` por compatibilidade
- **O que sai**: o grid de cards de projetos da `MatchingIndexPage` é substituído pelo board com sidebar de workers + painel de fases sem worker
- **O que fica**: a subrota `/matching/[projectId]` continua viva — é o fluxo de **candidatos** (escolher worker para o **primeiro** assignment do projeto, status `submitted` → `matched`). O Dispatch só atua **depois** do projeto entrar em `matched` (quando há contrato/fases). Adicionar uma faixa/aviso no topo do Dispatch: "N projetos aguardando primeiro worker → ir para matching de candidatos" linkando para a lista filtrada
- **Stats do topo (14 elegíveis / 0 aguardando / 9 correspondidos / 5 em execução)**: manter como tira de KPIs compacta acima do board, mas clicáveis para filtrar o board por status

---

## 0. Premissa central: atribuição é por FASE, não por projeto

No sistema atual o mais funcional é a **atribuição de fases (`ProjectPhase`)** ao invés do projeto inteiro:

- `ProjectPhase.assignedWorkerId` é o que efetivamente determina quem executa o trabalho
- A mutação `PATCH /projects/:projectId/phases/:phaseId` com `{ assignedWorkerId }` já existe e é o caminho usado em [PhaseTimeline.tsx:62](ox-admin/components/features/projects/PhaseTimeline.tsx#L62) via [usePatchProjectPhase](ox-admin/lib/queries/useProjects.ts#L296)
- `ProjectAssignment` (projeto ↔ worker) continua existindo como **registro agregado** (quem está envolvido no projeto), mas **NÃO é o eixo do dispatch**
- Um projeto pode ter várias fases atribuídas a workers diferentes, e o dispatch precisa mostrar/permitir isso

**Consequência no design:**
- 1 card no dispatch = 1 **fase** (não 1 projeto)
- "Unassigned" = fases com `assignedWorkerId: null` em projetos ativos
- Drag entre workers = `PATCH .../phases/:phaseId { assignedWorkerId: novoWorker }`
- Drag para "Unassigned" = `PATCH .../phases/:phaseId { assignedWorkerId: null }`
- O card mostra `#OS-XXXX` (id curto do projeto) + nome da fase + cliente, para o operador entender contexto
- Fases da mesma obra podem aparecer em linhas de workers diferentes simultaneamente

---

## 1. Resumo da referência

A tela de referência é um **scheduling console com timeline horizontal**:

- **Sidebar esquerda**: lista de técnicos (avatar, skills, status online) + painel inferior de "Unassigned Orders" arrastáveis
- **Área principal**: grid horário (08h–19h) com 1 linha por técnico e cards de ordens posicionados por hora, coloridos por status (Scheduled / In Progress / Completed)
- **Toolbar superior**: navegação Hoje / Day / Week / Month + filtros (Zone, Skill) + legenda de cores
- **Interação chave**:
  - Arrastar ordem → para linha de outro worker = **reassign**
  - Arrastar de "Unassigned" → para um worker = **atribuir**
  - Arrastar para "Unassigned" = **desatribuir**

---

## 2. Gap atual no projeto

O backend tem o necessário para *atribuição por fase*, mas **falta a dimensão temporal**:

- ✅ `ProjectPhase.assignedWorkerId` + `PATCH /projects/:projectId/phases/:phaseId` ([usePatchProjectPhase](ox-admin/lib/queries/useProjects.ts#L296)) — **caminho primário de mutação no dispatch**
- ✅ `ProjectAssignment` (projeto ↔ worker, role) + endpoints `POST/DELETE /projects/:id/assignments` — usado para registrar quem participa do projeto; ainda útil como contexto/auditoria
- ✅ `useProjectAssignments`, `useAssignProjectWorker`, `useUnassignProjectWorker`, `useWorkersPicker`
- ❌ **Não existe `scheduledStartAt` / `scheduledEndAt`** em `ProjectPhase`. Só há `Project.deadline` (1 data) e `PhaseTimeSession.startedAt/endedAt` (execução real, não plano)
- ❌ Não há endpoint "dispatch board do dia" agregando **fases** por worker + fases sem worker
- ❌ Não há campo de zona/região no Project

### Regra a respeitar: sincronia `ProjectAssignment` ↔ `assignedWorkerId`
Quando o dispatch atribui a fase a um worker novo, esse worker pode ainda não estar em `ProjectAssignment` do projeto. Decisões possíveis:
- **(A)** O backend cria `ProjectAssignment` automaticamente ao detectar nova fase atribuída a worker não-listado (recomendado — UX limpa).
- **(B)** O frontend faz 2 chamadas (ensure assignment + patch phase) — mais frágil.

Plano adota **(A)**: estender `PATCH /projects/:projectId/phases/:phaseId` (ou a service por trás) para garantir `ProjectAssignment` ativo no worker; ao desatribuir uma fase, **não** remover o assignment do projeto automaticamente (outras fases podem usar).

---

## 3. Decisão de escopo

Duas versões — começar pela MVP e evoluir:

### Versão A — MVP "Phase Dispatch Board" (sem migração de schema)
Funciona com os dados existentes. **Cards = fases**. Em vez de eixo de horas, usar **lista vertical por worker** (ou colunas Manhã/Tarde/Noite). Drag-and-drop de fases entre workers e do "pool de fases sem worker" — cobre o objetivo principal.

### Versão B — Timeline completa de fases (com migração)
Igual à referência: eixo horário + cards de **fases** posicionados por `scheduledStartAt`/`scheduledEndAt`. Requer adicionar esses campos em `ProjectPhase` e endpoint de board com filtragem por intervalo.

**Recomendado**: implementar Versão A primeiro (rápido e cobre "atribuir/trocar worker"), depois Versão B.

---

## 4. Plano detalhado — Versão A (MVP)

### 4.1 Backend (`ox-backend`)

- [ ] **Novo endpoint `GET /dispatch?date=YYYY-MM-DD`** em módulo novo `dispatch/`:
  - Retorna `{ workers: [...], phasesByWorker: { [workerId]: Phase[] }, unassignedPhases: [...] }`
  - **Workers**: todos com `available: true`, com `user.name`, `avatarUrl`, `skills`, status
  - **`phasesByWorker`**: `ProjectPhase` agrupadas por `assignedWorkerId`, filtradas por:
    - `project.status ∈ { matched, contract_signed, active_escrow, in_execution, closing }`
    - `phase.status ∈ { pending, in_progress, in_review, rework_needed }` (não trazer `done`/`approved` por padrão; flag de query opcional)
    - Cada phase carrega `{ id, name, order, status, projectId, project: { id, title, location, status, deadline, client.name }, amount }`
  - **`unassignedPhases`**: mesmas regras de filtro, porém `assignedWorkerId IS NULL`
  - Reuso: queries parecidas em `projects.service.ts`

- [ ] **Estender mutação de fase para garantir `ProjectAssignment`**:
  - Em `projects.service.ts` (handler do `PATCH .../phases/:phaseId`): quando `assignedWorkerId` muda para um worker que **não** tem `ProjectAssignment` ativo no projeto, criar um automaticamente com `role: field_worker` e `assignedBy = adminUserId`
  - Não remover assignments ao desatribuir fase (outras fases podem depender)

- [ ] **Reaproveitar endpoint existente** como mutação primária do dispatch:
  - `PATCH /projects/:projectId/phases/:phaseId` com `{ assignedWorkerId: string | null }` ([usePatchProjectPhase](ox-admin/lib/queries/useProjects.ts#L296))
  - "Trocar worker da fase" = 1 chamada (PATCH com novo `assignedWorkerId`) — atômico no DB
  - "Desatribuir fase" = PATCH com `assignedWorkerId: null`

- [ ] Registrar `DispatchModule` em [app.module.ts](ox-backend/src/app.module.ts)

### 4.2 Frontend (`ox-admin`)

- [ ] **Substituir o conteúdo da rota `/matching`** — editar [ox-admin/app/[locale]/(dashboard)/matching/page.tsx](ox-admin/app/[locale]/(dashboard)/matching/page.tsx) para renderizar `<DispatchPage />` em vez do grid de projetos atual
  - Manter `[projectId]/page.tsx` intacto (fluxo de candidatos do primeiro matching)
  - Manter `useProjects()` apenas para a faixa "N projetos `submitted` aguardando primeiro worker" no topo
- [ ] Atualizar o item de menu em [dashboard-nav.ts:78](ox-admin/components/layout/dashboard-nav.ts#L78):
  - Trocar ícone `GitMerge` por `CalendarClock` (ou `LayoutGrid`) do `lucide-react`
  - Trocar `labelKey: 'matching'` por `labelKey: 'dispatch'` (manter `href: '/matching'`)
  - Atualizar `DashboardNavLabelKey` adicionando `'dispatch'` e removendo/depreciando `'matching'`

- [ ] **Hook `useDispatch(date)`** em `ox-admin/lib/queries/useDispatch.ts`
  - `useQuery(['dispatch', dateISO], () => api.get('/dispatch', { params: { date } }))`
  - Hook auxiliar `useReassignPhase()` que envolve `usePatchProjectPhase` aceitando `{ projectId, phaseId, workerId | null }` e invalida `['dispatch']` + `['projects', projectId]`
  - Adicionar invalidação `['dispatch']` no `onSettled` de `usePatchProjectPhase` ([useProjects.ts:296](ox-admin/lib/queries/useProjects.ts#L296)) e dos hooks de assignment existentes

- [ ] **Componentes** em `ox-admin/components/features/dispatch/`:
  - `DispatchPage.tsx` — layout 2 colunas (sidebar 320px + main)
  - `DispatchToolbar.tsx` — botão Today, prev/next day, search global, filtro de skill (multi-select), filtro de status de fase
  - `WorkersSidebar.tsx` — lista de workers (avatar/skills/status); busca por nome; cada item é **drop target** (dnd-kit) para receber fases
  - `UnassignedPhasesPanel.tsx` — fases sem worker (drag source) + drop target para desatribuir
  - `WorkerRow.tsx` — linha do worker com cards das **fases** atribuídas a ele (drop target + cards são drag sources)
  - `PhaseCard.tsx` — card representando 1 fase:
    - Header: `#OS-XXXX · Fase N` (curto do projectId + `phase.order`)
    - Nome da fase, nome do cliente, localização
    - Badge de status da fase (`pending`, `in_progress`, `in_review`, `rework_needed`)
    - Cor da borda esquerda por status da fase:
      - `pending` → amber (Scheduled)
      - `in_progress` → sky (In Progress)
      - `in_review` → indigo
      - `rework_needed` → red
      - `done`/`approved` → emerald (Completed) — só se filtro ligado
  - `ReassignPhaseModal.tsx` — confirmação ao arrastar entre workers ("Mover fase 'Instalação' de Maria para João?")

- [ ] **Drag-and-drop**: usar `@dnd-kit/core` (instalar)
  - `DndContext` → handlers `onDragStart`, `onDragEnd`
  - Em `onDragEnd` (todas as ações = 1 PATCH na fase):
    - Source = `unassigned` + target = workerId → `patchPhase({ assignedWorkerId: workerId })`
    - Source = workerA + target = workerB → `patchPhase({ assignedWorkerId: workerB })` (1 chamada, atômica)
    - Source = worker + target = `unassigned` → `patchPhase({ assignedWorkerId: null })`
  - **Optimistic update**: atualizar cache de `['dispatch', date]` antes do request, rollback no erro (padrão já usado em [useProjects.ts:296](ox-admin/lib/queries/useProjects.ts#L296))
  - Validar `project.status ∈ ASSIGNMENT_ALLOWED_STATUSES` e `phase.status` permitir reatribuição (ex.: não permitir mexer em fase `done`/`approved`) antes do drop

- [ ] **Estilização**: usar classes do projeto (`bg-surface`, `border-border`, `text-text-primary`, etc.) — manter consistência com Card/Button existentes em vez de copiar literal as cores do mock (`#121617` etc.)

### 4.3 i18n

- [ ] Adicionar bloco `"dispatch": { ... }` em `messages/{en,pt,es,nl}.json`:
  - Título da página, "Today", "Day/Week/Month", filtros, "Unassigned Phases"
  - Confirmações de reassign, estados vazios, erros
  - Faixa "N projetos aguardando primeiro worker" com link para fluxo de candidatos
- [ ] Atualizar `nav.matching` → adicionar `nav.dispatch` em 4 idiomas (manter `nav.matching` se ainda houver referência em outro lugar — `git grep` para confirmar)

### 4.4 Testes manuais

- [ ] Rodar `ox-admin` (Next.js) + `ox-backend` (Nest); verificar:
  - Lista carrega workers + suas **fases** + fases sem worker
  - **Fases da mesma obra** aparecem corretamente em workers diferentes
  - Drag de fase unassigned → worker atribui (refetch confirma; `ProjectAssignment` criado se ainda não existir)
  - Drag de fase entre workers troca (1 PATCH atômico, optimistic)
  - Drag de fase para unassigned remove o `assignedWorkerId` (mas mantém o `ProjectAssignment` do projeto)
  - Mudança de data mantém filtros
  - Fase em `done`/`approved` ou projeto fora de `ASSIGNMENT_ALLOWED_STATUSES` bloqueia drop com feedback visual
  - Lead worker do contrato (sincronizado por [syncLeadWorkerFromContract](ox-backend/src/modules/assignments/assignments.service.ts#L176)) continua íntegro após reatribuições de fase

---

## 5. Plano detalhado — Versão B (Timeline completa de fases, após MVP)

- [ ] **Migração Prisma** em `ProjectPhase`:
  ```prisma
  scheduledStartAt DateTime?
  scheduledEndAt   DateTime?
  @@index([scheduledStartAt])
  @@index([assignedWorkerId, scheduledStartAt])
  ```
- [ ] DTO `PATCH /projects/:projectId/phases/:phaseId` aceita `scheduledStartAt`/`scheduledEndAt` (validação: end > start)
- [ ] Endpoint `GET /dispatch?date=…&view=day|week|month` agrupa **fases** por worker no intervalo, baseado em `scheduledStartAt`
- [ ] **Grid horário** no frontend: cada `WorkerRow` recebe fases e renderiza `PhaseCard` posicionado absolutamente por `(start - 08:00) / 12h * 100%`
- [ ] **Indicador "now"**: linha vertical em `accent` na hora atual
- [ ] **Drag horizontal para reagendar**: arrastar lateralmente reescreve `scheduledStartAt` da fase (mantém duração); drop em outra row muda worker + horário juntos
- [ ] **Resize handles** nas bordas dos cards para mudar duração (`scheduledEndAt`)
- [ ] **Conflito de horário**: destacar overlap entre 2 fases atribuídas ao mesmo worker no mesmo intervalo

---

## 6. Dependências novas a instalar (`ox-admin`)

- `@dnd-kit/core`
- `@dnd-kit/sortable` (opcional — para reordenar dentro da mesma row)
- `date-fns` (se ainda não estiver) — para navegação de datas

---

## 7. Arquivos a criar

```
ox-admin/lib/queries/useDispatch.ts
ox-admin/components/features/dispatch/DispatchPage.tsx
ox-admin/components/features/dispatch/DispatchToolbar.tsx
ox-admin/components/features/dispatch/WorkersSidebar.tsx
ox-admin/components/features/dispatch/UnassignedPhasesPanel.tsx
ox-admin/components/features/dispatch/WorkerRow.tsx
ox-admin/components/features/dispatch/PhaseCard.tsx
ox-admin/components/features/dispatch/ReassignPhaseModal.tsx

ox-backend/src/modules/dispatch/dispatch.module.ts
ox-backend/src/modules/dispatch/dispatch.controller.ts
ox-backend/src/modules/dispatch/dispatch.service.ts
ox-backend/src/modules/dispatch/dto/dispatch-query.dto.ts
```

## 8. Arquivos a modificar

- [ox-admin/app/[locale]/(dashboard)/matching/page.tsx](ox-admin/app/[locale]/(dashboard)/matching/page.tsx) — **substituir conteúdo** por `<DispatchPage />` (mantém faixa para projetos `submitted`)
- [ox-admin/components/layout/dashboard-nav.ts](ox-admin/components/layout/dashboard-nav.ts) — trocar `labelKey: 'matching'` por `'dispatch'`, atualizar ícone
- [ox-admin/messages/pt.json](ox-admin/messages/pt.json) + es/en/nl — strings novas + `nav.dispatch`
- [ox-admin/lib/queries/useProjects.ts](ox-admin/lib/queries/useProjects.ts) — invalidar `['dispatch']` em `usePatchProjectPhase.onSettled`
- [ox-admin/lib/queries/useAssignments.ts](ox-admin/lib/queries/useAssignments.ts) — invalidar `['dispatch']` em assign/unassign
- [ox-backend/src/modules/projects/projects.service.ts](ox-backend/src/modules/projects/projects.service.ts) — no PATCH de fase, garantir `ProjectAssignment` ativo quando `assignedWorkerId` muda para worker novo
- [ox-backend/src/app.module.ts](ox-backend/src/app.module.ts) — registrar `DispatchModule`
- [ox-admin/package.json](ox-admin/package.json) — adicionar `@dnd-kit/core`

---

## 9. Marcos de entrega

- [ ] **M1** — Backend: endpoint `GET /dispatch` retornando workers + `phasesByWorker` + `unassignedPhases`
- [ ] **M2** — Backend: ajustar PATCH de fase para garantir `ProjectAssignment` ao reatribuir
- [ ] **M3** — Frontend: rota `/dispatch` + nav item + layout estático (sem drag) lendo do hook
- [ ] **M4** — Drag-and-drop fase unassigned → worker (PATCH `assignedWorkerId`)
- [ ] **M5** — Drag-and-drop fase entre workers + fase → unassigned, com optimistic update
- [ ] **M6** — Toolbar: navegação de data + filtro por skill + filtro por status de fase + busca
- [ ] **M7** — i18n completo (4 idiomas) + estados vazios/erro
- [ ] **M8** — Testes manuais ponta-a-ponta + ajustes finos de UX
- [ ] **M9** *(Versão B)* — Migração `scheduledStartAt/EndAt` em `ProjectPhase` + grid horário + reagendar/resize por drag

---

## 10. Riscos e dúvidas em aberto

- **Definição de "Unassigned"**: fases com `assignedWorkerId IS NULL` em projetos ativos. Mais natural que "projeto sem assignment" porque reflete o trabalho realmente livre.
- **Swap atômico**: como é 1 PATCH só na fase, **não há risco de inconsistência** (ao contrário de mexer em `ProjectAssignment` em 2 passos).
- **Criação automática de `ProjectAssignment`**: quando se atribui fase a worker fora do projeto, criar assignment com `role: field_worker`. Lead permanece do contrato — não sobrescrever.
- **Múltiplas fases por worker**: 1 worker pode ter N fases no mesmo dia/projeto — sidebar/row precisa scrollar bem.
- **Fases concluídas**: por padrão não aparecem no board (`done`/`approved`). Toggle "mostrar concluídas" como flag de query.
- **Filtro por "Zone"**: o schema atual não tem campo de zona. Derivar de `Project.location` (string) ou postergar até decidir um campo dedicado.
- **Status "online" dos workers**: schema só tem `available: boolean`. Ponto verde/cinza reflete esse campo.
- **Performance**: com muitas fases visíveis, considerar virtualização (`react-virtuoso`) na Versão B.
- **Conflito com PhaseTimeline existente**: a página de detalhe de projeto já reatribui fases ([PhaseTimeline.tsx:62](ox-admin/components/features/projects/PhaseTimeline.tsx#L62)). Ambas devem invalidar `['dispatch']` para manter consistência cross-screen.
