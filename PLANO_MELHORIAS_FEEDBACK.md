# Plano de Melhorias — Feedbacks do Quadro

> Origem: tabela `Feedback` (Supabase). Snapshot de 2026-06-01 (inclui os feedbacks de hoje).
> Total: 29 feedbacks → **14 `done`**, **1 `dismissed`**, **1 teste (ignorar)**, **13 abertos acionáveis**.
> Todos os prints/anotações foram baixados e analisados visualmente. Marque ✅ cada item ao concluir.

## Visão geral / priorização

| # | Item | Área | Esforço | Estado |
|---|------|------|---------|--------|
| **BUG1** | "Fases sem worker" só aparecem na data agendada (deveriam ser o pool inteiro) | backend dispatch | M | ✅ |
| **BUG2** | Pedidos do worker não aparecem no app nem no admin | worker + admin + backend | ? (investigar) | ✅ |
| B1 | Filtro do mapa colapsado por padrão | ox-admin `/map` | XS | ✅ |
| A3 | Remover slider "Altura das linhas" do toolbar | ox-admin `/matching` | XS | ✅ |
| A6 | Remover dropdown "Obra" do modal "Editar fase" | ox-admin `/matching` | XS | ✅ |
| A2 | Botão "Nova Obra" no canto superior direito | ox-admin `/matching` | S | ✅ |
| W2 | Remover câmera da navbar na aba de compras + reproporcionar | ox-app-worker `/tools` | S | ✅ |
| D1 | Botão do assistente sobre a tela de execução de fase | ox-app-worker | XS (verificar) | ✅ |
| A1 | Mudar snap (15min↔1h) não deve reposicionar fases | ox-admin `/matching` | M | ✅ |
| A4 | Clicar numa obra (card sem fases) abre modal de edição | ox-admin `/matching` | M | ✅ |
| C1 | Mover abas do detalhe da obra p/ a direita; deixar só "Voltar" | ox-admin `/projects/[id]` | M | ✅ |
| A5 | Atribuição de obras sem fases = atribuição de fases (timeline) | ox-admin `/matching` | L | ✅ |

> **Nota de processo:** antes de iniciar a implementação de qualquer item de UI, invocar a skill `/frontend-design` (instrução global do projeto).

---

## Bugs funcionais (prioridade alta)

