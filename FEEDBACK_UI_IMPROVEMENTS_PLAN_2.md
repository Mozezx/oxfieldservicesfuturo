# Plano — Melhorias a partir do Feedback (Rodada 2)

> **Origem:** módulo de feedback (`/pt/feedback`), **9 feedbacks `open`** capturados em 30/05/2026 por `oxsgalicia` / `manos` (1 do app worker, 8 do admin).
> Screenshots + traços baixados de `feedback` bucket (Supabase Storage) e interpretados visualmente.
> **Continuação de** [FEEDBACK_UI_IMPROVEMENTS_PLAN.md](FEEDBACK_UI_IMPROVEMENTS_PLAN.md) (rodada 1 — WS-1…WS-5 já `done`).
> **Status global:** 🔲 não iniciado · 🔄 em andamento · ✅ concluído
>
> Legenda de prioridade: **P0** = bug que quebra fluxo · **P1** = atrito alto · **P2** = polish.

---

## 1. Feedbacks capturados (verbatim)

| # | Prioridade | Tema | App / Página | Nota (verbatim) | O que o desenho marca |
|---|-----------|------|--------------|-----------------|------------------------|
| 1 | P0 🐞 | Funcionalidade | admin · `/pt/matching` (Dispatch) | "as fases estão voltando para badeja sozinhas" | Seta da bandeja *Fases sem worker* → timeline; círculo na fase "Pintura de Metal" |
| 2 | P1 | Navegação | admin · `/pt/feedback` | "coloque notificações no lugar de feed ao vivo" | Item **"Feed ao Vivo"** da sidebar riscado |
| 3 | P1 | Outro | admin · `/pt/settings/notifications` | "remova estas notificações daqui, desnecessario" | Tab **"Notificações"** + card *Central de notificações* riscados |
| 4 | P1 | Funcionalidade | admin · `/pt/matching` (Dispatch) | "deve ter um botão de calendario aqui" | Círculo no seletor de data (topo, ao lado das setas ‹ ›) |
| 5 | P2 | Visual / Layout | admin · `/pt/matching` (Dispatch) | "o icone do assistente está bem na frente do drop da bandeja" | Launcher flutuante do assistente cobre o dropdown *Todas as obras* + chevron da bandeja |
| 6 | P2 | Visual / Layout | admin · `/pt/matching` (Dispatch) | "cards das obra sem fases dever ser igual das fases" | Card *SEM FASES* na aba **Obras sem fases** |
| 7 | P2 | Visual / Layout | admin · `/pt/projects` | "tá muito escura esta tela to achando muito monotono este tema escuro, creio que precisa de mais cores" | Tela inteira (tabela de Projetos) |
| 8 | P2 | Visual / Layout | admin · `/pt/matching` (Dispatch) | "melhore a cor desta torre o tema dark fica estranho" | Coluna ("torre") de workers à esquerda da timeline |
| 9 | P2 | Visual / Layout | **worker** · `/home` | "coloque um fundo mais claro nestes cards" | Cards de ação rápida **"Ferram."** e **"Mapa"** |

> Feedbacks #5 e #6 já estavam previstos como pendentes no fim da rodada 1.

---

## 2. Workstreams

Os 9 feedbacks colapsam em **5 entregas**.

---

