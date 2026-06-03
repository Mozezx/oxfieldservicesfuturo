# Plano de Melhorias — Feedbacks do Quadro (Lote 2)

> Origem: tabela `Feedback` (Supabase **local**, `127.0.0.1:54322`). Snapshot de **2026-06-02**.
> Continuação do [PLANO_MELHORIAS_FEEDBACK.md](PLANO_MELHORIAS_FEEDBACK.md) (lote 1, todo concluído ✅).
> Total no quadro: 50 feedbacks → 27 `done`, 2 `dismissed`, **21 abertos acionáveis** (cobertos abaixo).
> Anotações ambíguas foram inspecionadas visualmente para confirmar o elemento. Marque ✅ cada item ao concluir.

> **Nota de processo:** antes de iniciar a implementação de **qualquer item de UI**, invocar a skill `/frontend-design` (instrução global do projeto).

---

## Legenda
- **App:** 🟦 `ox-admin` (web) · 🟩 `ox-app-worker` (Flutter)
- **Esforço:** `XS` (1 alteração) · `S` (poucas horas) · `M` (meio dia) · `L` (≥1 dia / cross-stack)

## Visão geral / priorização

| # | Item | App | Página | Esforço | Estado |
|---|------|-----|--------|---------|--------|
| **BUG1** | Avaliações pararam de funcionar | 🟩 | `/profile` | M | ✅ |
| **BUG2** | "Erro ao carregar vídeo" no feed | 🟩 | `/home` | M | ✅ |
| **BUG3** | Banner de erro demora a sumir | 🟩 | `/home` | S | ✅ |
| **BUG4** | Time-tracking não dá auto-pause ao trocar worker | 🟦+🟩 | `/matching` | L | ✅ |
| S1 | Remover câmera definitivamente da navbar | 🟩 | `/home` | S | ✅ |
| S2 | Contraste do texto de comentários (tema escuro) | 🟩 | `/home` | XS | ✅ |
| S3 | Pull-to-refresh na tela inteira de compras | 🟩 | `/tools` | S | ✅ |
| S4 | Alinhamento do cabeçalho do grid | 🟦 | `/matching` | S | ✅ |
| S5 | Data padrão = hoje (automática, editável) | 🟦 | `/matching` | S | ✅ |
| S6 | Lápis para renomear obra na lista | 🟦 | `/projects` | S | ✅ |
| S7 | Mostrar progresso em porcentagem | 🟩 | `/projects` | S | ✅ |
| S8 | Encaixar card de obra sem fase na bandeja | 🟦 | `/matching` | S–M | ✅ |
| M1 | Mover bloco de recebimentos p/ seção própria | 🟩 | `/profile` | M | ✅ |
| M2 | Bandeja redimensionável | 🟦 | `/matching` | M | ✅ |
| M3 | Responsivo mobile: ocultar "Concluídas", busca p/ header | 🟦 | `/matching` | M | ✅ |
| M4 | Renomear fases | 🟦 | `/projects/[id]` | M | ✅ |
| M5 | Dropdown para trocar de obra | 🟦 | `/projects/[id]` | M | ✅ |
| L1 | Filtro equipes/workers + grid sincronizado | 🟦 | `/matching` | L | ✅ |
| L2 | Raio ajustável do geofence no mapa | 🟦 | `/map` | M–L | ✅ |
| L3 | Gerar fases por IA no modal de nova obra | 🟦 | `/projects/new` | L | ✅ |
| L4 | Galeria de mídia do projeto (com/sem fases) | 🟦 | `/projects/[id]` | L | ✅ |

---

## 🔴 Bugs / correções funcionais (prioridade alta)

### BUG1 — Avaliações pararam de funcionar ✅
- **Feedback (`cb7fb040`):** "tem que fazer as avaliações voltarem a funcionar" — `/profile` (🟩 worker).
- **Investigar:** fluxo de rating cliente→obra/worker. Backend em [ox-backend/src/modules/projects](ox-backend/src/modules/projects) (`rate-project.dto.ts` + `projects.service.ts`); exibição da nota no [worker_profile_screen.dart](ox-app-worker/lib/features/profile/worker_profile_screen.dart). Confirmar se a regressão é no endpoint (campo/payload), na agregação da média ou só na renderização.
- **Ação:** reproduzir, identificar a quebra (provável após refactors recentes de projetos), corrigir e cobrir com um caso de teste mínimo.
- **Esforço:** M.

