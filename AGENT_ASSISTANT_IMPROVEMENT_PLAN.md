# Plano — Melhorias do Assistente OX (admin)

> Criado em 2026-05-30. Continuação de `ADMIN_AI_AGENT_PLAN.md` e `AGENT_MULTIMODAL_FEEDBACK_PLAN.md`.
> Marcar ✅ cada item à medida que for implementado.
> **Origem:** análise da conversa `24819b0b-5554-4194-ab6a-bddbcad8285e` ("com o que consegue me ajudar fale tudo", 2026-05-30 04:27→04:29).

## Problemas detetados na conversa
1. **🔴 Pedido não cumprido — "obra com mais mídia".** O agente chamou `list_projects` (que **não devolve contagem de mídia**), escolheu a obra com mais *fases* como proxy e gerou o relatório como se tivesse cumprido — **sem dizer que estava a assumir um critério**. Viola a regra do prompt *"assume um valor plausível… e diz numa linha o que assumiste"*.
2. **🟠 "Me mande por aqui mesmo" falhou.** O `generate_report` é **assíncrono** (`ProjectReport`: `status` PENDING→COMPLETED/FAILED, `fileUrl`), mas o agente disse *"está pronto"* sem confirmar e **não há tool para ir buscar o `fileUrl`/estado** — logo não consegue entregar nem o link.
3. **🟡 Idioma.** Operador escreve PT-BR; agente responde PT-PT (por design). Decisão de produto.

## Princípios (herdados)
- **Reusar serviços de domínio existentes** — toda tool chama o mesmo serviço que a UI usa.
- **chat == UI** — nada de lógica nova duplicada.
- **Entrega incremental** por fases independentes. Sem alteração de schema onde possível.

---

## Fase 1 — "Mídia por obra" (tornar o pedido respondível) 🔴 prioridade
Sem isto, o agente continuará a inventar o critério de "mais mídia".

### Backend
- [x] ✅ Estender `ProjectsService.findAll` para incluir contagem de mídia por obra: nº de `PhaseEvidence` (somado nas fases) **+** `ProjectEvidence`. Usar `_count` do Prisma (não carregar as evidências) — `ox-backend/src/modules/projects/projects.service.ts`.
- [x] ✅ Expor `mediaCount` no retorno da tool `list_projects` — [agent.tools.ts:200-214](ox-backend/src/modules/agent/agent.tools.ts#L200-L214).
- [x] ✅ Atualizar a `description` de `list_projects` para mencionar `mediaCount` (assim o modelo sabe que pode ordenar/filtrar por mídia) — [agent.tools.ts:186](ox-backend/src/modules/agent/agent.tools.ts#L186).
- [ ] *(Opcional)* Nova tool `list_project_media(projectId)` → devolve evidências (url, type, fase, data) reusando os dados que o `get_project_details`/`report.processor` já lê. Útil para "mostra-me as fotos da obra X".

### Verificação
- [ ] "gere um relatório da obra com mais mídia" → agente lista, ordena por `mediaCount`, escolhe a certa e **di-lo** ("a obra X tem N ficheiros, é a que tem mais").

---

## Fase 2 — Transparência do agente (system prompt) 🟠
Cobre a causa-raiz do problema 1: escolher em silêncio.

- [x] ✅ Reforçar no `SYSTEM_PROMPT` a regra de transparência: *quando o operador pede um critério que as tools **não conseguem medir** (ex.: "a que tem mais mídia" antes de existir `mediaCount`), diz numa linha que não consegues medir e qual o critério alternativo que vais usar — nunca escolhas em silêncio* — [agent.service.ts:33-36](ox-backend/src/modules/agent/agent.service.ts#L33-L36).
- [x] ✅ Acrescentar nota sobre relatórios assíncronos (ver Fase 3) — [agent.service.ts:62](ox-backend/src/modules/agent/agent.service.ts#L62).

---

## Fase 3 — Entregar o relatório no chat ("me mande por aqui") 🟠
Corrige o "está pronto" prematuro **e** a impossibilidade de entregar o relatório.

### Backend
- [x] ✅ Nova tool `get_report(reportId)` → devolve `{ status, progress, fileUrl, markdown }`. Quando `COMPLETED`, `markdown` = `[Abrir relatório](fileUrl)`; quando `PENDING`, devolve `progress`; quando `FAILED`, di-lo. Reusar/estender `ReportsService` (findOne/getStatus) — `ox-backend/src/modules/reports/`.
- [x] ✅ *(Opcional)* `get_report` aceitar `projectId` e devolver o **último** relatório da obra (conveniência).

### Prompt
- [x] ✅ Instruir: após `generate_report`, o relatório é **processado em background**; usar `get_report` para confirmar o estado real e só então devolver o link com o campo `markdown`. **Nunca afirmar "pronto" sem confirmar** (alinhado com a regra de não fingir ações).

### Frontend
- [x] ✅ Confirmar que o `RichText` do `AgentChat` renderiza o link do relatório (já renderiza os de `open_admin_page`) — sem mudança esperada. `ox-admin/components/features/agent/AgentChat.tsx`.

### Verificação
- [ ] Gerar relatório → "me mande por aqui" → agente chama `get_report`, espera/relê o estado e devolve `[Abrir relatório](url)` clicável no chat.

---

## Fase 4 — Idioma adaptativo *(opcional, decisão de produto)* 🟡
- [ ] Decidir: (a) manter PT-PT sempre (atual), ou (b) responder no português do operador (deteta PT-BR e adapta). Se (b), acrescentar 1 linha ao `SYSTEM_PROMPT` — sem código novo.
> **Decisão pendente** — mantém-se PT-PT (opção a) até decisão explícita de produto.

---

## Riscos / notas
- **Sem alteração de schema** nas Fases 1–3 (só leitura/contagem de relações `PhaseEvidence`/`ProjectEvidence`/`ProjectReport` já existentes) → não há o gotcha "tabela só no remoto".
- **Performance do `mediaCount`**: usar `_count` do Prisma, nunca carregar as evidências, para não inflar o `list_projects` (take: 50).
- **Relatório assíncrono**: `get_report` tem de tratar `PENDING`/`FAILED`; o `fileUrl` aponta para o Storage (local em dev `127.0.0.1:54321`, remoto em prod). Em dev, o link pode não ser alcançável fora da máquina — apenas informar, é esperado.
- **Custo/tokens**: nenhuma tool nova chama o modelo; são leituras de domínio (baixo risco).
- **Ordem sugerida**: Fase 1 → Fase 2 (resolvem o pedido principal) → Fase 3 (fecha o "me mande por aqui") → Fase 4 (opcional).