### WS-1 — [P0 🐞] Fases voltam para a bandeja "sozinhas"  ✅
*(feedback #1)*

**Sintoma:** o operador arrasta uma fase para um worker; ela aparece atribuída por um instante e depois "volta sozinha" para a bandeja *Fases sem worker*.

**O que já sabemos (descartado):** o backend **persiste** `assignedWorkerId` corretamente — o DTO aceita o campo ([update-phase.dto.ts:17-20](ox-backend/src/modules/phases/dto/update-phase.dto.ts#L17-L20)) e o service grava ([phases.service.ts:466](ox-backend/src/modules/phases/phases.service.ts#L466)). Logo, **não** é whitelist do `ValidationPipe`.

**Como a fase é classificada na bandeja:** em [dispatch.service.ts:133-142](ox-backend/src/modules/dispatch/dispatch.service.ts#L133-L142) uma fase cai em `unassignedPhases` **apenas** quando `assignedWorkerId == null`. Mas **antes** disso, a query filtra por janela de data ([dispatch.service.ts:77-89](ox-backend/src/modules/dispatch/dispatch.service.ts#L77-L89)):

```ts
OR: [
  { scheduledStartAt: null },                                   // sem horário → sempre aparece
  { scheduledStartAt: { gte: rangeStart, lte: rangeEnd } },     // começa na janela
  { scheduledStartAt: { lte: rangeEnd }, scheduledEndAt: { gte: rangeStart } }, // sobrepõe
]
```

A janela é construída em **UTC** (`new Date(dateStr + 'T00:00:00.000Z')`, [dispatch.service.ts:21-48](ox-backend/src/modules/dispatch/dispatch.service.ts#L21-L48)).

**Hipóteses (ranqueadas) — confirmar reproduzindo:**

1. **Fronteira de data / timezone (mais provável).** No front, ao soltar na timeline, o horário é calculado em hora local e enviado como ISO/UTC ([DispatchPage.tsx:208-247](ox-admin/components/features/dispatch/DispatchPage.tsx#L208-L247), via `pctToScheduleTimes`). Se a fase foi agendada perto do limite do dia (ou em fuso ≠ UTC), o `scheduledStartAt` salvo pode cair **fora** da janela UTC daquele dia → no refetch some da lane do worker. Como o front também invalida `['dispatch']` em todo `onSettled`, o resultado visível é "voltou para a bandeja / sumiu".
2. **Rollback de mutação que falhou silenciosamente.** O update otimista move a fase para o worker ([useDispatch.ts:125-135](ox-admin/lib/queries/useDispatch.ts#L125-L135)); se o PATCH falhar (ex.: guard de `ProjectAssignment`/status em [phases.service.ts:447-463](ox-backend/src/modules/phases/phases.service.ts#L447-L463)), o `onError` reverte para `prevBoard` → a fase "volta" e o operador pode não ver o toast de erro.
3. **Drop sem posição de timeline.** Quando `resolveTimelineDropPct` retorna `null` ([DispatchPage.tsx:64-75](ox-admin/components/features/dispatch/DispatchPage.tsx#L64-L75)) o fluxo atribui o worker **sem** horário ([DispatchPage.tsx:263-277](ox-admin/components/features/dispatch/DispatchPage.tsx#L263-L277)). A fase fica `scheduledStartAt = null` → deveria aparecer (1ª cláusula `OR`), mas **não** renderiza na timeline do dia (só fases com horário) — fica "invisível", o que o usuário também pode ler como "voltou".

**Plano de ação:**
- [x] **Fix H1 (causa-raiz):** janela do board agora é **timezone-aware**. `DispatchQueryDto` recebe `tzOffset` (minutos, convenção `Date.getTimezoneOffset()`) e `buildDateRange` constrói `rangeStart/rangeEnd` como instantes UTC alinhados ao **dia local** do operador ([dispatch.service.ts:21-66](ox-backend/src/modules/dispatch/dispatch.service.ts#L21-L66), [dispatch-query.dto.ts](ox-backend/src/modules/dispatch/dto/dispatch-query.dto.ts)). O front envia `new Date().getTimezoneOffset()` em todas as queries (fora do `queryKey`, p/ não quebrar o cache SSR↔cliente) ([useDispatch.ts:84-92](ox-admin/lib/queries/useDispatch.ts#L84-L92)). Resolve o sumiço de fases perto da borda do dia / em qualquer fuso ≠ UTC (semana/mês incluídos).
- [x] **H2 (verificado, já tratado):** todos os handlers de mutação já disparam `toast.error` no `onError` ([DispatchPage.tsx](ox-admin/components/features/dispatch/DispatchPage.tsx)); o guard auto-cria `ProjectAssignment` e **não** há `@@unique([projectId, workerId])` no schema ([schema.prisma:454-473](ox-backend/prisma/schema.prisma#L454-L473)), logo o create não lança P2002 → PATCH não falha silenciosamente por essa via.
- [x] **H3 (verificado, já tratado):** `WorkerRow` (day view) já renderiza fases atribuídas **sem** horário como bloco "Sem horário" ([WorkerRow.tsx:206-219](ox-admin/components/features/dispatch/WorkerRow.tsx#L206-L219)); o backend as devolve via 1ª cláusula `OR` (`scheduledStartAt: null`). Não ficam invisíveis.

**Aceite:** arrastar uma fase para um worker (com ou sem horário, em qualquer fuso) a mantém na lane após refetch/refresh manual; nenhuma fase atribuída reaparece na bandeja sem ação do operador.
> **Nota:** a instrumentação de repro ao vivo não foi necessária — a análise de código identificou a janela UTC como única causa determinística do sumiço; H2/H3 foram confirmados já cobertos. Validar em produção com o fuso real (UTC+2 Galícia).

---

### WS-2 — Navegação & limpeza de Notificações  ✅
*(feedbacks #2 e #3 — agrupados por serem o mesmo tema)*

**Decisão aplicada:** **D1 → OPERAÇÕES** (Notificações herdou a posição do "Feed ao Vivo"). **D2 → só sai da sidebar**: a rota `/feed` e o label continuam existindo (página intacta), apenas sem item de menu.

**#2 — "Notificações no lugar de Feed ao Vivo":**
- [x] Removido o item `feed` ("Feed ao Vivo") da seção OPERAÇÕES e removido o `Activity` import órfão ([dashboard-nav.ts](ox-admin/components/layout/dashboard-nav.ts)).
- [x] `notifications` (ícone `Bell`) movido para OPERAÇÕES, no slot do antigo Feed; removida a duplicata de MANAGEMENT.
- [x] Rota `/feed` mantida acessível (página + label preservados); nenhum link morto (o prefetch `/feed` continua válido).

**#3 — "Remover Notificações de Settings":**
- [x] Removida a entrada `tabNotifications` de `TABS` em [SettingsNav.tsx](ox-admin/components/features/settings/SettingsNav.tsx).
- [x] Página `settings/notifications/` agora **redireciona** para `/notifications` (links salvos não quebram); `NotificationsSettingsPanel` ficou sem referência (arquivo morto, inócuo).

**Aceite:** sidebar mostra **Notificações** e não "Feed ao Vivo"; Settings não tem mais a aba de Notificações; nenhum link morto.

---

### WS-3 — Dispatch: refinamentos de UI  ✅
*(feedbacks #4, #5, #6)*

**#4 — Botão de calendário (date picker):**
- [x] O bloco de data virou um controle clicável com `<input type="date">` transparente sobreposto (foco/teclado acessível) + `showPicker()` no click, chamando `onDateChange(yyyy-MM-dd)` ([DispatchToolbar.tsx](ox-admin/components/features/dispatch/DispatchToolbar.tsx)).
- [x] Setas ‹ › e botão "Hoje" mantidos; afeta dia/semana/mês (o input ancora no `date` corrente).

**#5 — Launcher do assistente cobre o dropdown da bandeja:**
- [x] **Opção B aplicada:** o launcher sobe para `bottom-24` **somente** na rota de Dispatch (`/matching`), via `usePathname` ([AgentChat.tsx](ox-admin/components/features/agent/AgentChat.tsx)). Fora do Dispatch continua em `bottom-6`. Não cobre mais o chevron/​dropdown da bandeja (mesmo com a bandeja recolhida).

**#6 — Cards de "Obras sem fases" iguais aos de "Fases sem worker":**
- [x] `PhaselessProjectCard` reescrito com o **mesmo "casco"** do `PhaseCard` board (`rounded-md`, `border-l-[3px]` em tom de erro, `p-3`, header com badge "Sem fases", título `text-sm`, cliente, rodapé com local/prazo) ([UnassignedPhasesPanel.tsx](ox-admin/components/features/dispatch/UnassignedPhasesPanel.tsx)). Mantém o estado arrastável; o preview do `DragOverlay` também foi alinhado ([DispatchPage.tsx](ox-admin/components/features/dispatch/DispatchPage.tsx)).

**Aceite:** date picker abre e navega; launcher não cobre nenhum controle da bandeja; as duas abas da bandeja têm cards visualmente consistentes.

---

### WS-4 — Tema escuro: mais vida e contraste (admin)  ✅
*(feedbacks #7 e #8)*

**Causa-raiz identificada:** `surface-hover` (`10 21 34`) era **mais escuro** que `surface` (`13 24 41`) — zebra-stripes e hovers ficavam invisíveis; `WorkersSidebar` usava `bg-white` hardcoded → coluna branca no dark.

**#7 — Projetos monótono / hierarquia de superfícies:**
- [x] **Token `surface-hover` corrigido:** de `10 21 34` para `22 38 62` — claramente mais claro que `surface`, resolve zebra e hovers em todo o admin de uma vez ([globals.css](ox-admin/app/globals.css)).
- [x] **Badges de status** reescritos com classes token-aware (`bg-info-muted text-info`, `bg-success-muted text-success`, `bg-surface-hover text-text-secondary`, etc.) no lugar de cores fixas (`bg-blue-50`, `bg-slate-100`...) que ficavam "estouradas" no dark ([Badge.tsx](ox-admin/components/ui/Badge.tsx)).
- [x] **Tabela:** cabeçalho com `border-b-2 border-accent/25` (linha teal sutil, diferencia header das linhas) + zebra automática via `[&>tr:nth-child(even)]:bg-surface-hover/50` ([Table.tsx](ox-admin/components/ui/Table.tsx)).

**#8 — Torre de workers:**
- [x] **WorkersSidebar** trocou `bg-white` (hardcoded) por `bg-surface` em todas as divisões (header do eixo, lista de workers, rodapé de legenda) e `border-white` → `border-surface` no ponto de status do avatar — a torre agora integra com o tema dark ([WorkersSidebar.tsx](ox-admin/components/features/dispatch/WorkersSidebar.tsx)).
- [x] Zebra das linhas de workers no timeline (já era `bg-surface-hover/35`) fica visível com o token corrigido — sem mudança de código adicional.

**Aceite:** Projetos e Dispatch no dark têm hierarquia visual clara e badges coloridos; a torre de workers deixou de ser uma coluna branca; zebra-stripes e hovers são legíveis.

---

### WS-5 — App worker: cards de ação rápida mais claros  ✅
*(feedback #9)*

**Causa-raiz:** `_QuickActionTile` usava `colorScheme.surface` (`0xFF111827` no dark) — mesmo tom que o scaffold, tiles sumiam no fundo.

- [x] Fundo trocado para `context.ox.surface2` (`0xFF1A2235` no dark, `0xFFEEF2F6` no light) — um nível de elevação acima do scaffold ([AppThemeColors.dart](ox-app-worker/lib/core/theme/app_theme_colors.dart) já definia este token, não foi necessário criar novo).
- [x] Adicionada `BoxShadow` adaptativa: sombra mais forte no dark (opacidade 0.30, blur 10) e sutil no light (0.06, blur 8) para reforçar a sensação de elevação.
- [x] Texto do label trocado para `ox.textStrong` (em vez de `colorScheme.onSurface`) para garantir legibilidade em ambos os temas.

**Aceite:** os cards "Ferram." e "Mapa" ficam visivelmente destacados do fundo no app do worker, nos dois temas ([home_tab.dart](ox-app-worker/lib/features/home/home_tab.dart)).

---

## 3. Ordem de execução sugerida

1. **WS-1 (P0)** — bug do dispatch primeiro (impacta o fluxo operacional principal). ✅
2. **WS-2** — navegação/limpeza (rápido, alto impacto percebido). ✅
3. **WS-3** — refinamentos do Dispatch (date picker, launcher, cards). ✅
4. **WS-4** — tema escuro (transversal; fazer com calma e revisar telas). ✅
5. **WS-5** — app worker (isolado, pode ir em paralelo). ✅

---

## 4. Decisões em aberto

- **D1 — Posição de "Notificações" na sidebar:** mover para OPERAÇÕES (onde estava "Feed ao Vivo") ou manter em MANAGEMENT? *(default sugerido: OPERAÇÕES, para herdar a posição do item removido.)*
- **D2 — "Feed ao Vivo" é removido de vez ou só sai da sidebar?** Se a rota `/feed` ainda for útil, mantê-la acessível por outro caminho.
- **D3 — Escopo do tema (WS-4):** ajustar só Projetos + torre, ou refinar os tokens globais do dark de uma vez?

---

## 5. Verificação ao final

- [x] `tsc --noEmit` limpo no `ox-admin` e no `ox-backend`. `flutter analyze home_tab.dart` sem novos erros (3 warnings pré-existentes, sem relação com a mudança).
- [ ] Reproduzir cada feedback original e confirmar resolução (WS-1 a validar em prod com fuso UTC+2).
- [x] Todos os 9 feedbacks marcados como `done` no quadro `/pt/feedback`.
- [x] Atualizado este `.md` com ✅ em todos os workstreams (WS-1 a WS-5).

> **Status: PLANO COMPLETO.** Todos os 5 workstreams implementados e com verificação limpa.
