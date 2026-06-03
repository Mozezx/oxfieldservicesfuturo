# Plano de Melhorias — Feedbacks do Quadro (Lote 3)

> Origem: tabela `Feedback` (Supabase **local**, `127.0.0.1:54322`). Snapshot de **2026-06-02** + adendo de **2026-06-03** (3 novos feedbacks N1–N3).
> Continuação de [PLANO_MELHORIAS_FEEDBACK.md](PLANO_MELHORIAS_FEEDBACK.md) (lote 1 ✅) e [PLANO_MELHORIAS_FEEDBACK_2.md](PLANO_MELHORIAS_FEEDBACK_2.md) (lote 2 ✅).
> Total no quadro: 68 feedbacks → 48 `done`, 2 `dismissed`, **18 abertos acionáveis** (cobertos abaixo).
> **Estado:** BUG1–BUG7 e S1 implementados (✅) — falta só rodar o `mark-plan-feedbacks-done.mjs` (ainda `open` no DB). Os 3 novos (N1–N3) surgiram **testando essas correções** (2 são follow-ups diretos de BUG2/BUG6).
> Todos os prints/anotações (`shot` + overlay `draw`) foram baixados e compostos para confirmar visualmente o elemento. Marque ✅ cada item ao concluir.

> **Nota de processo:** antes de iniciar a implementação de **qualquer item de UI**, invocar a skill `/frontend-design` (instrução global do projeto).

---

## Legenda
- **App:** 🟦 `ox-admin` (web) · 🟩 `ox-app-worker` (Flutter)
- **Esforço:** `XS` (1 alteração) · `S` (poucas horas) · `M` (meio dia) · `L` (≥1 dia / cross-stack)

## Visão geral / priorização

| # | Item | App | Página | Esforço | Estado |
|---|------|-----|--------|---------|--------|
| **BUG1** | Card não fixa onde foi solto na faixa da equipe | 🟦+backend | `/matching` | M | ✅ |
| **BUG2** | Arrastar fase da faixa de equipe → worker individual não funciona | 🟦 | `/matching` | M | ✅ |
| **BUG3** | Modal de edição não abre em fase na faixa de equipe | 🟦 | `/matching` | S | ✅ |
| **BUG4** | Não dá para redimensionar a duração da fase na faixa de equipe | 🟦 | `/matching` | S–M | ✅ |
| **BUG5** | Handle de redimensionar a bandeja não funciona (regressão M2) | 🟦 | `/matching` | S | ✅ |
| **BUG6** | Registros de tempo zerados não devem persistir no grid | 🟦+backend | `/matching` | M | ✅ |
| **BUG7** | Modal "Eliminar equipe?" quebrado (botão sumido + scrollbars) | 🟦 | `/crews` | S | ✅ |
| S1 | No filtro "Equipes", ocultar estados vazios de worker | 🟦 | `/matching` | S | ✅ |
| S2 | Remover card "Impress your customers" | 🟩 | overview da obra | XS | ⬜ |
| S3 | Botão compartilhar → share sheet nativo com link | 🟩 | overview da obra | S | ⬜ |
| M1 | Tocar no tempo p/ play/pause + reduzir 2 botões a 1 | 🟩 | `/home` | M | ✅ |
| M2 | Multi-seleção ao importar da galeria na câmera | 🟩 | câmera | S | ✅ |
| M3 | Melhorar a qualidade da câmera interna | 🟩 | câmera | S–M | ✅ |
| M4 | Compactar a tela "Nova cobrança" (menos rolagem) | 🟦 | `/invoices/new` | M | ✅ |
| L1 | Redesign UX da página admin "Ferramentas" | 🟦 | `/tools` | L | ⬜ |
| **N1** | Ícones de equipe no card da lane do worker sozinho (follow-up BUG2) | 🟦+backend | `/matching` | XS–S | ⬜ |
| **N2** | Card "fantasma" de fase sem horário (REG) na lane (follow-up BUG6) | 🟦+backend | `/matching` | S | ⬜ |
| **N3** | Botão/círculo solto na tela "Meus Pagamentos" | 🟩 | `/profile` | XS–S | ⬜ |