### BUG2 — "Erro ao carregar vídeo" no feed ✅
- **Feedback (`fa5b3165`):** "erro ao carregar vídeo" — `/home` (🟩 worker).
- **Contexto provável:** feed de trabalhos recentes em [recent_work_images_provider.dart](ox-app-worker/lib/features/home/recent_work_images_provider.dart) + [home_tab.dart](ox-app-worker/lib/features/home/home_tab.dart). Suspeita nº 1: URLs de mídia apontando para storage **local** (`127.0.0.1`) inacessível ao device, ou expiração de URL assinada (ver memória `project_dev_env_split`).
- **Ação:** validar a URL que chega ao `video_player`; usar URL pública/assinada do Supabase Storage e tratar fallback (thumbnail + retry).
- **Esforço:** M.

### BUG3 — Banner de erro demora a sumir ✅
- **Feedback (`2e4a8395`):** "esse este erro demora para sair da tela" — `/home` (🟩 worker). Relacionado ao BUG2.
- **Ação:** reduzir o tempo de exibição do erro / permitir dismiss manual; auto-dismiss em ~3 s. Se for `SnackBar`, ajustar `duration`; se for estado persistente, limpar ao recarregar/retry.
- **Esforço:** S.

### BUG4 — Time-tracking não dá auto-pause ao trocar worker no dispatch ✅
- **Feedback (`656ba121`):** "se o tempo estiver correndo no timer do app worker, deve acontecer o auto pause do timetracking; atualmente eu mudo de worker no dispatch e o tempo continua a correr" — `/matching` (🟦 admin, efeito no 🟩 worker).
- **Contexto:** já existe auto-pause por geofence (`geofencePauseCount` no schema) e módulo [time-tracking](ox-backend/src/modules/time-tracking). Falta o gatilho quando o admin **reatribui/desatribui** a fase no dispatch.
- **Ação:** no reassign/unassign do dispatch ([ox-backend/src/modules/dispatch](ox-backend/src/modules/dispatch) + `ReassignPhaseModal.tsx`), encerrar/pausar a sessão de tempo ativa do worker anterior; refletir no app worker (estado do timer). Notificar o worker da pausa.
- **Esforço:** L (cross-stack).

---

## 🟢 Simples (quick wins)

### S1 — Remover câmera definitivamente da navbar ✅
- **Feedback (`89f5e606`):** "retire definitivamente está câmera" — `/home`. Anotação circula o **FAB central da navbar** (🟩 worker).
- **Contexto:** no lote 1 (W2) a câmera foi ocultada **só** na aba de compras. O usuário agora quer removê-la de vez do shell.
- **Ação:** remover o `_CameraFab` e o gap central reservado em [main_shell.dart](ox-app-worker/lib/core/router/main_shell.dart); redistribuir os itens da pílula. Confirmar se a captação de evidências passa a viver só dentro da execução de fase.
- **Esforço:** S.

### S2 — Contraste do texto de comentários no tema escuro ✅
- **Feedback (`816d257c`):** "texto comentários está fundido no tela escura" — `/home` (🟩 worker). Anotação enquadra o bloco de comentários.
- **Ação:** trocar a cor do texto por um token de `onSurface`/alto contraste no tema dark em [home_tab.dart](ox-app-worker/lib/features/home/home_tab.dart) (ou no widget de comentário reutilizado). Verificar AA (≥4.5:1).
- **Esforço:** XS.

### S3 — Pull-to-refresh na tela inteira de compras ✅
- **Feedback (`b3f705df`):** "pull to refresh deve funcionar nesta tela inteira" — `/tools` (🟩 worker).
- **Ação:** envolver o conteúdo em `RefreshIndicator` cobrindo toda a área rolável de [tools_screen.dart](ox-app-worker/lib/features/tools/tools_screen.dart) / [workers_shopping_screen.dart](ox-app-worker/lib/features/shopping/workers_shopping_screen.dart); garantir `AlwaysScrollableScrollPhysics` mesmo com pouca conteúdo.
- **Esforço:** S.

### S4 — Alinhamento do cabeçalho do grid ✅
- **Feedback (`e40b1393`):** "tem que cuidar com alinhamento aqui" — `/pt/matching` (🟦 admin). Anotação aponta para a linha do **cabeçalho/topo do grid** (réguas de hora vs. coluna de nomes).
- **Ação:** alinhar a régua de horas com as linhas de worker (offset da coluna de nomes) em [DispatchPage.tsx](ox-admin/components/features/dispatch/DispatchPage.tsx) / [WorkersSidebar.tsx](ox-admin/components/features/dispatch/WorkersSidebar.tsx) / [lib/dispatch/timeline-math.ts](ox-admin/lib/dispatch/timeline-math.ts). Validar em zoom/snap diferentes.
- **Esforço:** S.

