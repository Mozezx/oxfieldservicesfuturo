# Plano de Melhorias — Feedbacks do App Worker (Flutter)

> Origem: tabela `Feedback` (Supabase **local**, `127.0.0.1:54322`). Snapshot de **2026-06-03**.
> Recorte: **apenas feedbacks autorados por trabalhadores** (🟩 `ox-app-worker`), identificados por `JOIN Worker ON Worker.userId = Feedback.userId` e rotas Flutter (`/home`, `/projects`, `/profile`, `/tools`, `/jobs/...` — sem prefixo de locale `/pt`/`/en`).
> Total de feedbacks do worker no quadro: **21** → 15 `done` (lotes anteriores), 1 `dismissed` (teste), **5 abertos acionáveis** (cobertos abaixo).
> Complementa [PLANO_MELHORIAS_FEEDBACK.md](PLANO_MELHORIAS_FEEDBACK.md), [PLANO_MELHORIAS_FEEDBACK_2.md](PLANO_MELHORIAS_FEEDBACK_2.md) e [PLANO_MELHORIAS_FEEDBACK_3.md](PLANO_MELHORIAS_FEEDBACK_3.md) — **W3/W4/W5** são os itens 🟩 que ficaram abertos no Lote 3 (N3/S3/S2); **W1/W2** são novos (feedbacks de 2026-06-03).
> Todos os prints (`shot`) + anotações (`draw`) foram baixados e **compostos visualmente** para confirmar o elemento exato. Marque ✅ cada item ao concluir.

> **Nota de processo:** antes de iniciar a implementação de **qualquer item de UI**, invocar a skill `/frontend-design` (instrução global do projeto).

---

## Legenda
- **App:** 🟩 `ox-app-worker` (Flutter) — todos os itens deste plano.
- **Esforço:** `XS` (1 alteração) · `S` (poucas horas) · `M` (meio dia) · `L` (≥1 dia)

## Visão geral / priorização

| # | Item | Tela | Arquivo principal | Esforço | Estado |
|---|------|------|-------------------|---------|--------|
| **W1** | Card da home: trocar botão "Concluir fase" → **"Abrir execução"** + thumb vira **imagem de fundo do card com filtro escuro** | `/home` → Meu Trabalho | [home_tab.dart](ox-app-worker/lib/features/home/home_tab.dart) | M | ✅ |
| **W2** | Execução da Fase: **remover botão "Walkthrough IA da fase"** + subir os botões restantes (logo após "Evidências", abaixo do card do timer) | Execução da Fase | [phase_execution_screen.dart](ox-app-worker/lib/features/execution/phase_execution_screen.dart) | S–M | ✅ |
| **W3** | Meus Pagamentos: **remover o "círculo solto"** (ícone circular do estado-vazio) *(=N3 do Lote 3)* | `/payments` | [payments_history_screen.dart](ox-app-worker/lib/features/payments/payments_history_screen.dart) | XS | ✅ |
| **W4** | Visão da obra: botão **compartilhar** abre o **share sheet nativo** com link *(=S3 do Lote 3)* | overview da obra | [project_overview_screen.dart](ox-app-worker/lib/features/projects/project_overview_screen.dart) | S | ✅ |
| **W5** | Visão da obra: **remover card "Impress your customers"** *(=S2 do Lote 3)* | overview da obra | [project_overview_screen.dart](ox-app-worker/lib/features/projects/project_overview_screen.dart) | XS | ✅ |

> **Quick wins primeiro:** W5 (XS) e W3 (XS) são deleções/ajustes triviais. W1 e W2 mexem no fluxo central (home → execução) e têm mais valor de UX. W4 exige nova dependência (`share_plus`).

---

## W1 — Card da home: botão "Abrir execução" + thumb como fundo do card ⬜