### BUG1 — "Fases sem worker" só aparecem na data agendada ✅
- **Feedbacks (`a3c697a1` + `7933f014`, duplicados):** "fases sem worker não aparece neste dia, só em dias anteriores" / "as fases sem workers estão aparecendo só nesta data".
- **Causa (confirmada no código):** a query de fases ([dispatch.service.ts:98-130](ox-backend/src/modules/dispatch/dispatch.service.ts#L98-L130)) só inclui fases com `scheduledStartAt = null` **ou** dentro da janela `[rangeStart, rangeEnd]`. Uma fase **sem worker mas com horário** só entra quando a data selecionada bate com o agendamento — por isso some nos outros dias. A bandeja "Fases sem worker" deveria ser um **pool global**, independente da data.
- **Solução:** incluir todas as fases sem worker independentemente da data — adicionar `{ assignedWorkerId: null }` ao `OR` da query (ou separar em 2 queries: atribuídas dentro da janela + todas as não atribuídas). Garantir que `unassignedPhases` ([dispatch.service.ts:152-162](ox-backend/src/modules/dispatch/dispatch.service.ts#L152-L162)) passe a refletir o pool completo.
- **Arquivos:** [dispatch.service.ts](ox-backend/src/modules/dispatch/dispatch.service.ts).
- **Esforço:** M.

### BUG2 — Pedidos do worker não aparecem (app nem admin) ✅
- **Feedback (`7a59ab80`):** "meus pedidos não estão aparecendo aqui, e nem no painel admin" (tela Workers Shopping → "Meus Pedidos", `/tools`).
- **Correção:** `resolveWorker()` em [requisitions.service.ts](ox-backend/src/modules/tools/requisitions.service.ts) aceita `user.id` ou `authId`; `userKey()` no controller. App worker: parse defensivo de `{ items }` vs array em [tool_requisitions_provider.dart](ox-app-worker/lib/features/shopping/tool_requisitions_provider.dart).
- **Esforço:** S.

---

## Quick wins

### B1 — Filtro do mapa colapsado por padrão ✅
- **Feedback (`f4fec19d`):** "POR PADRÃO ESTE FILTRO DEVE FICAR COLAPSADO" — print circula o botão "Filtros" (topo-esq. do mapa).
- **Causa:** [MapPageClient.tsx:38](ox-admin/app/[locale]/(dashboard)/map/MapPageClient.tsx#L38) → `useState(true)`.
- **Solução:** trocar para `useState(false)`. Opcional: persistir em `localStorage`.
- **Esforço:** XS (1 linha).

### A3 — Remover slider "Altura das linhas" do toolbar ✅
- **Feedback (`cb2edfe2`):** "REMOVA ESTE BOTÃO DA UI" — print confirma: o **slider de altura das linhas** (`Rows3` + `input range`), entre "Concluídas" e os botões de snap.
- **Solução:** remover o bloco [DispatchToolbar.tsx:264-278](ox-admin/components/features/dispatch/DispatchToolbar.tsx#L264-L278) e limpar props órfãs (`rowHeight`/`onRowHeightChange`) do toolbar.
- **Esforço:** XS.

### A6 — Remover dropdown "Obra" do modal "Editar fase" ✅
- **Feedback (`406be30a`):** "remova isto aqui, pode confundir o usuario" — print confirma: o seletor **"Obra"** no rodapé do modal *Editar fase* (permite mover a fase para outra obra).
- **Solução:** remover a seção "Obra" da UI ([PhaseDetailModal.tsx:266-285](ox-admin/components/features/dispatch/PhaseDetailModal.tsx#L266-L285)) e a lógica de mover obra associada (`targetProjectId`, `isMoving`, `changes.projectId` — [PhaseDetailModal.tsx:56-120](ox-admin/components/features/dispatch/PhaseDetailModal.tsx#L56-L120)).
- **Esforço:** XS.

### A2 — Botão "Nova Obra" no canto superior direito ✅
- **Feedback (`67bcdd35`):** seta do botão "+ Nova Obra" → canto superior direito.
- **Causa:** em `embedded`, "Nova Obra" é o **primeiro** item ([DispatchToolbar.tsx:137-145](ox-admin/components/features/dispatch/DispatchToolbar.tsx#L137-L145)).
- **Solução:** renderizar como **último** item (extremo direito) no modo `embedded`, ou slot próprio à direita no `Header`.
- **Esforço:** S.

### W2 — Remover câmera da navbar na aba de compras + reproporcionar ✅
- **Feedback (`31dff753`):** "retire o ícone da câmera dentro da aba de compras, deve reproporcionar compensando o tamanho da pílula do navbar já que a câmera não vai estar presente nesta tela" (print: seta para o FAB de câmera no centro da navbar).
- **Contexto:** o `_CameraFab` é desenhado sempre no shell, com um "gap" reservado na barra ([main_shell.dart:172,202-203,276+](ox-app-worker/lib/core/router/main_shell.dart#L200-L210); índice visual 2 é reservado p/ câmera, [main_shell.dart:31-39](ox-app-worker/lib/core/router/main_shell.dart#L31-L39)).
- **Solução:** quando o branch ativo for o de compras (`/tools`), ocultar o `_CameraFab` e remover o gap central, redistribuindo os itens da pílula para ocupar o espaço.
- **Arquivos:** [main_shell.dart](ox-app-worker/lib/core/router/main_shell.dart).
- **Esforço:** S.

### D1 — Botão do assistente sobre a tela de execução de fase ✅
- **Feedback (`15490001`):** "o botão do assistente deve flutuar por cima da tela de execução de fase também" (print: "CLICK" no card "EM EXECUÇÃO · coletar dados").
- **Estado:** confirmado no device — `AgentHost` no `MaterialApp.builder` ([app.dart:176](ox-app-worker/lib/app.dart#L176)) flutua também em `/execution/:phaseId`.
- **Ação:** marcar feedback `15490001` como `done` no quadro.
- **Ressalva:** o `pageBoundaryKey` envolve só o conteúdo do shell ([main_shell.dart:59-60](ox-app-worker/lib/core/router/main_shell.dart#L59-L60)); o print do modo feedback na execução pode sair errado.
- **Esforço:** XS (verificar) · S (corrigir print, se necessário).

---

## Médio porte

### A1 — Mudar o snap não deve reposicionar fases ✅
- **Feedback (`d857a5b6`):** "se o admin colocar em 15 em 15 min, quando for mudar para uma hora não deve mudar as posições das fases no grid" — print circula os botões de snap `1h 30m 15m 10m 5m`.
- **Investigar:** confirmar se a renderização de fases já agendadas usa `snapMinutes` (não deveria). O snap deve afetar **apenas** o destino de novos drops/reschedules.
- **Arquivos:** [WorkerRow.tsx](ox-admin/components/features/dispatch/WorkerRow.tsx), [lib/dispatch/timeline-math.ts](ox-admin/lib/dispatch/timeline-math.ts), [DispatchPage.tsx](ox-admin/components/features/dispatch/DispatchPage.tsx).
- **Esforço:** M.

### A4 — Clicar numa obra (card sem fases) abre modal de edição ✅
- **Feedback (`d9016436`):** "QUANDO CLICADO DEVE ABRIR UM MODAL PARA EDITAR AS COISAS DA OBRA" — print: card "Obra de Teste" (badge "Sem fases").
- **Contexto:** o `PhaselessProjectCard` é arrastável mas não clicável ([UnassignedPhasesPanel.tsx:220-274](ox-admin/components/features/dispatch/UnassignedPhasesPanel.tsx#L220-L274)).
- **Solução:** `onClick` no card → modal de edição da obra (título, cliente, local, prazo, status). Distinguir click de drag (limiar dnd-kit).
- **Esforço:** M.

### C1 — Mover abas do detalhe da obra para a direita; deixar só "Voltar" ✅
- **Feedback (`d0ccfc1a`):** elipse nas abas "Fases · Equipa · Pagamentos · Documentos · Detalhes" + seta apontando para a direita.
- **Contexto:** hoje `leading` = voltar + divisória + abas, juntos à esquerda ([projects/[id]/page.tsx:98-116](ox-admin/app/[locale]/(dashboard)/projects/[id]/page.tsx#L98-L116)).
- **Solução:** deixar só "Voltar" no `leading`; mover `ProjectTabBar` para o `trailing` (direita). Validar responsividade.
- **Esforço:** M.

---

## Grande porte

### A5 — Atribuição de obras sem fases = esquema de atribuir fases ✅
- **Feedback (`3ed130b0`):** "O ESQUEMA DE ATRIBUIÇÃO DE OBRAS SEM FASES DEVE SER IGUAL DE ATRIBUIR FASES" — print: obra arrastada da bandeja para a timeline do worker.
- **Solução aplicada:** drop na timeline → modal de confirmação ([AssignPhaselessProjectModal.tsx](ox-admin/components/features/dispatch/AssignPhaselessProjectModal.tsx)); `useAssignPhaselessProjectOnTimeline` faz matching + cria fase inicial + worker/horário.
- **Esforço:** L.

---

## Limpeza
- ✅ Descartar/excluir o feedback de teste `a58c9b0f` ("teste, não leve em consideração") — `dismissed` via `scripts/mark-plan-feedbacks-done.mjs`.
- ✅ Status `done`/`dismissed` no quadro Supabase **local** (Postgres `127.0.0.1:54322`) — `node scripts/mark-plan-feedbacks-done.mjs` em `ox-backend` (usa `.env.local` com `override: true`).