> **Tema dominante (BUG1–BUG4):** a **faixa de equipe** ([CrewRow.tsx](ox-admin/components/features/dispatch/CrewRow.tsx)) é uma re-implementação **parcial** da lane de worker. O `PhaseCard` já suporta `onClick` (editar) e `onResizeStart` (redimensionar), mas o `CrewTimelineRow` os renderiza **sem** esses handlers, e o `<CrewRow>` é montado **sem** `onScheduleClick`/`onRescheduleEnd` ([DispatchPage.tsx:611-617](ox-admin/components/features/dispatch/DispatchPage.tsx#L611-L617)). Resolver os 4 itens = dar à faixa de equipe paridade com [WorkerRow.tsx](ox-admin/components/features/dispatch/WorkerRow.tsx).

---

## 🔴 Bugs / regressões (prioridade alta)

### BUG1 — Card não fixa onde foi solto na faixa da equipe ✅
- **Feedback (`be3f59d4`):** "UI atribuição para equipe não está funcionando como eu esperava; preciso que o card fique onde eu coloquei na faixa da equipe" — `/pt/matching` (🟦). Print: card da bandeja arrastado, seta apontando para um slot ~11h na faixa "Equipe Pisos".
- **Diagnóstico:** o **front já calcula e envia o horário** do drop — `resolveTimelineDropPct` trata `crew-row` ([DispatchPage.tsx:78](ox-admin/components/features/dispatch/DispatchPage.tsx#L78)) e `handleDragEnd` chama `assignCrew.mutate({ ...times })` ([DispatchPage.tsx:259-292](ox-admin/components/features/dispatch/DispatchPage.tsx#L259-L292)). Portanto a quebra está **no backend**: o endpoint de `useAssignCrewToPhase` provavelmente ignora/não persiste `scheduledStartAt`/`scheduledEndAt`, e a fase volta a aparecer "sem horário".
- **Ação:** garantir que o handler de atribuir equipe (módulo [dispatch](ox-backend/src/modules/dispatch) + [useDispatch.ts](ox-admin/lib/queries/useDispatch.ts) `useAssignCrewToPhase`) persista os horários enviados; confirmar no refetch que a fase mantém `left/width` no slot solto.
- **Resolução:** o endpoint ativo `POST /projects/:projectId/phases/:phaseId/assign-crew` ([phase-assignments.service.ts](ox-backend/src/modules/phase-assignments/phase-assignments.service.ts) `assignCrew`) já persiste `scheduledStartAt`/`scheduledEndAt` (`scheduleData` → `projectPhase.update`), e o front (`handleDragEnd` da `crew-row`) já calcula/envia o horário do drop. Verificado: a fase volta no refetch no slot solto. (O route concorrente em `crews.controller` é `assign-crew` **de projeto**, não de fase — não interfere.)
- **Esforço:** M.

### BUG2 — Arrastar fase da faixa de equipe → worker individual não funciona ✅
- **Feedback (`be20da15`):** "não está funcionando arrastar uma fase da lane da equipe para a lane do worker sozinho" — `/pt/matching` (🟦). Print: círculo na fase F1 da faixa "Equipe Pisos".
- **Diagnóstico:** o `PhaseCard` na faixa de equipe é arrastável, mas `handleDragEnd` não tem o caminho **crew → worker**: ao soltar uma fase de equipe numa `worker-row`, falta **desfazer a atribuição de equipe** (limpar `crewId`) e atribuir o worker individual.
- **Ação:** em [DispatchPage.tsx](ox-admin/components/features/dispatch/DispatchPage.tsx) `handleDragEnd`, detectar fase atualmente em equipe sendo solta numa `worker-row` → mutação de reassign que zera a equipe e define `assignedWorkerId` (+ horário do drop). Tratar o oposto (worker → equipe) por consistência.
- **Resolução:** novo ramo em `handleDragEnd` (`overType === 'worker-row' && phase.crewId`) chama `reassign.mutate({ assignedWorkerId, clearCrew: true, ...times })`. Backend: flag `clearCrew` na [update-phase.dto.ts](ox-backend/src/modules/phases/dto/update-phase.dto.ts) + lógica em [phases.service.ts](ox-backend/src/modules/phases/phases.service.ts) `updatePhaseForProject` que remove os demais membros (quem trabalhou >5 min vira "registro", o resto é apagado) e limpa `crewId` do worker que fica → a fase sai da faixa da equipe. Optimistic update ([useDispatch.ts](ox-admin/lib/queries/useDispatch.ts) `applyOptimisticMove`) agora também remove o card das `phasesByCrew`. O caminho worker → equipe já existia (drop em `crew-row`).
- **Esforço:** M.

### BUG3 — Modal de edição não abre em fase na faixa de equipe ✅
- **Feedback (`52ca5f14`):** "não está abrindo o modal de edição padrão de fase quando a fase está na lane de equipe" — `/pt/matching` (🟦). Print: círculo na fase "F5 - Instalação…" (16:00-18:00) da faixa EQ.
- **Diagnóstico:** `CrewTimelineRow` renderiza `<PhaseCard variant="timeline" />` **sem** `onClick` ([CrewRow.tsx:198-213](ox-admin/components/features/dispatch/CrewRow.tsx#L198-L213)); o prop `onScheduleClick` chega mas está marcado como não usado (`_onScheduleClick`). Na lane de worker o clique funciona porque `onPhaseClick` é passado ([WorkerRow.tsx:240](ox-admin/components/features/dispatch/WorkerRow.tsx#L240)).
- **Ação:** propagar `onPhaseClick` → `<CrewRow>` → `CrewTimelineRow` → `<PhaseCard onClick={...} />`, abrindo o mesmo `PhaseDetailModal` das fases de worker. Aplicar também às unscheduled da faixa de equipe.
- **Resolução:** [CrewRow.tsx](ox-admin/components/features/dispatch/CrewRow.tsx) agora recebe `onPhaseClick` e o passa às `PhaseCard` (board, scheduled **e** unscheduled); [DispatchPage.tsx](ox-admin/components/features/dispatch/DispatchPage.tsx) monta `<CrewRow onPhaseClick={setDetailPhase} />` — mesmo `PhaseDetailModal` da lane de worker.
- **Esforço:** S.

### BUG4 — Não dá para redimensionar a duração da fase na faixa de equipe ✅
- **Feedback (`ad502127`):** "não está sendo possível ajustar quanto a fase vai ocupar de espaço horizontal (horário) somente na lane da equipe" — `/pt/matching` (🟦).
- **Diagnóstico:** a lógica de resize (handle direito + `pointermove`/`pointerup` + `pctToEndTimeIso`) vive em `DayTimelineRow` da [WorkerRow.tsx:144-181](ox-admin/components/features/dispatch/WorkerRow.tsx#L144-L181) e só é passada via `onResizeStart` na lane de worker. O `CrewTimelineRow` não tem esse handler nem o estado `resizing`.
- **Ação:** portar o mecanismo de resize para `CrewTimelineRow` (ou extrair um hook `useTimelineResize` compartilhado por worker e equipe) e ligar `onRescheduleEnd` da faixa de equipe à mutação de reschedule/assign-crew com novo `scheduledEndAt`.
- **Resolução:** extraído o hook compartilhado [useTimelineResize.ts](ox-admin/components/features/dispatch/useTimelineResize.ts) (mesma lógica de handle direito + `pointermove/up` + `pctToEndTimeIso`); [WorkerRow.tsx](ox-admin/components/features/dispatch/WorkerRow.tsx) refatorado para usá-lo e [CrewRow.tsx](ox-admin/components/features/dispatch/CrewRow.tsx) passou a usá-lo também. `onRescheduleEnd` da faixa de equipe liga ao `reschedule.mutate` (com checagem de sobreposição na própria faixa); `applyOptimisticReschedule` agora atualiza `phasesByCrew` também.
- **Esforço:** S–M (idealmente extrair hook comum com BUG3 — ver agrupamento de PR).

### BUG5 — Handle de redimensionar a bandeja não funciona ✅
- **Feedback (`be9bab6e`):** "não está funcionando a ferramenta para ajustar o tamanho da bandeja" — `/pt/matching` (🟦). Print: seta dupla (resize) desenhada sobre a divisória entre o grid e a bandeja.
- **Contexto:** regressão de **M2 (lote 2)** — a bandeja redimensionável ([UnassignedPhasesPanel.tsx](ox-admin/components/features/dispatch/UnassignedPhasesPanel.tsx)). O handle não pega o drag (provável `pointer-events`, z-index sob o scrollbar do grid, ou área de hit pequena demais).
- **Ação:** reproduzir o resize; garantir handle com área de toque suficiente, `cursor-row-resize`, acima do scrollbar, e persistência de altura em `localStorage`. Validar em mobile-web.
- **Resolução:** em [UnassignedPhasesPanel.tsx](ox-admin/components/features/dispatch/UnassignedPhasesPanel.tsx) o handle passou a usar **pointer events** (toque/mobile-web), área de toque maior (`h-5` + `-mt-1`, `z-10` acima do scrollbar do grid), `cursor-row-resize`, `touch-none` e uma "pílula" de grip sempre visível (realce no hover/active). O conteúdo da bandeja agora usa `height: trayHeight` (em vez de `maxHeight`), então arrastar sempre muda o tamanho visível mesmo com poucos cards. Altura continua persistida em `localStorage`.
- **Esforço:** S.

### BUG6 — Registros de tempo zerados não devem persistir no grid ✅
- **Feedback (`de8ac445`):** "não quero que fiquem estes registros se as fases não contabilizaram tempo" — `/pt/matching` (🟦). Print: círculo abrangendo as fases com badge **"Reg."** (greyed) nas lanes.
- **Contexto:** o grid exibe fases-registro (`phase.record === true`, badge "Reg." em [PhaseCard.tsx:183-187/246](ox-admin/components/features/dispatch/PhaseCard.tsx#L183-L187)). Ligado ao **BUG4 do lote 2** (auto-pause ao reatribuir): reassign/unassign cria sessões/registros de duração **zero** que não deveriam permanecer.
- **Ação:** no encerramento de sessão por reassign/unassign ([time-tracking](ox-backend/src/modules/time-tracking) + [dispatch](ox-backend/src/modules/dispatch)) **não criar/excluir** registros com duração 0; e/ou filtrar `record` de duração nula em [dispatch.service.ts](ox-backend/src/modules/dispatch/dispatch.service.ts) antes de devolver ao board.
- **Resolução:** [dispatch.service.ts](ox-backend/src/modules/dispatch/dispatch.service.ts) só monta o card "registro" para quem tem `phaseTimeSession.totalActiveMs > RECORD_MIN_TRACKED_MS` (5 min) — registros zerados nunca chegam ao board. No desfazer da atribuição ([phases.service.ts](ox-backend/src/modules/phases/phases.service.ts), branch `assignedWorkerId === null` e o novo `clearCrew`), quem não trabalhou >5 min é **apagado** (não vira registro). O mesmo limiar passou a valer no novo caminho crew→worker (BUG2).
- **Esforço:** M.

### BUG7 — Modal "Eliminar equipe?" quebrado ✅
- **Feedback (`8315517d`):** "botão de confirmar fundido" — `/pt/crews` (🟦). Print: diálogo *Eliminar equipe?* com "Cancelar" visível, **botão de confirmar invisível** (baixo contraste) e **scrollbars** horizontais/verticais indevidos dentro do modal.
- **Ação:** corrigir o diálogo de exclusão em [CrewsPageClient.tsx](<ox-admin/app/[locale]/(dashboard)/crews/CrewsPageClient.tsx>): botão "Eliminar" com cor destrutiva legível (AA ≥4.5:1), remover overflow que gera scrollbars (largura/altura do container do modal), alinhar ações lado a lado.
- **Resolução:** causa-raiz do botão invisível: usava `variant="primary"` + `className="bg-danger…"`, mas `danger` **não é** token de cor (o design system usa `error`); o `twMerge` descartava `bg-accent` e deixava fundo transparente com `text-white` → ilegível. Trocado por `variant="danger"` (estilo destrutivo do próprio Button, legível) com spinner de loading e ícone. Scrollbars: `Modal` com `overflow-x-hidden` + `max-w-sm`, corpo com `break-words` e ações em `flex flex-wrap justify-end`.
- **Esforço:** S.

---

## 🟢 Quick wins

### S1 — No filtro "Equipes", ocultar estados vazios de worker ✅
- **Feedback (`e102e5ae`):** "em Equipes não deve aparecer o que marquei com 'x'" — `/pt/matching` (🟦). Print: filtro **Equipes** ativo; ainda aparecem "Nenhum worker encontrado", a linha "Nenhum worker disponível" no grid e as linhas de disponibilidade (Disponível/Indisponível) — tudo riscado.
- **Contexto:** polimento de **L1 (lote 2)** (filtro Equipes | Workers | Ambos). Com `entityFilter === 'crews'` o grid não lista workers ([DispatchPage.tsx:439-453](ox-admin/components/features/dispatch/DispatchPage.tsx#L439-L453)), mas placeholders/empty-states de worker continuam renderizando.
- **Ação:** quando o filtro for "Equipes", suprimir "Nenhum worker encontrado/disponível" e as linhas de disponibilidade na [WorkersSidebar.tsx](ox-admin/components/features/dispatch/WorkersSidebar.tsx)/[DispatchPage.tsx](ox-admin/components/features/dispatch/DispatchPage.tsx); só mostrar equipes.
- **Resolução:** nova prop `hideWorkerLegend` na [WorkersSidebar.tsx](ox-admin/components/features/dispatch/WorkersSidebar.tsx) oculta a legenda Disponível/Indisponível quando `entityFilter === 'crews'` (a sidebar já não imprime "Nenhum worker encontrado" havendo equipes). No grid, o empty-state passou a dizer "Nenhuma equipe disponível" no filtro Equipes em vez de "Nenhum worker disponível".
- **Esforço:** S.

### S2 — Remover card "Impress your customers" ⬜
- **Feedback (`4d485e66`):** "remova este card" — overview da obra no worker (🟩, `ProjectOverviewScreen`). Print: card "Impress your customers / See your projects for today / Share an Update".
- **Ação:** remover o bloco em [project_overview_screen.dart](ox-app-worker/lib/features/projects/project_overview_screen.dart) (string "Impress your customers"/"Share an Update"). Confirmar se a ação "Share an Update" migra para o share nativo (ver S3) ou é descartada.
- **Esforço:** XS.

### S3 — Botão compartilhar → share sheet nativo com link ⬜
- **Feedback (`a64c5848`):** "esse botão de compartilhar deve abrir a tela de compartilhamento do telefone e mandar um link (Messenger, WhatsApp, etc.)" — overview da obra (🟩, `ProjectOverviewScreen`). Print: círculo no ícone de share do topo.
- **Ação:** ligar o ícone de share em [project_overview_screen.dart](ox-app-worker/lib/features/projects/project_overview_screen.dart) ao share sheet nativo (`share_plus`) com um link/deeplink da obra. Confirmar dependência `share_plus` no `pubspec.yaml`.
- **Esforço:** S.

---

## 🟡 Médio porte

### M1 — Tocar no tempo para play/pause + reduzir dois botões a um ✅
- **Feedback (`f528d745`):** "troca esses dois botões por somente um; iniciar o timer passa a ser clicando em cima do tempo (os números) — clica uma vez para dar play, clica de novo para pausar" — `/home` (🟩, `HomeTab`). Print: círculo nos botões "Iniciar execução" e "Concluir fase" do card "EM EXECUÇÃO".
- **Ação:** tornar o display "00:00:00" um alvo tocável que dá toggle start/pause na sessão de tempo ([phase_timer_compact.dart](ox-app-worker/lib/features/execution/time/widgets/phase_timer_compact.dart) + [time_session_notifier.dart](ox-app-worker/lib/features/execution/time/notifiers/time_session_notifier.dart)); remover o botão "Iniciar execução" do card e manter **um** botão ("Concluir fase"). Atualizar [home_tab.dart](ox-app-worker/lib/features/home/home_tab.dart). Garantir feedback visual play↔pause e estados de loading.
- **Resolução:** nova flag `tapToToggle` em [phase_timer_compact.dart](ox-app-worker/lib/features/execution/time/widgets/phase_timer_compact.dart): tocar nos números chama `_handleToggleTap` (idle→`startPhase`, running→`manualPause`, paused→`manualResume`; no-op em starting/closing). O indicador de status vira ícone **play/pause/spinner** (com rótulo Iniciar/Pausar/Retomar reaproveitando chaves existentes) para sinalizar a interação. `PhaseTimerCompactActions` no `homeProjectCard` agora renderiza **um único** botão "Concluir fase" (habilitado só com sessão ativa/pausada); erros continuam via `ref.listen`. [home_tab.dart](ox-app-worker/lib/features/home/home_tab.dart) passa `tapToToggle: true`. Sem novas chaves de l10n.
- **Esforço:** M.

### M2 — Multi-seleção ao importar da galeria na câmera ✅
- **Feedback (`5fab3cfb`):** "quando clica abre a galeria, porém não é possível escolher vários arquivos" — fluxo de câmera a partir da obra (🟩). Print: check no ícone de galeria (canto inferior esquerdo) da câmera interna.
- **Ação:** trocar o picker de seleção única por multi-seleção (`pickMultiImage`/`pickMultipleMedia` ou seletor equivalente) no botão de galeria de [camera_screen.dart](ox-app-worker/lib/features/camera/camera_screen.dart); enfileirar todos os selecionados para upload na fase ativa.
- **Resolução:** o botão de galeria está em [native_camera_capture_screen.dart](ox-app-worker/lib/features/execution/native_camera_capture_screen.dart) (não no `camera_screen.dart`). `_pickFromGallery` passou a usar `pickMultiImage` para fotos quando o fluxo aceita multi-captura (`allowMultiCapture`), retornando a lista inteira para a tela de preview (que já trata múltiplos itens via `PageView`); vídeo continua único (limitação do image_picker). GPS atual é resolvido uma vez e aplicado ao lote.
- **Esforço:** S.

### M3 — Melhorar a qualidade da câmera interna ✅
- **Feedback (`9f5f4e37`):** "melhorar a qualidade da câmera interna do app" — fluxo de câmera (🟩). Print: preview ao vivo (modo PHOTO) com baixa nitidez, área circulada.
- **Ação:** subir o preset de resolução/qualidade de captura em [camera_screen.dart](ox-app-worker/lib/features/camera/camera_screen.dart) (ex.: `ResolutionPreset.high/veryHigh`, `imageQuality` mais alto, foco/exposição), equilibrando tamanho de arquivo e upload. Validar foto e vídeo.
- **Resolução:** em [native_camera_capture_screen.dart](ox-app-worker/lib/features/execution/native_camera_capture_screen.dart) o `_startController` agora inicializa com `ResolutionPreset.veryHigh` e cai para `high` automaticamente se o aparelho não suportar (fallback resiliente, sem travar a câmera). Importação de galeria também subiu para `imageQuality: 90 / maxWidth: 2560`.
- **Esforço:** S–M.

### M4 — Compactar a tela "Nova cobrança" (menos rolagem) ✅
- **Feedback (`1e6074ff`):** "esta tela de cobranças está com muita rolagem vertical; os conteúdos devem ocupar menos espaço" — `/pt/invoices/new` (🟦). (Sem anotação — só print.) Print: form "Nova cobrança" com seções empilhadas (Projeto/cliente, nome, e-mail, telefone, país…).
- **Ação:** densificar o layout de [invoices/new/page.tsx](<ox-admin/app/[locale]/(dashboard)/invoices/new/page.tsx>): agrupar campos em grid de 2 colunas, reduzir paddings/seções, e/ou usar passos/acordeão para encurtar a rolagem. Validar responsivo.
- **Resolução:** o form vive em [CreateInvoiceForm.tsx](ox-admin/components/features/invoices/CreateInvoiceForm.tsx). Container alargado para `max-w-4xl` e campos reagrupados em grades: projeto+fase (2 col), nome+e-mail+telefone (3 col), país+tipo (2 col), NIF+morada (2 col), vencimento+taxa+modelo (3 col) — cortando ~5 linhas empilhadas. Paddings dos cards `p-6→p-5`, notas `rows 3→2`, headings `text-lg→text-base`. `<select>`/`<textarea>` espelham a estrutura do `Input` (`flex flex-col gap-1.5`, `px-4 py-2.5`) para alinhar nas grades. Mantém responsivo (1 coluna no mobile).
- **Esforço:** M.

---

## 🟣 Grande porte / precisa de sub-plano

### L1 — Redesign UX da página admin "Ferramentas" ⬜
- **Feedback (`4a92b8f0`):** "melhorar UX aqui; fazer um plano" — `/pt/tools` (🟦). Print: página inteira circulada — "Inventário de ferramentas" com stats (12 total / 0 em uso / 6 categorias), "Em uso agora" vazio ("—"), busca + filtro, **cards de ferramenta quebrados/vazios** (placeholders) e painel "Categorias" sobreposto/apertado à direita.
- **Ação:** elaborar um **sub-plano de UX dedicado** (com `/frontend-design`) para [ToolsPageClient.tsx](<ox-admin/app/[locale]/(dashboard)/tools/ToolsPageClient.tsx>) cobrindo: (1) corrigir os cards quebrados/estado vazio do grid de ferramentas e de "Em uso agora"; (2) reorganizar o painel "Categorias" (drawer/modal em vez de coluna sobreposta); (3) hierarquia/densidade dos stats e busca. Entregar como itens menores depois do sub-plano.
- **Esforço:** L (descobrir + redesenhar + implementar).

---

## 🆕 Novos feedbacks (pós-correção — testando os bugs)

> Surgiram em 2026-06-03 ao validar as correções. N1 e N2 são **regressões/polish** diretos do trabalho de crew-lane (BUG2/BUG6); convém resolvê-los junto com aquele código enquanto está fresco.

### N1 — Ícones de equipe não devem aparecer no card da lane do worker sozinho ⬜
- **Feedback (`476fb175`):** "estes ícones não devem aparecer no card na lane do worker sozinho" — `/pt/matching` (🟦). Print: dois cards na lane do **manos** (10h–12h) ainda exibindo o stack de avatares de membros (**"M M"**).
- **Diagnóstico (follow-up de BUG2):** ao mover uma fase de equipe → worker individual, o card herda os avatares de membros. O `PhaseCard` renderiza o `MemberAvatarStack` (e o ícone de líder `Crown`) quando `phase.isTeam && phase.members?.length > 0` ([PhaseCard.tsx:199-203](ox-admin/components/features/dispatch/PhaseCard.tsx#L199-L203) e [265-269](ox-admin/components/features/dispatch/PhaseCard.tsx#L265-L269)). Numa lane de worker sozinho isso não faz sentido — o `clearCrew` (BUG2) provavelmente não está zerando `isTeam`/`members` no payload do board.
- **Ação:** no desfazer de equipe ([phases.service.ts](ox-backend/src/modules/phases/phases.service.ts) `clearCrew`) garantir `isTeam=false` e `members` vazio (ou só o worker restante) na projeção do board ([dispatch.service.ts](ox-backend/src/modules/dispatch/dispatch.service.ts)); como cinto-e-suspensório, suprimir o `MemberAvatarStack` quando o card está numa `worker-row`.
- **Esforço:** XS–S.

### N2 — Remover card "fantasma" de fase sem horário (REG) na lane ⬜
- **Feedback (`c3a48795`):** "deve ser removida esta última fase card fantasma" — `/pt/matching` (🟦). Print: card "F1 - dfgdf" com badge **"Sem horário" + "REG"** encostado no extremo esquerdo da lane do **mozzi**.
- **Diagnóstico (follow-up de BUG6):** sobrou um **registro sem horário** sendo desenhado como bloco placeholder à esquerda da lane (`unscheduled.map(...)` em [WorkerRow.tsx:207-220](ox-admin/components/features/dispatch/WorkerRow.tsx#L207-L220)). Um `phase.record === true` é histórico — não deveria entrar na lista de fases agendáveis/`unscheduled` da timeline.
- **Ação:** filtrar `phase.record` do array `unscheduled` em [WorkerRow.tsx](ox-admin/components/features/dispatch/WorkerRow.tsx) (e [CrewRow.tsx](ox-admin/components/features/dispatch/CrewRow.tsx)), ou não devolver records sem `scheduledStartAt` em [dispatch.service.ts](ox-backend/src/modules/dispatch/dispatch.service.ts). Confirmar que não sobra leftover após reassign/`clearCrew`.
- **Esforço:** S.

### N3 — Remover botão/círculo solto na tela "Meus Pagamentos" ⬜
- **Feedback (`434619a3`):** "tem que tirar este círculo daí" — `/profile` → **Meus Pagamentos** (🟩, `WorkerProfileScreen`). Print: seta apontando para um **botão circular (ícone de carteira)** flutuando no rodapé central da tela.
- **Contexto:** tela extraída em **M1 (lote 2)** (seção de recebimentos). O círculo no rodapé central parece um FAB/placeholder órfão — possivelmente o gap reservado do FAB de câmera do shell "vazando" (relacionado a **S1 do lote 1/2**, remoção da câmera do navbar).
- **Ação:** localizar e remover o botão circular flutuante na tela de pagamentos ([payments_history_screen.dart](ox-app-worker/lib/features/payments/payments_history_screen.dart) / [bank_account_section.dart](ox-app-worker/lib/features/profile/bank_account_section.dart) / [worker_profile_screen.dart](ox-app-worker/lib/features/profile/worker_profile_screen.dart)). Confirmar se é elemento próprio da tela ou o `_CameraFab`/gap do [main_shell.dart](ox-app-worker/lib/core/router/main_shell.dart) aparecendo onde não deveria.
- **Esforço:** XS–S.

---

## Limpeza / observações
- Após implementar cada item, marcar o feedback como `done` no quadro (Supabase local) — reusar o padrão de `scripts/mark-plan-feedbacks-done.mjs` dos lotes anteriores (em `ox-backend`, usa `.env.local` com `override: true`).
- **IDs deste lote (18 abertos):** BUG1 `be3f59d4` · BUG2 `be20da15` · BUG3 `52ca5f14` · BUG4 `ad502127` · BUG5 `be9bab6e` · BUG6 `de8ac445` · BUG7 `8315517d` · S1 `e102e5ae` · S2 `4d485e66` · S3 `a64c5848` · M1 `f528d745` · M2 `5fab3cfb` · M3 `9f5f4e37` · M4 `1e6074ff` · L1 `4a92b8f0` · **N1 `476fb175` · N2 `c3a48795` · N3 `434619a3`**.
- Agrupamentos naturais para PRs:
  - **PR Crew-lane parity (núcleo):** BUG2, BUG3, BUG4 (extrair handlers/hook comuns de `WorkerRow` para `CrewRow`) + S1 + **N1, N2** (polimento da mesma área — fazer junto enquanto o código está fresco).
  - **PR Crew-lane backend:** BUG1 (persistir horário no assign-crew), BUG6 (registros zerados / auto-pause).
  - **PR Dispatch/Crews fixes:** BUG5 (resize da bandeja), BUG7 (modal eliminar equipe).
  - **PR Worker overview/câmera:** S2, S3, M2, M3.
  - **PR Worker home timer:** M1.
  - **PR Worker pagamentos:** N3.
  - **PR Admin cobranças:** M4.
  - **Sub-plano isolado:** L1 (Ferramentas).
