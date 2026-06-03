# Plano — Melhorias de UI a partir do Feedback (admin)

> **Origem:** módulo de feedback (`/pt/feedback`), 7 feedbacks capturados em 30/05/2026 por `oxsgalicia`.
> Screenshots originais (com o traço azul) baixados em `%TEMP%\ox-feedback\`.
> **Status global:** 🔲 não iniciado · 🔄 em andamento · ✅ concluído
>
> **✅ Plano executado em 30/05/2026** — WS-1 a WS-5 implementados. Decisões §5: sidebar = acordeão + reagrupar; WS-2 = edição total (nome/status/horário/responsável/obra). Typecheck admin + backend OK.
> Surgiram **2 feedbacks novos** depois deste plano (ambos em `/pt/matching`, deixados `open`): "cards das obras sem fases devem ser iguais aos das fases" e "o ícone do assistente está na frente do drop da bandeja".
> Desvio: **notifications mantido na sidebar** (é o único acesso ao inbox; sem sino no Header).

---

## 1. Feedbacks capturados

| # | Tema | Página | Nota (verbatim) | O que o desenho marca |
|---|------|--------|-----------------|------------------------|
| 1 | Funcionalidade | `/pt/matching` | "deve ter um filtro para mudar para bandeja de obras" | Dropdown **"Obra de Teste"** no painel *Fases sem worker* |
| 2 | Outro | `/pt/matching` | "legal" | Mesmo dropdown (nota positiva) |
| 3 | Visual / Layout | `/pt/tools/requisitions` | "tá com hover em duas coisas não faz sentido" | Sidebar esquerda — 2 itens realçados ao mesmo tempo |
| 4 | Funcionalidade | `/pt/projects/new` | "fazer uma modal no dispatch com tela parecida mantendo o tamanho do mapa" | Todo o wizard *Nova Obra → Etapa 1 — Cliente* |
| 5 | Navegação | `/pt/feedback` | "tem muita coisa neste side-bar" | Toda a sidebar |
| 6 | Outro | `/pt/feedback` | "feedeback" | — (feedback de teste, sem desenho) |
| 7 | Funcionalidade | `/pt/matching` | "quero que quando clique em alguma fase ou obra abra as informações necessárias editáveis" | Card de fase no grid *Fases sem worker* |

> **Observação:** `/pt/matching` renderiza `DispatchPage` ([matching/page.tsx](ox-admin/app/[locale]/(dashboard)/matching/page.tsx#L3)) — a label da sidebar é "Dispatch". Os feedbacks #1, #2 e #7 são todos sobre essa tela.

---

## 2. Workstreams (agrupados)

Os 7 feedbacks colapsam em **4 entregas acionáveis** + 1 limpeza.

### WS-1 — Sidebar: corrigir realce duplo + reduzir poluição  ✅
*(feedbacks #3 e #5)*

> **✅ Feito.** WS-1A: helper `isNavItemActive` ([is-nav-item-active.ts](ox-admin/lib/navigation/is-nav-item-active.ts)) usado em `Sidebar.tsx` e `DashboardNavLinks.tsx` — só o match mais específico acende. WS-1B: seções viram acordeão (hook `useNavSectionState`, estado no localStorage, força-abre a seção da rota ativa); `webhooks`/`skills`/`templates` saíram da sidebar e entraram no `SettingsNav`; MANAGEMENT caiu de 8 → 5 itens.

**Problema A — realce duplo (bug):**
A regra de "ativo" usa prefixo, então pai e filho acendem juntos.
- [Sidebar.tsx:126-127](ox-admin/components/layout/Sidebar.tsx#L126-L127): `pathname === href || pathname.startsWith(href + '/')`
- [DashboardNavLinks.tsx:32](ox-admin/components/layout/DashboardNavLinks.tsx#L32): mesma regra.

Em `/tools/requisitions`, tanto `/tools` quanto `/tools/requisitions` casam → 2 itens ativos.

**Correção:** um item só fica ativo se for o **prefixo mais longo** que casa com o pathname atual (nenhum outro item da nav é match mais específico). Helper compartilhado:

```ts
// um item é ativo se casa E nenhum outro href é um match mais específico
function isNavItemActive(href: string, pathname: string, allHrefs: string[]) {
  if (href === '/') return pathname === '/'
  const matches = pathname === href || pathname.startsWith(href + '/')
  if (!matches) return false
  return !allHrefs.some(
    (other) =>
      other !== href &&
      other.length > href.length &&
      (pathname === other || pathname.startsWith(other + '/')),
  )
}
```

**Problema B — poluição:** a seção `MANAGEMENT` tem 8 itens; no total são 5 seções com ~20 links ([dashboard-nav.ts:66-118](ox-admin/components/layout/dashboard-nav.ts#L66-L118)).

**Opções (decidir com o usuário — ver §5):**
- (a) Seções **colapsáveis** (acordeão), lembrando estado no `localStorage`.
- (b) Reagrupar `MANAGEMENT` → mover itens raros (`webhooks`, `skills`, `templates`, `notifications`) para dentro de `/settings`.
- (c) Sidebar densa com ícones-only + tooltip quando recolhida.

**Arquivos:** `Sidebar.tsx`, `DashboardNavLinks.tsx`, `dashboard-nav.ts` (+ helper novo em `lib/`).
**Aceite:** em `/tools/requisitions` apenas 1 item acende; nav abaixo de X itens visíveis sem scroll / agrupada.
**Esforço:** A = pequeno (bug isolado) · B = médio (decisão de IA + i18n).

---

### WS-2 — Matching: clicar no card de fase abre painel editável  ✅
*(feedback #7 — maior valor)*

> **✅ Feito.** `PhaseCard` ganhou `onClick` com guarda clique-vs-arraste (pointer-capture, threshold 5px). Novo [PhaseDetailModal.tsx](ox-admin/components/features/dispatch/PhaseDetailModal.tsx) edita nome, status (só transições válidas, via endpoint próprio), horário, responsável e **move a fase para outra obra**. Mutations `useUpdatePhaseDetails` + `useUpdatePhaseStatus`. Backend: `UpdatePhaseDto` aceita `name` e `projectId` (move → fim da ordem da obra destino, garante ProjectAssignment).

**Problema:** `PhaseCard` só tem `useDraggable`, sem `onClick` ([PhaseCard.tsx:76-80](ox-admin/components/features/dispatch/PhaseCard.tsx#L76-L80)). Clicar não abre nada.

**Solução:**
1. Detectar **clique vs. arraste** (dnd-kit dispara drag em movimento; um clique sem deslocamento → abrir detalhe). Usar `activationConstraint: { distance: 5 }` no sensor ou comparar delta no `onClick`.
2. Novo `PhaseDetailModal` (ou estender [ReassignPhaseModal.tsx](ox-admin/components/features/dispatch/ReassignPhaseModal.tsx)) com campos **editáveis**: nome, status, horário (`scheduledStartAt`/`scheduledEndAt`), responsável, obra.
3. Persistir via mutation no [useDispatch](ox-admin/lib/queries/useDispatch.ts) (verificar endpoint PATCH de fase no backend; criar se faltar).

**Arquivos:** `PhaseCard.tsx`, `DispatchPage.tsx`, novo `PhaseDetailModal.tsx`, `lib/queries/useDispatch.ts`, backend (controller/service de phases).
**Aceite:** clicar num card (board ou timeline) abre modal; editar e salvar reflete no board sem reload; arraste continua funcionando.
**Esforço:** grande (front + provável endpoint backend).

---

### WS-3 — Matching: alternar bandeja (Fases sem worker ↔ Obras sem fases)  ✅
*(feedbacks #1 e #2)*

> **✅ Feito.** `UnassignedPhasesPanel` agora tem um segmented control `[ Fases sem worker (N) ] [ Obras sem fases (M) ]` (padrão do `DispatchToolbar`), com contagem por aba. O `<select>` virou só filtro por obra dentro de "Fases sem worker".

**Problema:** a troca de bandeja hoje está escondida como uma `<option>` dentro do filtro de obras ([UnassignedPhasesPanel.tsx:110-114](ox-admin/components/features/dispatch/UnassignedPhasesPanel.tsx#L110-L114)). O usuário pediu um "filtro para mudar para bandeja de obras" — está pouco descobrível.

**Solução:** transformar em **segmented control / tabs** explícito no header do painel:
`[ Fases sem worker (N) ] [ Obras sem fases (M) ]`, e manter o `<select>` apenas como filtro por obra dentro de "Fases sem worker".

**Arquivos:** `UnassignedPhasesPanel.tsx`.
**Aceite:** alternar bandeja num toque, com contagem em cada aba; filtro por obra continua só na aba de fases.
**Esforço:** pequeno/médio.

---

### WS-4 — "Nova Obra" como modal no Dispatch (mantendo o mapa)  ✅
*(feedback #4)*

> **✅ Feito.** Botão "Nova Obra" no `DispatchToolbar` (prop `onNewProject`). Novo [NewProjectModal.tsx](ox-admin/components/features/dispatch/NewProjectModal.tsx) monta `<CreateProjectForm>` num overlay (sem trocar de rota). `CreateProjectForm` parametrizado com `onSuccess`/`onCancel`; `onSuccess` invalida o board e mantém o mapa atrás.

**Bom ponto de partida:** o wizard já é um componente reutilizável — `CreateProjectForm` ([projects/new/page.tsx:19](ox-admin/app/[locale]/(dashboard)/projects/new/page.tsx#L19)).

**Solução:**
1. Botão "Nova Obra" no [DispatchToolbar.tsx](ox-admin/components/features/dispatch/DispatchToolbar.tsx).
2. Modal/overlay que monta `<CreateProjectForm />` **sem navegar** — o mapa/timeline do dispatch permanece atrás, no mesmo tamanho.
3. `onSuccess` → fechar modal + invalidar queries do dispatch (a obra nova aparece no board).
4. Garantir que `CreateProjectForm` aceita callbacks (`onSuccess`/`onCancel`) em vez de depender de `router.push`.

**Arquivos:** `DispatchToolbar.tsx`, `DispatchPage.tsx`, `CreateProjectForm.tsx` (parametrizar navegação), novo `NewProjectModal.tsx`.
**Aceite:** abrir "Nova Obra" no dispatch não troca de rota nem encolhe o mapa; criar a obra atualiza o board.
**Esforço:** médio.

---

### WS-5 — Limpeza  ✅
- Feedback **#6** ("feedeback", teste) → marcado `dismissed`. ✅
- Feedbacks #1, #2, #3, #4, #5, #7 → marcados `done` no DB local (6 done · 1 dismissed · 2 open). ✅
- ⚠️ 2 feedbacks novos ficaram `open` (fora do escopo deste plano) — ver nota no topo.

---

## 3. Ordem sugerida

1. **WS-1A** (bug do realce duplo) — rápido, alto impacto visível, fecha #3.
2. **WS-3** (segmented control da bandeja) — rápido, fecha #1/#2.
3. **WS-2** (card clicável editável) — maior valor pro usuário (#7).
4. **WS-4** (modal Nova Obra) — médio (#4).
5. **WS-1B** (reorganizar sidebar) — depende de decisão de design (#5).
6. **WS-5** (limpeza).

---

## 4. Notas transversais

- **i18n (4 idiomas):** qualquer texto novo entra em `messages/{en,es,nl,pt}.json`. Não hardcodar PT.
- **Design:** as peças de UI novas (modais, segmented control, sidebar) devem passar pela skill `/frontend-design` antes de implementar, conforme padrão do projeto.
- **Dev local:** Feedback vive na base local (`127.0.0.1:54321`); screenshots no bucket público `feedback`.

---

## 5. Decisões (resolvidas)

- **WS-1B:** ✅ **Ambos** — acordeão colapsável **+** reagrupar itens raros dentro de Settings.
- **WS-2:** ✅ O `PATCH /projects/:id/phases/:phaseId` já existia (responsável + horário). Estendido para aceitar `name` e `projectId` (mover de obra). Status continua no endpoint próprio `PATCH /phases/:id/status` (máquina de estados). Escolha do usuário: **edição total, incluindo trocar de obra.**