- **Feedback (`540ef30e`, 2026-06-03):** *"tem que trocar este botão para um de 'abrir execução', e a thum deve ser a imagem de fundo no card da fase com filtro escuro"*. Tela `/home`, elemento `HomeTab`.
- **O que o print mostra:** o card "EM EXECUÇÃO" de *Meu Trabalho* com (a) um **thumbnail 64×64** à direita do nome da fase e (b) um botão verde **"Concluir fase"** na base — ambos circulados.
- **Estado atual no código** ([home_tab.dart:1129-1377](ox-app-worker/lib/features/home/home_tab.dart#L1129-L1377), `_PhaseCard`):
  - Fundo = gradiente fixo `[#0F2744, #1A3F6F]` ([L1177-1184](ox-app-worker/lib/features/home/home_tab.dart#L1177-L1184)).
  - **Thumbnail** = `OxCachedNetworkImage` 64×64 da 1ª evidência-imagem da fase ([L1311-1331](ox-app-worker/lib/features/home/home_tab.dart#L1311-L1331)).
  - **Botão** = `PhaseTimerCompactActions(homeProjectCard: true)` ([L1336-1345](ox-app-worker/lib/features/home/home_tab.dart#L1336-L1345)), que renderiza um único botão **"Concluir fase"** ([phase_timer_compact.dart:392-405](ox-app-worker/lib/features/execution/time/widgets/phase_timer_compact.dart#L392-L405)).
  - O card inteiro **já** navega para `/execution/{phase.id}` no `onTap` ([L1175](ox-app-worker/lib/features/home/home_tab.dart#L1175)); o play/pause do timer está no **toque sobre os números** (`PhaseTimerCompact(tapToToggle: true)`, [L1243-1248](ox-app-worker/lib/features/home/home_tab.dart#L1243-L1248)).
- **Solução (2 partes):**
  1. **Imagem de fundo + filtro escuro:** mover a evidência-cover (`thumbEvidence`, já calculada em [L1312-1314](ox-app-worker/lib/features/home/home_tab.dart#L1312-L1314)) para a base do `Stack` do card: `Positioned.fill` com `OxCachedNetworkImage(fit: BoxFit.cover)` + um **scrim escuro** por cima (ex.: `Container(color: Colors.black54)` ou um `LinearGradient` de `black.withValues(alpha:.45)` → `.78` topo→base) para manter o texto branco legível. Manter o gradiente atual como **fallback** quando a fase não tem imagem (`thumbEvidence == null`). Clipar com o mesmo `borderRadius: 20`. **Remover** o thumbnail 64×64 ([L1311-1331](ox-app-worker/lib/features/home/home_tab.dart#L1311-L1331)).
  2. **Botão "Abrir execução":** substituir o bloco `PhaseTimerCompactActions(homeProjectCard:true)` ([L1336-1345](ox-app-worker/lib/features/home/home_tab.dart#L1336-L1345)) por um `FilledButton.icon` de largura total — ícone `LucideIcons.zap` (ou `arrowRight`), label **"Abrir execução"**, `onPressed: () => context.push('/execution/${phase.id}')`. O controle do timer **continua** no toque sobre os números, então remover o botão "Concluir fase" daqui não tira a capacidade de pausar/retomar; concluir a fase passa a acontecer **dentro** da tela de execução (coerente com W2).
- **Cuidados:** garantir contraste AA do chip de status / horário sobre a imagem (o scrim resolve); o `PhaseTimerCompact` no topo-direito (números) deve ficar **acima** da imagem no `Stack`. Reaproveitar o label `'Abrir Execução'` já usado em [project_overview_screen.dart:421](ox-app-worker/lib/features/projects/project_overview_screen.dart#L421) (ou adicionar chave l10n `homeOpenExecution` nos 4 idiomas para consistência).
- **Arquivos:** [home_tab.dart](ox-app-worker/lib/features/home/home_tab.dart) (principal); opcional `PhaseTimerCompactActions.homeProjectCard` fica sem uso na home — manter para outros usos ou limpar.
- **Esforço:** M.

---

## W2 — Execução da Fase: remover "Walkthrough IA" e subir os botões ⬜

- **Feedback (`89deba89`, 2026-06-03):** *"remove walkthrough de ia button, move os botões que ficarão para cima depois de evidências e atrás do card do timer"*. Tela de **Execução da Fase**.
- **O que o print mostra:** seção **EVIDÊNCIAS** com 3 botões — **"Adicionar Foto / Video"**, **"Walkthrough IA da fase"** (riscado com X) e **"Marcar fase como concluída"**. Pedido: apagar o do meio e aproximar os outros do card do timer.
- **Estado atual no código** ([phase_execution_screen.dart](ox-app-worker/lib/features/execution/phase_execution_screen.dart)):
  - Ordem: `SizedBox(height:28)` ([L472](ox-app-worker/lib/features/execution/phase_execution_screen.dart#L472)) → **`PhaseTimerCard`** ([L478-484](ox-app-worker/lib/features/execution/phase_execution_screen.dart#L478-L484)) → `SizedBox(height:24)` → header **"EVIDÊNCIAS"** + contagem ([L500-525](ox-app-worker/lib/features/execution/phase_execution_screen.dart#L500-L525)) → botão **"Adicionar Foto / Video"** ([L673-690](ox-app-worker/lib/features/execution/phase_execution_screen.dart#L673-L690)) → fila de mídia local → **botão "Walkthrough IA da fase"** (`OutlinedButton.icon`, só em `in_progress`) ([L726-742](ox-app-worker/lib/features/execution/phase_execution_screen.dart#L726-L742)) → `SizedBox(height:20)` → **"Marcar fase como concluída"** (`OxButton` submit) ([L744-766](ox-app-worker/lib/features/execution/phase_execution_screen.dart#L744-L766)).
- **Solução:**
  1. **Remover** o bloco do botão Walkthrough IA ([L726-742](ox-app-worker/lib/features/execution/phase_execution_screen.dart#L726-L742)) — `OutlinedButton.icon` com `t.phaseAiWalkthroughButton`. *(Avaliar se `_runAiWalkthrough` + estados `aiWalkthroughChecklist` ficam órfãos; se nenhum outro ponto chama, podem ser podados num passo separado para não inflar o diff.)*
  2. **Subir os botões:** reduzir os respiros grandes para que **"Adicionar Foto / Video"** e **"Marcar fase como concluída"** fiquem logo abaixo do header "EVIDÊNCIAS" (que já vem logo após o `PhaseTimerCard`). Concretamente: enxugar `SizedBox(height:28)` → ~16 ([L472](ox-app-worker/lib/features/execution/phase_execution_screen.dart#L472)), `SizedBox(height:24)` → ~16 ([L485](ox-app-worker/lib/features/execution/phase_execution_screen.dart#L485)) e `SizedBox(height:20)` antes do submit → ~12 ([L743](ox-app-worker/lib/features/execution/phase_execution_screen.dart#L743)). Resultado: card do timer → "Evidências" → \[Adicionar\] \[Marcar concluída\] num bloco compacto, sem o botão de IA no meio.
- **Arquivos:** [phase_execution_screen.dart](ox-app-worker/lib/features/execution/phase_execution_screen.dart).
- **Esforço:** S–M (S se só remover + ajustar spacings; +M se podar a lógica de walkthrough).

---

## W3 — Meus Pagamentos: remover o "círculo solto" ⬜  *(=N3 do Lote 3)*

- **Feedback (`434619a3`):** *"tem que tirar este círculo daí"*. Tela `/payments` (rotulada `WorkerProfileScreen` pelo registry porque a navegação parte do perfil; a tela real é **Meus Pagamentos**, aberta via `_RecebimentosShortcut → context.push('/payments')` em [worker_profile_screen.dart:646](ox-app-worker/lib/features/profile/worker_profile_screen.dart#L646)).
- **O que o print mostra:** abaixo do card **"TOTAL RECEBIDO — R$ 0.00"** aparece um **círculo branco com ícone de carteira**, meio cortado na base — circulado pelo usuário.
- **Causa (confirmada):** com a lista de pagamentos vazia, a tela renderiza `OxEmptyState(icon: LucideIcons.wallet, …)` ([payments_history_screen.dart:163-174](ox-app-worker/lib/features/payments/payments_history_screen.dart#L163-L174)). O `OxEmptyState` desenha um **container circular 80×80** (`shape: BoxShape.circle`) com o ícone ([ox_empty_state.dart:29-39](ox-app-worker/lib/core/widgets/ox_empty_state.dart#L29-L39)). Como já existe o card "TOTAL RECEBIDO" logo acima, esse círculo isolado (empurrado por `SizedBox(height: 80)`) parece um elemento solto/órfão.
- **Solução (escolher 1):**
  - **(A) Mínima:** na chamada do estado-vazio dos pagamentos, **omitir `icon:`** → o `OxEmptyState` deixa de desenhar o círculo e mostra só título + subtítulo. Remover também o `SizedBox(height: 80)` ([L167](ox-app-worker/lib/features/payments/payments_history_screen.dart#L167)).
  - **(B) Recomendada:** trocar por um **estado-vazio compacto inline** (texto curto centralizado, ex.: *"Sem pagamentos ainda"*) sem ícone circular, já que o card "TOTAL RECEBIDO R$ 0.00" acima comunica o zero.
- **Arquivos:** [payments_history_screen.dart](ox-app-worker/lib/features/payments/payments_history_screen.dart). (Não alterar `OxEmptyState` global — `icon` já é opcional.)
- **Esforço:** XS.

---

## W4 — Visão da obra: compartilhar via share sheet nativo com link ⬜  *(=S3 do Lote 3)*

- **Feedback (`a64c5848`):** *"esse botão de compartilhar abre a tela de compartilhamento do telefone e manda um link para onde a pessoa quisesse pelo Messenger, para o WhatsApp, para todos"*. Tela de visão da obra (`ProjectOverviewScreen`).
- **O que o print mostra:** ícone **compartilhar** (`share2`) no topo-direito do app bar, circulado.
- **Estado atual no código** ([project_overview_screen.dart:178-182](ox-app-worker/lib/features/projects/project_overview_screen.dart#L178-L182) + `_onShare` [L666-676](ox-app-worker/lib/features/projects/project_overview_screen.dart#L666-L676)): hoje **só copia** um deeplink `oxfield://project/{id}` para a área de transferência e mostra um snackbar — **não** abre o share sheet do SO.
- **Solução:**
  1. **Adicionar dependência** `share_plus` ao [pubspec.yaml](ox-app-worker/pubspec.yaml) (não está presente hoje). Usar a linha estável mais recente compatível com o SDK do projeto (`>=3.3.0`); se houver conflito de constraint, fixar na maior 9.x. Rodar `flutter pub get`.
  2. Reescrever `_onShare` para abrir o **share sheet nativo**: `await Share.share('<mensagem> <link>', subject: job.title)` (ou a API `SharePlus.instance.share(ShareParams(...))` nas versões novas). Montar a mensagem com o **título da obra** + um **link** (deeplink `oxfield://project/{id}` e/ou URL web pública, se existir). Manter o "copiar para área de transferência" como **fallback** em erro/plataforma sem share.
  3. (Opcional) passar `sharePositionOrigin` (necessário no iPad) a partir do `RenderBox` do botão.
- **Cuidados:** registrar `share_plus` no Podfile/Gradle é automático via plugin; conferir build Android/iOS após `pub get`. Sem segredos no link.
- **Arquivos:** [project_overview_screen.dart](ox-app-worker/lib/features/projects/project_overview_screen.dart), [pubspec.yaml](ox-app-worker/pubspec.yaml).
- **Esforço:** S.

---

## W5 — Visão da obra: remover card "Impress your customers" ⬜  *(=S2 do Lote 3)*

- **Feedback (`4d485e66`):** *"remova este card"*. Tela de visão da obra (`ProjectOverviewScreen`).
- **O que o print mostra:** o card **"Impress your customers / See your projects for today / Share an Update"** circulado, entre a galeria de mídia e os cartões To-Dos/Documents.
- **Estado atual no código:** `_PromoCard(subtitle: t.homeHeaderSubtitle)` instanciado em [project_overview_screen.dart:587-588](ox-app-worker/lib/features/projects/project_overview_screen.dart#L587-L588); definição do widget em [L1445-1500](ox-app-worker/lib/features/projects/project_overview_screen.dart#L1445-L1500). Conteúdo em inglês e estático (placeholder).
- **Solução:** remover o `const SizedBox(height: 20)` + `_PromoCard(...)` ([L587-588](ox-app-worker/lib/features/projects/project_overview_screen.dart#L587-L588)) e apagar a classe `_PromoCard` agora sem uso ([L1445-1500](ox-app-worker/lib/features/projects/project_overview_screen.dart#L1445-L1500)). Ajustar o espaçamento entre a galeria e a linha To-Dos/Documents.
- **Arquivos:** [project_overview_screen.dart](ox-app-worker/lib/features/projects/project_overview_screen.dart).
- **Esforço:** XS.

---

## IDs de feedback (para marcar `done` ao concluir)

| # | Feedback `id` | Criado em |
|---|---------------|-----------|
| W1 | `540ef30e-7dc9-4431-9d79-5ce897d728cd` | 2026-06-03 |
| W2 | `89deba89-b52a-4555-8c65-bffe189031b5` | 2026-06-03 |
| W3 | `434619a3-9814-4970-a9fd-5510ee6392cb` | 2026-06-03 |
| W4 | `a64c5848-1459-4e58-8660-50fec51a6e4a` | 2026-06-02 |
| W5 | `4d485e66-d142-4bcc-8ab4-704171ca2347` | 2026-06-02 |

> Após implementar, marcar cada `id` como `status='done'` no quadro (mesmo fluxo do script [mark-plan-feedbacks-done.mjs](ox-backend/scripts/mark-plan-feedbacks-done.mjs) usado nos lotes anteriores) e trocar ⬜ → ✅ neste arquivo.

## Checklist de QA (após implementar)
- [ ] **W1** — card da home com imagem de fundo + scrim; texto/timer legíveis; botão "Abrir execução" navega para `/execution/{id}`; play/pause ainda funciona pelo toque nos números; fallback gradiente quando a fase não tem imagem.
- [ ] **W2** — botão "Walkthrough IA da fase" sumiu; "Adicionar Foto/Video" e "Marcar fase como concluída" ficam compactos logo abaixo do card do timer; submit continua respeitando `canSubmit`/mídia obrigatória.
- [ ] **W3** — tela Meus Pagamentos sem o círculo solto quando não há pagamentos; mensagem de vazio ainda clara.
- [ ] **W4** — tocar em compartilhar abre o share sheet do SO (Android e iOS) com link da obra; fallback de cópia em caso de erro.
- [ ] **W5** — card "Impress your customers" removido; layout entre galeria e To-Dos/Documents sem buraco.