### S5 — Data padrão = hoje (automática, editável) ✅
- **Feedback (`946b80fb`):** "por padrão sempre tem que ser o hoje automático, porém editável para o admin colar dias para frente" — `/pt/matching` (🟦 admin).
- **Contexto:** o seletor de calendário já existe (lote 1, `91e8871e`). Falta resetar/garantir o default = hoje.
- **Ação:** inicializar o estado de data com `today` em [DispatchToolbar.tsx](ox-admin/components/features/dispatch/DispatchToolbar.tsx) (e/ou [DispatchPage.tsx](ox-admin/components/features/dispatch/DispatchPage.tsx)); manter editável. Opcional: botão "Hoje" para reset rápido.
- **Esforço:** S.

### S6 — Lápis para renomear obra na lista ✅
- **Feedback (`64c242d4`):** "deve ter um lápis para mudar nome da obra aqui mesmo" — `/pt/projects` (🟦 admin).
- **Ação:** ícone de edição inline na linha da [ProjectsTable.tsx](ox-admin/components/features/projects/ProjectsTable.tsx) → edição do título (input inline ou mini-modal) com `PATCH` de projeto via [useProjects.ts](ox-admin/lib/queries/useProjects.ts).
- **Esforço:** S.

### S7 — Mostrar progresso em porcentagem ✅
- **Feedback (`0d09a761`):** "mudar para porcentagem" — `/projects` (🟩 worker). Anotação enquadra o indicador de progresso (hoje fração/contagem).
- **Ação:** converter a métrica de progresso para `%` (fases concluídas / total) em [projects_tab.dart](ox-app-worker/lib/features/projects/projects_tab.dart) / [project_overview_screen.dart](ox-app-worker/lib/features/projects/project_overview_screen.dart).
- **Esforço:** S.

### S8 — Encaixar card de obra sem fase na bandeja ✅
- **Feedback (`549d8525`):** "a obra sem fase deve ficar encaixada ali" — `/pt/matching` (🟦 admin). Anotação aponta o slot onde o card deveria assentar na bandeja.
- **Contexto:** complementa o lote 1 (`45b31bfa`, cards de obra sem fase iguais aos de fase). Aqui é o **alinhamento/encaixe** do `PhaselessProjectCard` na grade da bandeja.
- **Ação:** ajustar layout/grid de [UnassignedPhasesPanel.tsx](ox-admin/components/features/dispatch/UnassignedPhasesPanel.tsx) para o card ocupar o slot corretamente (mesma largura/gap dos cards de fase).
- **Esforço:** S–M.

---

## 🟡 Médio porte

### M1 — Mover bloco de recebimentos para seção própria ✅
- **Feedback (`3c2ba6e7`):** "estas informações estão ocupando muito espaço, mova para uma sessão de recebimentos" — `/profile` (🟩 worker). Anotação enquadra um **bloco grande no meio do perfil** (dados bancários/Stripe/ganhos).
- **Ação:** extrair o bloco de [worker_profile_screen.dart](ox-app-worker/lib/features/profile/worker_profile_screen.dart) + [bank_account_section.dart](ox-app-worker/lib/features/profile/bank_account_section.dart) para uma nova seção/tela "Recebimentos" (reusar [payments_history_screen.dart](ox-app-worker/lib/features/payments/payments_history_screen.dart)); deixar no perfil só um atalho/resumo.
- **Esforço:** M.

### M2 — Bandeja redimensionável ✅
- **Feedback (`7304e6dd`):** "quero que esta bandeja seja ajustável" — `/pt/matching` (🟦 admin).
- **Ação:** adicionar handle de resize (drag) à bandeja [UnassignedPhasesPanel.tsx](ox-admin/components/features/dispatch/UnassignedPhasesPanel.tsx); persistir a altura/largura em `localStorage`. Definir mín/máx para não quebrar o grid.
- **Esforço:** M.

### M3 — Responsivo mobile: ocultar "Concluídas", subir busca para o header ✅
- **Feedback (`524c3204`):** "'CONCLUÍDAS' remove o texto em telas web mobile; sobe a barra de pesquisa para o header" — `/pt/matching` (🟦 admin).
- **Ação:** em breakpoint mobile, ocultar o rótulo "Concluídas" (manter só ícone/toggle) e mover o campo de busca para o header em [DispatchToolbar.tsx](ox-admin/components/features/dispatch/DispatchToolbar.tsx). Validar em larguras pequenas.
- **Esforço:** M.

### M4 — Renomear fases ✅
- **Feedback (`9e0a84b5`):** "deve ser possível mudar os nomes das fases" — `/pt/projects/[id]` (🟦 admin).
- **Ação:** edição inline do nome da fase em [PhaseTimeline.tsx](ox-admin/components/features/projects/PhaseTimeline.tsx) (ou no modal de fase); `PATCH` via módulo [phases](ox-backend/src/modules/phases). Refletir no dispatch (cache invalidation).
- **Esforço:** M.

