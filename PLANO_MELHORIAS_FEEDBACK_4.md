# Plano de Melhorias — Feedbacks do Quadro (Lote 4)

> Origem: tabela `Feedback` (Supabase **local**, `127.0.0.1:54322`). Snapshot de **2026-06-03** + adendo da tarde do mesmo dia (W1, P3).
> Continuação de [PLANO_MELHORIAS_FEEDBACK.md](PLANO_MELHORIAS_FEEDBACK.md) (lote 1 ✅), [PLANO_MELHORIAS_FEEDBACK_2.md](PLANO_MELHORIAS_FEEDBACK_2.md) (lote 2 ✅) e [PLANO_MELHORIAS_FEEDBACK_3.md](PLANO_MELHORIAS_FEEDBACK_3.md) (lote 3 — BUG1–BUG7, S1–S3, M1–M4, N1–N3 ✅).
> Total no quadro: **78 feedbacks → 67 `done`, 2 `dismissed`, 9 abertos acionáveis** (cobertos abaixo).
> **Estado (2026-06-03):** **T1 implementado (✅)** — redesign completo do workspace de Ferramentas/Catálogo (aguarda validação visual antes de marcar `done` no quadro). Demais itens abertos: C1, C2, T2, P1, P2, P3, D1, **W1**.
> `T1` (Ferramentas) era o **L1 que ficou pendente do lote 3**. **W1** (app worker) e **P3** (painel de tempo) são adendo da tarde de 03/06; os demais são de 02–03/06.
> Todos os prints/anotações (`shot` + overlay `draw`) foram baixados e compostos para confirmar visualmente o elemento. Marque ✅ cada item ao concluir.

> **Nota de processo:** antes de iniciar a implementação de **qualquer item de UI**, invocar a skill `/frontend-design` (instrução global do projeto).

---

## Legenda
- **App:** 🟦 `ox-admin` (web) · 🟩 `ox-app-worker` (Flutter)
- **Esforço:** `XS` (1 alteração) · `S` (poucas horas) · `M` (meio dia) · `L` (≥1 dia / cross-stack)

## Visão geral / priorização

| # | Item | App | Página | Esforço | Estado |
|---|------|-----|--------|---------|--------|
| **C1** | Criar cobrança via **wizard de modais em sequência** (não tela com form gigante) | 🟦 | `/invoices` | L | ⬜ |
| **C2** | Redesign **profissional** do formulário de cobrança (some com C1) | 🟦 | `/invoices/new` | M | ⬜ |
| **T1** | Redesign UX de **Ferramentas + Catálogo** (cards quebrados, "em uso" vazio, painel Categorias apertado) | 🟦 | `/tools` + `/store-worker/catalog` | L | ✅ |
| **T2** | **Ocultar links** do sidebar: Tool Inventory/Checkouts + seção MARKETPLACE | 🟦 | sidebar | S | ⬜ |
| **P1** | Trocar de lugar o **dropdown do projeto** ↔ a **navbar de abas** no header | 🟦 | `/projects/:id` | S | ⬜ |
| **P2** | **Lápis para editar o orçamento** inline na aba Detalhes | 🟦 | `/projects/:id` | S | ⬜ |
| **P3** | Reorganizar painel de tempo: **STATE/WORKER abaixo** de Total active/Geofence + **mapa acima** | 🟦 | `/projects/:id` | S–M | ⬜ |
| **D1** | **Congelar** Responsável + Agendamento no modal de fase **concluída** | 🟦 | `/matching` | S | ⬜ |
| **W1** | Pull-to-refresh em **Meus Pedidos** (loja) faz os pedidos sumirem | 🟩 | Workers Shopping | S | ⬜ |

> **Temas dominantes:**
> - **Cobranças (C1+C2):** o mesmo fluxo. Hoje o botão "New invoice" navega para `/invoices/new`, uma tela única e longa ([CreateInvoiceForm.tsx](ox-admin/components/features/invoices/CreateInvoiceForm.tsx), já densificada no M4 do lote 3). O pedido é torná-lo um **stepper em modais** + visual profissional. Resolver os dois juntos.
> - **Ferramentas/nav (T1+T2):** ambos saíram de `/tools` — uma é o redesign da página, a outra é enxugar o sidebar. Independentes, mas é o mesmo contexto de "limpar o /tools".
> - **Header do projeto (P1+P2):** ambos vivem em [projects/[id]/page.tsx](<ox-admin/app/[locale]/(dashboard)/projects/[id]/page.tsx>) — um mexe no `Header`, o outro na aba Detalhes. Fazer no mesmo PR.

