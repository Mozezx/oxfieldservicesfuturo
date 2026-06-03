# Plano — Agente interno multimodal + Modo Feedback avançado

> Criado em 2026-05-29. Continuação do `ADMIN_AI_AGENT_PLAN.md`.
> Marcar ✅ cada item à medida que for implementado.
> **Implementado em 2026-05-30** (Fases 1–4 concluídas).

## Princípios
- **Reusar o que já existe**: OpenAI (gpt-4o = visão; Whisper = áudio) e Supabase Storage
  (cada serviço usa `createClient(SUPABASE_URL, SUPABASE_SERVICE_KEY)` + buckets).
- **chat == UI**: toda tool nova chama o mesmo serviço de domínio que a interface usa.
- **Entrega incremental** por fases independentes.

## Decisões tomadas (2026-05-29)
- **Screenshot do feedback**: `html-to-image` por padrão (automático, sem permissão)
  **+ fallback Screen Capture API** quando a área tiver mapa/`<canvas>` cross-origin.
- **Destino do feedback**: **repositório-only** — vai para a página `/feedback`
  (por tema + cronológico). **NÃO** é enviado ao agente de IA.
- **Tema do feedback**: **sugerido por IA** (classificação leve, isolada do chat) e **editável**.

---

## Fase 1 — Imagens no chat (vision) ✅
Maior valor e base para os screenshots do feedback.

### Backend
- [x] Estender `AgentMessageDto.content` para `string | ContentPart[]` (formato multimodal
  OpenAI: `{type:'text'}` / `{type:'image_url', image_url:{url}}`) — `ox-backend/src/modules/agent/dto/agent-chat.dto.ts`.
- [x] `POST /admin/agent/upload` (multipart) → sobe imagem ao bucket `agent-uploads` no
  Supabase Storage → devolve URL. **Guarda URL, nunca base64** — `agent-media.service.ts`.
- [x] Passar as partes de imagem ao modelo no loop. **As mensagens persistidas guardam a URL (lean);
  no momento da chamada, `inlineImagesForModel` troca cada `image_url` pelos bytes em base64 (data URL)** —
  necessário porque o Storage é local (`127.0.0.1:54321`) e a OpenAI não alcança a URL. `try/catch` na chamada.
- [x] Modelo vision-capable confirmado (default gpt-4o; `gpt-4o-mini` também tem visão) + nota no system prompt.

### Frontend
- [x] Botão de anexo + colar (Ctrl+V) + arrastar-soltar em `AgentChat.tsx`.
- [x] Thumbnails acima do input; `send()` aceita texto + imagens — `lib/queries/useAgent.ts`.

---

## Fase 2 — Áudio (voz → texto) ✅
### Backend
- [x] `POST /admin/agent/transcribe` (multipart) → OpenAI Whisper (`OPENAI_TRANSCRIBE_MODEL`, default `whisper-1`) → texto — `agent-media.service.ts`.

### Frontend
- [x] Botão de microfone: grava com `MediaRecorder` (webm/opus), envia, texto transcrito cai
  no input (editável antes de enviar). Indicador de gravação (pulse) + estado a transcrever.

---

## Fase 3 — Modo Feedback avançado ✅

### 3A · Desenho ao pressionar o cursor
- [x] `FeedbackPicker.tsx` ganha modo anotação: `<canvas>` em tela cheia; pressionar+arrastar
  desenha (caneta accent), com desfazer/limpar. Coexiste com o seletor de elemento (toggle Desenhar/Apontar).

### 3B · Print automático da área selecionada
- [x] `html-to-image` para renderizar a região/elemento em PNG (automático) — `feedback-capture.ts`.
- [x] Fallback **Screen Capture API** quando detecta mapa/`<canvas>`/iframe/vídeo na área (ou se o html-to-image falha).
- [x] Compõe screenshot + canvas do desenho num único PNG (recortado ao elemento apontado, ou viewport).

### 3C · Persistência e organização (por tema + cronológico)
- [x] Prisma: novo model `Feedback` (id, userId, organizationId?, theme, note, pageUrl,
  elementSelector?, elementLabel?, screenshotUrl?, annotationUrl?, status, createdAt) +
  `@@index([organizationId, theme, createdAt])`. Migração `20260530000000_add_feedback` aplicada.
- [x] `FeedbackModule` (controller+service): `POST/GET/PATCH/DELETE /admin/feedback`
  (filtra por tema/estado, ordena por data) + upload do screenshot/desenho ao bucket `feedback`.
- [x] Classificação de **tema por IA** (chamada leve, isolada, `gpt-4o-mini`) ao criar o feedback; editável.
- [x] Página admin `/feedback`: lista **agrupada por tema**, **cronológica** dentro de cada
  tema; preview do print+desenho, link para a página de origem, mudar estado/tema. i18n pt/en/es/nl.
- [x] `FeedbackComposer.tsx`: revê o print + escreve nota/tema → guarda no repositório (não vai ao chat).

---

## Fase 4 — Mais tools do agente ✅
Cada uma reusa um serviço existente (baixo risco):
- [x] `get_project_details` (findOne — o agente "lê" a obra inteira).
- [x] `list_invoices` / `create_invoice` (confirm).
- [x] `list_crews` / `assign_crew` (confirm).
- [x] `list_pending_reviews` (inspeções).
- [x] `generate_report` (confirm).
- [x] `open_admin_page` → devolve link clicável (`markdown`) para a página do admin; `RichText` renderiza links.

---

## Riscos / notas
- **Token bloat / custo**: guardadas URLs (não base64) nas mensagens; vision e Whisper têm custo.
- **Storage**: buckets `agent-uploads` e `feedback` criados **on-demand** (`ensureBucket`, idempotente, service key no backend).
- **html-to-image**: falha em mapas/canvas cross-origin → daí o fallback Screen Capture API (deteção por seletor + try/catch).
- **Estado atual do agente (2026-05-30)**: 18 tools (obras/fases/workers/faturas/equipas/relatórios/inspeções/navegação),
  gate de confirmação, vision (imagens) + voz (Whisper), modo feedback avançado (desenho + print + repositório `/feedback`).
- **Vars novas (opcionais)**: `OPENAI_TRANSCRIBE_MODEL` (default `whisper-1`), `OPENAI_FEEDBACK_MODEL` (default `gpt-4o-mini`).
- **Split dev DB/Storage (importante)**: `.env.local` aponta o Prisma para o Postgres **local** (`127.0.0.1:54322`)
  e o `SUPABASE_URL` para o Storage **local** (`127.0.0.1:54321`); `.env` aponta para o Supabase **remoto**.
  Consequências tratadas: (1) imagens enviadas ao chat são inlinadas em base64 (ver Fase 1); (2) a migração
  `add_feedback` foi aplicada à DB **remota** por `migrate deploy` mas a tabela `Feedback` teve de ser criada
  **também na DB local** (a que o backend dev usa) para o `GET /admin/feedback` deixar de dar 500.