### M5 — Dropdown para trocar de obra ✅
- **Feedback (`bbdf078f`):** "deve ter um dropdown para selecionar a obra" — `/pt/projects/[id]` (🟦 admin).
- **Ação:** seletor de obra no cabeçalho do detalhe (<[projects/[id]/page.tsx](<ox-admin/app/[locale]/(dashboard)/projects/[id]/page.tsx>)>) para alternar rapidamente entre projetos sem voltar à lista; navega para `/projects/{id}` ao escolher.
- **Esforço:** M.

---

## 🟣 Complexos / grande porte

### L1 — Filtro equipes/workers + grid sincronizado com o drop-side ✅
- **Feedback (`ef9b1295`):** "deve haver um filtro para aparecer só equipes ou workers; o grid sempre deve se alinhar com o número de entidades do drop-side com os nomes das equipes ou workers" — `/pt/matching` (🟦 admin).
- **Ação:** toggle de filtro (Equipes | Workers | Ambos) na barra; o número de linhas do grid deve casar exatamente com as entidades listadas na sidebar. Arquivos: [WorkersSidebar.tsx](ox-admin/components/features/dispatch/WorkersSidebar.tsx), [WorkerRow.tsx](ox-admin/components/features/dispatch/WorkerRow.tsx), [CrewRow.tsx](ox-admin/components/features/dispatch/CrewRow.tsx), [DispatchPage.tsx](ox-admin/components/features/dispatch/DispatchPage.tsx), [useDispatch.ts](ox-admin/lib/queries/useDispatch.ts).
- **Esforço:** L.

### L2 — Raio ajustável do geofence ao clicar na obra ✅
- **Feedback (`61bbd3ae`):** "deve aparecer o raio ajustável do geofence quando clicar na obra" — `/pt/map` (🟦 admin).
- **Vantagem:** o backend **já tem** `Project.geofenceRadiusM` (default 200, ajustável por obra) — trabalho concentrado no front.
- **Ação:** ao clicar na obra em [MapPageClient.tsx](<ox-admin/app/[locale]/(dashboard)/map/MapPageClient.tsx>), desenhar o círculo do raio + handle/slider para ajustar; `PATCH geofenceRadiusM` ao soltar. Mostrar valor em metros.
- **Esforço:** M–L (sem migração; só UI + endpoint de update).

### L3 — Gerar fases por IA no modal de nova obra ✅
- **Feedback (`c2b9244d`):** "acrescentar nesta modal botão para gerar fase por IA; o usuário descreve a obra e as fases são geradas por IA" — `/pt/projects/new` (🟦 admin).
- **Ação:** botão "Gerar fases com IA" no [CreateProjectForm.tsx](ox-admin/components/features/projects/CreateProjectForm.tsx) (e/ou [NewProjectModal.tsx](ox-admin/components/features/dispatch/NewProjectModal.tsx)) → abre campo de descrição → chama um endpoint novo no módulo [agent](ox-backend/src/modules/agent)/[ai](ox-backend/src/modules/ai) que devolve fases estruturadas (nome, ordem, duração estimada); usuário revisa/edita antes de salvar. Reusar a infra de tools do agente.
- **Esforço:** L.

### L4 — Galeria de mídia do projeto (com e sem fases) ✅
- **Feedback (`8ce7264f`):** "deve ter a galeria do projeto aqui, com todas as imagens e vídeos do projeto, com fases ou sem fases" — `/pt/projects/[id]` (🟦 admin).
- **Vantagem:** já existe o módulo [gallery](ox-backend/src/modules/gallery) — verificar se ele agrega mídia por projeto; se sim, é só consumir no front.
- **Ação:** aba/seção "Galeria" no detalhe da obra (<[projects/[id]/page.tsx](<ox-admin/app/[locale]/(dashboard)/projects/[id]/page.tsx>)>) agregando evidências de todas as fases + uploads diretos da obra (sem fase); grid com preview de imagem/vídeo e lightbox. Estender o endpoint de gallery se ele ainda não cobrir uploads sem fase.
- **Esforço:** L.

---

## Limpeza / observações
- Após implementar cada item, marcar o feedback como `done` no quadro (Supabase local) — pode reusar o padrão de `scripts/mark-plan-feedbacks-done.mjs` do lote 1.
- Já `dismissed` (ignorar): `a58c9b0f` ("teste"), `54c3d097` ("feedeback").
- Agrupamentos naturais para PRs:
  - **PR Worker /home:** S1, S2, BUG2, BUG3.
  - **PR Worker perfil/projetos:** M1, BUG1, S7, S3.
  - **PR Dispatch quick wins:** S4, S5, S8, M2, M3.
  - **PR Detalhe da obra:** M4, M5, L4.
  - **PR Cross-stack:** BUG4 (time-tracking), L1 (filtro grid).
  - **PR Features IA/Mapa:** L2 (geofence), L3 (fases por IA).