---

## 🟣 Cobranças — wizard de modais + redesign

### C1 — Criar cobrança via wizard de modais em sequência ⬜
- **Feedback (`71274891`):** "quando clicar em criar cobrança deve aparecer **modais em sequência** ao invés de ir para uma tela com um formulário gigante" — `/en/invoices` (🟦). Print: botão **"+ New invoice"** circulado no topo da lista.
- **Diagnóstico:** o botão é um `<Link href="/invoices/new">` ([invoices/page.tsx:92-97](<ox-admin/app/[locale]/(dashboard)/invoices/page.tsx#L92-L97>)) que abre a página [invoices/new/page.tsx](<ox-admin/app/[locale]/(dashboard)/invoices/new/page.tsx>) renderizando o `CreateInvoiceForm` inteiro de uma vez. O usuário quer um **fluxo guiado por passos** num modal.
- **Ação:** trocar o `<Link>` por um botão que abre um **modal-wizard** (stepper). Reaproveitar a lógica/validação já existente em [CreateInvoiceForm.tsx](ox-admin/components/features/invoices/CreateInvoiceForm.tsx), quebrando os campos em passos coerentes:
  1. **Projeto & cliente** — projeto, fase (opcional), nome/e-mail/telefone do cliente.
  2. **Fiscal** — país, "cliente é empresa (NIF)", VAT/Tax ID, morada fiscal, regime de IVA.
  3. **Condições & taxa** — vencimento, OX fee (%), modelo de taxa, notas.
  4. **Revisão & criar** — resumo + botão "Criar cobrança".
  - Cada passo valida antes de avançar; barra de progresso/"Passo X de 4"; botões Voltar/Avançar; o último faz o submit que já existe.
  - Manter `/invoices/new` como rota de fallback (deep-link com `?project=&phase=`) reusando o **mesmo** componente em modo "página", para não quebrar links existentes ([new/page.tsx:14-15](<ox-admin/app/[locale]/(dashboard)/invoices/new/page.tsx#L14-L15>)).
- **Esforço:** L (refatorar o form em passos + novo container modal; idealmente extrair `<InvoiceWizard mode="modal"|"page" />`).

### C2 — Redesign profissional do formulário de cobrança ⬜
- **Feedback (`06086846`):** "este formulário está **muito feio**, quero algo mais profissional" — `/en/invoices/new` (🟦). Print: form inteiro circulado.
- **Diagnóstico:** mesmo arquivo de C1. O M4 (lote 3) já **densificou** o layout (grades de 2–3 colunas, `max-w-4xl`), mas a crítica agora é **estética/percepção de qualidade**, não densidade. `<select>`/`<textarea>` "crus", hierarquia visual fraca, sem agrupamento por cartões/seções com título e ícone.
- **Ação (com `/frontend-design`):** elevar o acabamento — seções com cabeçalho/ícone, espaçamento e tipografia consistentes com o design system, estados de foco/erro claros, resumo de valores (subtotal/IVA/total) destacado. Como C1 reescreve o form em passos, **fazer o redesign visual dentro de C1** (mesmo PR) para não retrabalhar.
- **Esforço:** M (absorvido em grande parte por C1).

---

## 🟣 Ferramentas & navegação

### T1 — Redesign UX da página "Ferramentas" ✅  *(era o L1 do lote 3)*
- **Feedback (`4a92b8f0`):** "melhorar UX aqui fazer um plano" — `/pt/tools` (🟦). Print: página inteira circulada — stats (12 total / 0 em uso / 6 categorias), **"Em uso agora" vazio ("—")**, busca + filtro, **cards de ferramenta quebrados/vazios** e painel **"Categorias" apertado/sobreposto** na coluna direita.
- **Diagnóstico:**
  - **Cards "quebrados":** o `ToolCard` mostra um placeholder "—" quando `tool.imageUrl` é nulo ([ToolCard.tsx:40-53](ox-admin/components/features/tools/ToolCard.tsx#L40-L53)); ferramentas sem foto viram caixas vazias com o "X" de imagem ausente. Falta um **empty/error state** decente (ícone + nome).
  - **Painel "Categorias" apertado:** está como coluna fixa à direita no grid `xl:grid-cols-[1fr_minmax(260px,360px)]` ([ToolsPageClient.tsx:142](<ox-admin/app/[locale]/(dashboard)/tools/ToolsPageClient.tsx#L142>)) — sobrepõe/espreme o grid. O header já tem botão **"Categorias"** e link **"Página dedicada"**.
  - **"Em uso agora" vazio:** sem empty-state claro.
- **Layout compartilhado (importante p/ escopo):** o `/tools` e o **Product Catalog** `/store-worker/catalog` ([CatalogPageClient.tsx](<ox-admin/app/[locale]/(dashboard)/store-worker/catalog/CatalogPageClient.tsx>)) têm **exatamente o mesmo layout** — mesmo banner escuro, mesma grade de 3 stats, mesmo grid `xl:grid-cols-[1fr_minmax(260px,360px)]` com a `<aside>` de Categorias ([:134-205](<ox-admin/app/[locale]/(dashboard)/store-worker/catalog/CatalogPageClient.tsx#L134-L205>)), o mesmo `ToolCategoriesManager` e o **mesmo `ToolCard`** (só muda `mode="checkout"` vs `mode="store"`). ⇒ **redesenhar no nível dos componentes compartilhados conserta os dois de uma vez.**
- **Ação (com `/frontend-design`) — fazer nos componentes compartilhados:** (1) `ToolCard`/`ToolCatalogImage` com fallback elegante (ícone + nome, sem caixa quebrada) e `onError` da imagem — vale para inventário **e** catálogo; (2) extrair o miolo "stats + busca + grid + Categorias" num shell comum e mover **Categorias** para **drawer/modal** (acionado pelo botão já existente) em vez de coluna lateral espremida — aplicar em `ToolsPageClient` **e** `CatalogPageClient`; (3) empty-state real para "Em uso agora"; (4) revisar hierarquia/densidade dos stats e da busca. Entregar em PRs pequenos depois do desenho.
- **Esforço:** L (descobrir + redesenhar + implementar; cobre 2 páginas via componentes comuns).
- **Resolução (2026-06-03, com `/frontend-design`):** redesign "Asset Console" feito **nos componentes compartilhados** → cobre `/tools` e `/store-worker/catalog`. Novos: [ToolMonogram.tsx](ox-admin/components/features/tools/ToolMonogram.tsx) (fallback de imagem com gradiente determinístico + glifo + monograma — fim das caixas quebradas), [CategoriesDrawer.tsx](ox-admin/components/features/tools/CategoriesDrawer.tsx) (slide-over de Categorias com framer-motion/portal, fecha no ESC, trava scroll — substitui a coluna espremida), [ToolWorkspace.tsx](ox-admin/components/features/tools/ToolWorkspace.tsx) (shell: header com ícone-badge + rail de accent, faixa de métricas com divisórias e `tabular-nums`, toolbar de filtros, trigger do drawer) e [ToolGrid.tsx](ox-admin/components/features/tools/ToolGrid.tsx) (grid até 4 col + skeleton + empty-state ilustrado). Reescritos: [ToolCard.tsx](ox-admin/components/features/tools/ToolCard.tsx) (fallback `onError`, chips de categoria/status, hover com elevação+zoom, entrada escalonada; modo store com preço/estoque) e os dois page clients ([ToolsPageClient.tsx](<ox-admin/app/[locale]/(dashboard)/tools/ToolsPageClient.tsx>) com painel "Em uso agora" + empty-state; [CatalogPageClient.tsx](<ox-admin/app/[locale]/(dashboard)/store-worker/catalog/CatalogPageClient.tsx>)). Ajustes: `ToolCatalogImage` ganhou `onError`; `globals.css` ganhou keyframe `fade-in-up` (respeita `prefers-reduced-motion`); chave `toolsPage.inUseEmpty` em en/pt/es/nl. **`npx tsc --noEmit` → 0 erros.** Pendente: validação visual + marcar `done` no quadro.

### T2 — Ocultar links do sidebar ⬜
- **Feedback (`8486625a`):** "estes links do sidebar **deve se ocultado**" — `/en/tools` (🟦). Print com círculos frouxos; **conjunto confirmado pelo usuário:** ocultar **Inventory / Checkouts**, **Suppliers**, **Products** e **Orders**.
- **Mapeamento para a nav** ([dashboard-nav.ts](ox-admin/components/layout/dashboard-nav.ts)):
  - **Inventory / Checkouts** → `toolInventory` (`/tools`, seção MANAGEMENT) — e os checkouts/requisições associados (`/tools/requisitions`).
  - **Suppliers + Products + Orders** → a **seção MARKETPLACE inteira**: `marketplaceSuppliers` (`/marketplace/fornecedores`), `marketplaceProducts` (`/marketplace/produtos`), `marketplaceOrders` (`/marketplace/pedidos`) — ocultar o trio = esconder a seção e seu cabeçalho.
  - ⚠️ **A confirmar:** a seção **STORE WORKER** (`storeWorkerCatalog` "Catalog" + `storeWorkerOrders` "Orders") também tem "Products/Orders" análogos — incluir se a intenção era esconder *todo* o e-commerce; por ora **mantida**.
- **Diagnóstico:** o sidebar vem de uma fonte única, `DASHBOARD_NAV_SECTIONS` ([dashboard-nav.ts](ox-admin/components/layout/dashboard-nav.ts)), consumida por [Sidebar.tsx](ox-admin/components/layout/Sidebar.tsx), [DashboardNavLinks.tsx](ox-admin/components/layout/DashboardNavLinks.tsx) e o mobile.
- **Ação:** adicionar um campo `hidden?: boolean` por item/seção (ou filtro por feature-flag/role) em `DASHBOARD_NAV_SECTIONS`, aplicado **na fonte** para valer em desktop, mobile e prefetch de uma vez. Esconder também o cabeçalho de uma seção que fique sem itens visíveis. **Não remover as rotas** — só escondê-las do menu (continuam acessíveis por URL).
- **⚠️ Tensão com T1:** o T1 pede **redesenhar** o `/tools`, mas este item pede **ocultá-lo** do menu. São compatíveis se a intenção for "tirar do menu, manter acessível e redesenhado". Confirmar se o T1 (redesign de Ferramentas) ainda é prioridade ou deve ser **despriorizado** já que o link sai da navegação.
- **Esforço:** S.

---

## 🟡 Header / aba Detalhes do projeto

### P1 — Trocar de lugar o dropdown do projeto ↔ a navbar de abas ⬜
- **Feedback (`de97076c`):** "troque de lugar o **dropdown** com a **navbar**" — `/pt/projects/:id` (🟦). Print: caixa no título **"Teste de Pint… ▾"** (esquerda) e caixa nas abas **Fases · Equipa · Galeria · Pagamentos · Documentos · Detalhes** (direita), com seta dupla = **inverter os lados**.
- **Diagnóstico:** no `Header`, o `leading` traz `backLink + <ProjectSwitcher>` (o dropdown do título) e o `trailing` traz `<ProjectTabBar>` ([projects/[id]/page.tsx:482-492](<ox-admin/app/[locale]/(dashboard)/projects/[id]/page.tsx#L482-L492>)) — e o mesmo no estado de loading ([:447-456](<ox-admin/app/[locale]/(dashboard)/projects/[id]/page.tsx#L447-L456>)).
- **Ação:** inverter: `leading` = `backLink + <ProjectTabBar>` e `trailing` = `<ProjectSwitcher>`. Validar responsivo (as abas são mais largas — confirmar que não estouram no mobile; talvez manter o back+switcher juntos e só mover as abas). Replicar nos dois ramos (loading e final). Validar com `/frontend-design`.
- **Esforço:** S.

### P2 — Lápis para editar o orçamento inline ⬜
- **Feedback (`79e82b7b`):** "**lápis para mudar o orçamento** se precisar" — `/pt/projects/:id` → aba **Detalhes** (🟦). Print: círculo no valor **"€ 1.000,00"**.
- **Diagnóstico:** o orçamento é **texto puro** — `<DollarSign /> {formatCurrency(Number(project.budget))}` ([projects/[id]/page.tsx:585-587](<ox-admin/app/[locale]/(dashboard)/projects/[id]/page.tsx#L585-L587>)), enquanto **título** ([:553-561](<ox-admin/app/[locale]/(dashboard)/projects/[id]/page.tsx#L553-L561>)) e **localização** ([:570-577](<ox-admin/app/[locale]/(dashboard)/projects/[id]/page.tsx#L570-L577>)) já têm edição inline com lápis.
- **Ação:** replicar o padrão de edição inline do título para o orçamento (estado `editingBudget`/`budgetDraft`, input numérico, ✓/✕). O mutation já aceita: `useUpdateProject` com `budget?: number` ([useProjects.ts:357,364](ox-admin/lib/queries/useProjects.ts#L357)). Tratar parsing de moeda/locale e validação (>0).
- **Esforço:** S.

### P3 — Reorganizar o painel de tempo da fase (stats 2×2 + mapa acima) ⬜
- **Feedback (`88ddf753`):** "coloque os cards **state** e **worker** embaixo do **total active** e **geofence pause**; o **mapa** deve ocupar o lugar, posicionando mais acima" — `/en/projects/:id` → aba **Fases** (🟦). Print: a linha de 4 stat-cards (TOTAL ACTIVE · GEOFENCE PAUSES · STATE · WORKER) com STATE/WORKER e o "Geofence map" circulados, seta para cima.
- **Diagnóstico:** o [PhaseTimePanel/index.tsx](ox-admin/components/features/projects/PhaseTimePanel/index.tsx) renderiza **primeiro** o `TimeStatsCard` (os 4 cards numa linha — [:96-104](ox-admin/components/features/projects/PhaseTimePanel/index.tsx#L96-L104)) e **depois** um grid `lg:grid-cols-2` com Timeline | Mapa ([:112-130](ox-admin/components/features/projects/PhaseTimePanel/index.tsx#L112-L130)). Resultado: o mapa fica "lá embaixo" e os 4 stats ocupam a largura toda no topo.
- **Ação:** reestruturar o topo para **2 colunas**: à esquerda os 4 stats em **grade 2×2** (TOTAL ACTIVE + GEOFENCE PAUSES em cima, STATE + WORKER embaixo); à direita o **GeofenceMap** subido para alinhar ao topo dos stats. A `SegmentTimeline` passa a ocupar a **largura total** logo abaixo. Mexer no layout do [TimeStatsCard.tsx](ox-admin/components/features/projects/PhaseTimePanel/TimeStatsCard.tsx) (de linha para 2×2) e no `index.tsx` (mover o `<GeofenceMap>` para o topo, ao lado dos stats). Validar responsivo (mobile empilha). Usar `/frontend-design`.
- **Esforço:** S–M.

---

## 🟢 Dispatch / Matching

### D1 — Congelar Responsável + Agendamento no modal de fase concluída ⬜
- **Feedback (`4767a96d`):** "onde eu marquei deve ficar **congelado para não mexer**, pois a fase **já estará concluída**" — `/en/matching` (🟦). Print: modal **"Editar fase"** de uma fase com **Status = Concluída**; círculo sobre **Responsável** (toggle Worker/Equipe + dropdown) e **Agendamento** (data/início/fim + "Remover horário").
- **Diagnóstico:** o [PhaseDetailModal.tsx](ox-admin/components/features/dispatch/PhaseDetailModal.tsx) já **trava o status** quando concluída (sem transições, com aviso "Fases concluídas não podem mudar de status" — [:216-220](ox-admin/components/features/dispatch/PhaseDetailModal.tsx#L216-L220)), mas **Responsável** ([:223-279](ox-admin/components/features/dispatch/PhaseDetailModal.tsx#L223-L279)) e **Agendamento** ([:281-322](ox-admin/components/features/dispatch/PhaseDetailModal.tsx#L281-L322)) continuam editáveis.
- **Ação:** quando `phase.status === 'completed'`, renderizar Responsável e Agendamento em **modo somente-leitura** (disabled nos selects/inputs e ocultar/desabilitar o "Remover horário"), com uma nota explicando o congelamento. **Relacionado (recomendado no mesmo PR):** impedir **arrastar/redimensionar** o card de uma fase concluída na timeline (`PhaseCard`/`WorkerRow`/`CrewRow` — desligar `draggable`/`onResizeStart` quando `status === 'completed'`), para o congelamento ser consistente no grid e não só no modal.
- **Esforço:** S (modal) · +S se incluir o lock de drag/resize no grid.

---

## 🟩 App worker

### W1 — Pull-to-refresh em "Meus Pedidos" faz os pedidos sumirem ⬜
- **Feedback (`627a1697`):** "quando faço **pull to refresh** nesta tela, **os pedidos somem**" — *Workers Shopping* → aba **Meus Pedidos** (🟩 `ox-app-worker`; `pageUrl` veio como `/tools` porque a loja vive na aba "Ferram."). Print: aba "Meus Pedidos (3)" mostrando **"Erro ao carregar pedidos"**.
- **Diagnóstico (causa-raiz):** em [tool_requisitions_provider.dart](ox-app-worker/lib/features/shopping/tool_requisitions_provider.dart) o `refresh()` faz `state = const AsyncLoading()` (**descarta os dados anteriores**) e em seguida `state = await AsyncValue.guard(_fetch)` ([:112-115](ox-app-worker/lib/features/shopping/tool_requisitions_provider.dart#L112-L115)). Qualquer falha transitória do refetch deixa `AsyncError` → a lista some e aparece "Erro ao carregar pedidos". Pior: na [workers_shopping_screen.dart](ox-app-worker/lib/features/shopping/workers_shopping_screen.dart) os ramos **error** ([:927-932](ox-app-worker/lib/features/shopping/workers_shopping_screen.dart#L927-L932)) e **empty** ([:934-957](ox-app-worker/lib/features/shopping/workers_shopping_screen.dart#L934-L957)) **não** têm `RefreshIndicator` (só o ramo `data` tem — [:958-967](ox-app-worker/lib/features/shopping/workers_shopping_screen.dart#L958-L967)) → sem como recuperar puxando de novo.
- **Ação:** (1) no `refresh()`, **preservar os dados anteriores** durante o reload — usar `state = const AsyncLoading<List<ToolRequisitionModel>>().copyWithPrevious(state)` antes do fetch, e na falha manter o valor anterior (não trocar por `AsyncError` "seco"); (2) tornar os estados **error e empty roláveis** e envolvê-los num `RefreshIndicator` (com `AlwaysScrollableScrollPhysics`) para o pull-to-refresh sempre funcionar; (3) idealmente exibir um banner de erro **sem** apagar a lista quando já há dados. Validar offline/erro de rede.
- **Esforço:** S.

---

## Limpeza / observações
- Após implementar cada item, marcar o feedback como `done` no quadro (Supabase local) — reusar o padrão de [scripts/mark-plan-feedbacks-done.mjs](ox-backend/scripts/mark-plan-feedbacks-done.mjs) (em `ox-backend`, usa `.env.local` com `override: true`). Criar `mark-plan-feedbacks-done-4.mjs` (ou estender o array) com os IDs abaixo.
- **IDs deste lote (9):** C1 `71274891` · C2 `06086846` · **T1 `4a92b8f0` (✅ implementado — marcar `done` após validação visual)** · T2 `8486625a` · P1 `de97076c` · P2 `79e82b7b` · **P3 `88ddf753`** · D1 `4767a96d` · **W1 `627a1697`**.
- Agrupamentos naturais para PRs:
  - **PR Cobranças (wizard):** C1 + C2 (mesmo fluxo/arquivo).
  - **PR Ferramentas (redesign):** ✅ **T1 já implementado** (ToolMonogram/CategoriesDrawer/ToolWorkspace/ToolGrid + ToolCard + 2 page clients) — falta validar visualmente e marcar `done`.
  - **PR Sidebar:** T2 (rápido, depois de confirmado o conjunto de links).
  - **PR Projeto:** P1 + P2 + **P3** (todos em `/projects/:id` — header, aba Detalhes e painel de tempo da aba Fases).
  - **PR Dispatch:** D1 (+ lock de drag/resize no grid).
  - **PR App worker:** **W1** (provider `refresh()` preservando dados + RefreshIndicator nos estados error/empty).
</content>
</invoke>
