# Plano — Agente/Chat IA no Admin Panel

> Objetivo: um chat conversacional dentro do `ox-admin` que ajuda o operador a executar
> tarefas via linguagem natural. **Fase 1: criar obras.** Depois evolui para consulta de
> status, matching, e ações operacionais.

---

## 1. Princípio de arquitetura

O agente **não gera código nem SQL livre**. Ele expõe um conjunto de **tools (function
calling)** que mapeiam 1:1 para endpoints já existentes da API NestJS. O LLM decide *qual*
tool chamar e com *quais argumentos*; o backend valida (DTOs + guards + RBAC) e executa.

Vantagens:
- **Auditável**: toda ação passa pelos mesmos DTOs/guards do resto do sistema.
- **Seguro**: o agente herda o RBAC do utilizador autenticado (admin), nunca escala privilégios.
- **Incremental**: adicionar uma capacidade = registar mais uma tool. Sem reescrever nada.

```
┌────────────┐   stream    ┌──────────────────┐   tool_call   ┌─────────────────┐
│ Chat (web) │ ──────────► │  /admin/agent     │ ────────────► │ Tools (NestJS)  │
│ ox-admin   │ ◄────────── │  AgentService     │ ◄──────────── │ → ProjectsSvc…  │
└────────────┘   tokens    │  (LLM + tool loop)│   tool_result │ → ClientsSvc…   │
                           └──────────────────┘                └─────────────────┘
```

---

## 2. O que já existe (reaproveitar)

| Peça | Localização | Uso no agente |
|------|-------------|---------------|
| Módulo IA | `ox-backend/src/modules/ai/` | Base p/ `AgentModule` (mesmo SDK `openai` v6, `OPENAI_API_KEY`/`OPENAI_MODEL`) |
| Criação de obra | `CreateProjectDto` + `ProjectsService` | Tool `create_project` |
| Lookup de cliente | `POST /admin/clients/lookup-or-create` | Tool `lookup_or_create_client` |
| Templates de fases | `useTemplatesList` / templates module | Tool `list_templates` |
| Auth/RBAC | `JwtAuthGuard` + `RolesGuard` + `@Roles('admin')` | Proteção do endpoint do agente |
| API client web | `ox-admin/lib/api.ts` (axios + bearer Supabase) | Chamada ao endpoint do agente |
| UI/i18n | TanStack Query, next-intl (PT/EN/ES/NL), framer-motion, lucide, sonner | Componente de chat |

> **Nota de provider:** o repo já padroniza no SDK `openai` (function calling nativo). Mantemos
> isso na Fase 1 para não introduzir dependência nova. Anthropic Claude (tool use) fica como
> alternativa documentada caso se queira trocar — a camada de tools é agnóstica ao provider.

---

> ✅ **Fase 1 implementada** (provider: SDK `openai`, sem streaming no MVP). Ver §10.

## 3. Fase 1 — Criar obra por chat (MVP)

### Escopo
O operador escreve algo como:
> *"Cria uma obra de pintura para o cliente João Silva na Rua das Flores 12, Lisboa, orçamento 4500€, prazo fim do mês, usa o template de pintura."*

O agente:
1. Resolve/cria o cliente (`lookup_or_create_client`).
2. (Opcional) lista templates e escolhe (`list_templates`).
3. Pede **confirmação** ao operador com um resumo estruturado.
4. Cria a obra (`create_project`) como **draft** (`submit=false` por defeito).
5. Devolve link da obra criada.

### Tools da Fase 1

| Tool | Endpoint subjacente | Args principais |
|------|--------------------|-----------------|
| `lookup_or_create_client` | `POST /admin/clients/lookup-or-create` | `name`, `email?`, `phone?` |
| `list_templates` | templates list | — (filtra pela org) |
| `geocode_address` | Google Maps (já usado no admin) | `address` → `{lat,lng,formatted}` |
| `create_project` | `POST /projects` (CreateProjectDto) | `title`, `budget`, `location`, `clientId`, `deadline?`, `templateId?`, `lat/lng?`, `submit?` |

### Regras de segurança (críticas)
- **Ações de escrita exigem confirmação humana.** O agente propõe; o operador clica
  "Confirmar" antes de `create_project` executar. (Padrão *human-in-the-loop*.)
- `submit` fica `false` por defeito — obra nasce como rascunho, nunca auto-publicada.
- O endpoint do agente é `@Roles('admin')`; o token Supabase do operador é repassado,
  então o agente só consegue o que aquele admin já podia fazer.
- Limite de iterações do tool-loop (ex.: máx. 8) para evitar loops infinitos / custo.

---

## 4. Implementação Backend (`AgentModule`)

```
ox-backend/src/modules/agent/
├── agent.module.ts
├── agent.controller.ts      # POST /admin/agent/chat  (SSE stream)
├── agent.service.ts         # loop LLM ↔ tools
├── agent.tools.ts           # registry: schema JSON + handler de cada tool
└── dto/
    └── agent-chat.dto.ts     # { messages: [...], confirmToolCallId? }
```

**Marcos:**
- ✅ **B1** — `AgentModule` + endpoint `POST /admin/agent/chat` (resposta única) com guard admin.
- ✅ **B2** — Tool registry com schema JSON (function calling) + 4 tools da Fase 1, cada handler chamando o service existente.
- ✅ **B3** — Loop de tool calls: LLM → tool_call → executa → tool_result → repete até resposta final ou limite (`MAX_STEPS=8`).
- ✅ **B4** — Gate de confirmação: writes (`create_project`) retornam um *proposed action* em vez de executar; cliente reenvia com `confirm.toolCallId`.
- ⏳ **B5** — Streaming SSE (tokens + eventos de tool) para UX responsiva. *(adiado p/ 2º PR)*
- ✅ **B6** — System prompt (PT, persona "assistente de operações OX"), guardrails.
- ✅ **B7** — Logging de cada tool executada (`safeExecute` → Logger com nome da tool + userKey).

---

## 5. Implementação Frontend (`ox-admin`)

> Construção da UI deve passar pela skill `/frontend-design` (instrução global do projeto).

```
ox-admin/
├── components/features/agent/
│   ├── AgentChatLauncher.tsx   # botão flutuante (FAB) global no dashboard layout
│   ├── AgentChatPanel.tsx      # painel lateral / drawer com conversa
│   ├── AgentMessage.tsx        # bolha (texto, tool em curso, ação proposta)
│   └── ToolConfirmCard.tsx     # card de confirmação de ação (resumo + Confirmar/Cancelar)
├── lib/queries/useAgent.ts     # hook de streaming (fetch + ReadableStream/SSE)
└── messages/{pt,en,es,nl}.json # strings i18n do chat
```

> **Nota:** a implementação consolidou os componentes num único `AgentChat.tsx` (launcher +
> drawer + mensagens + card de confirmação) + hook `useAgent.ts`, em vez de 4 ficheiros.

**Marcos:**
- ✅ **F1** — FAB + drawer (fechado por defeito), montado no `DashboardLayoutClient`.
- ✅ **F2** — Lista de mensagens + input; envio para `/admin/agent/chat` via `lib/api.ts`.
- ✅ **F3** — Render de estados de tool (chip "a usar {tool}…").
- ✅ **F4** — Card de confirmação: mostra resumo da obra proposta; Confirmar dispara o write.
- ⏳ **F5** — Streaming token-a-token (consumo do SSE). *(adiado p/ 2º PR, depende de B5)*
- ✅ **F6** — i18n PT/EN/ES/NL + tema dark/light (tokens admin via classes semânticas).
- ✅ **F7** — Ao concluir uma escrita, refresh do cache TanStack Query (`projects`, `clients`).

---

## 6. System prompt (rascunho)

```
És o assistente de operações da OX Field Services. Ajudas o operador (admin) a executar
tarefas no painel. Falas em português de Portugal, de forma direta e objetiva.

Regras:
- Para criar/alterar dados, usa SEMPRE as tools disponíveis. Nunca inventes IDs.
- Antes de criar uma obra, resume os dados e pede confirmação explícita.
- Se faltar informação obrigatória (cliente, título, localização, orçamento), pergunta.
- A obra é criada como rascunho a não ser que o operador peça para publicar.
- Não respondes a pedidos fora do âmbito de operações de campo.
```

---

## 7. Roadmap de evolução (pós Fase 1)

| Fase | Capacidade | Tools novas |
|------|-----------|-------------|
| **2 — Consulta** | "Quantas obras ativas? Estado da obra X?" | `list_projects`, `get_project`, `list_workers` |
| **3 — Matching** | Sugerir crew/inspector para uma obra | `suggest_matching`, `assign_crew` (com confirmação) |
| **4 — Operacional** | Criar convites, gerar relatório/resumo, agendar | `create_invite`, `generate_report` (já existe `ai-summary`) |
| **5 — Proativo** | Alertas: "obra X parada há 3 dias", sugestões | leitura de métricas + notificações |

---

## 8. Decisões em aberto (a confirmar antes de codar)

1. **Provider LLM**: manter SDK `openai` (function calling, já no repo) ou trocar para Anthropic Claude (tool use)?
2. **Streaming**: SSE agora (B5/F5) ou resposta única no MVP e streaming depois?
3. **Persistência de conversa**: efémera (em memória do cliente) ou guardar threads em DB?
4. **Posição da UI**: FAB global + drawer, ou página dedicada `/assistant`?

---

## 9. Estimativa (Fase 1)

- Backend B1–B4 (sem streaming): ~núcleo funcional do agente.
- Frontend F1–F4: chat utilizável com confirmação.
- Streaming (B5/F5) e i18n/polish (F6/F7) podem vir num segundo PR.

**Pré-requisito**: `OPENAI_API_KEY` configurada (já usada pelo módulo `ai`). Sem custo de infra novo.

---

## 10. Estado da implementação (Fase 1 — concluída)

**Provider escolhido:** SDK `openai` (decisão do utilizador). Modelo do agente via
`OPENAI_AGENT_MODEL` (default `gpt-4o`), com fallback para `OPENAI_MODEL`. Suporta
`OPENAI_BASE_URL` opcional.

### Ficheiros criados/alterados

**Backend** (`ox-backend/src/modules/agent/`):
- `agent.module.ts`, `agent.controller.ts` (`POST /admin/agent/chat`, `@Roles('admin')`)
- `agent.service.ts` — loop LLM ↔ tools, gate de confirmação, `ensureToolCallsAnswered` (robustez a cancelamentos), logging por tool
- `agent.tools.ts` — registry: `list_clients`, `lookup_or_create_client`, `list_templates`, `create_project` (única com `requiresConfirmation`)
- `dto/agent-chat.dto.ts`
- Alterados: `admin.module.ts` (exporta `AdminService`), `app.module.ts` (regista `AgentModule`)

**Frontend** (`ox-admin/`):
- `lib/queries/useAgent.ts` — estado da conversa, `send/confirm/cancel/reset`, invalidação de cache
- `components/features/agent/AgentChat.tsx` — launcher (FAB) + drawer + mensagens + card de confirmação
- Alterado: `components/layout/DashboardLayoutClient.tsx` (monta `<AgentChat />`)
- `messages/{pt,en,es,nl}.json` — namespace `agent`

### Contrato dos endpoints
```
POST   /admin/agent/chat          (Bearer admin)
  Req:  { threadId?, messages: ChatMessage[], confirm?: { toolCallId } }
  Res:  { status, reply?|pendingAction?, messages, threadId, title }
GET    /admin/agent/threads        → lista (id, title, createdAt, updatedAt)
GET    /admin/agent/threads/:id    → conversa completa (com messages)
DELETE /admin/agent/threads/:id    → apaga
```
O cliente reenvia o array `messages` a cada turno; o servidor injeta o `system` próprio e
**persiste** a conversa no Postgres (`AgentThread`, por utilizador). Sem `threadId` cria uma
nova thread (título derivado da 1.ª mensagem) e devolve o `threadId`.

### Garantias de segurança aplicadas
- `@Roles('admin')` + token Supabase repassado → o agente nunca excede o RBAC do operador.
- Só `create_project` exige confirmação humana; nasce em `draft` salvo pedido explícito.
- `parallel_tool_calls: false` → um tool call por turno (simplifica o gate de confirmação).
- Erros de tool são devolvidos ao modelo (não rebentam a request).

### Como testar
1. Definir `OPENAI_API_KEY` em `ox-backend/.env.local`.
2. Subir backend + admin; entrar como **admin**.
3. Clicar no botão flutuante (canto inferior direito) e pedir: *"Cria uma obra de pintura para um novo cliente em Lisboa, orçamento 4500"*.
4. Confirmar no card de ação → obra criada como rascunho.

### Persistência de conversas (concluída)
- Model Prisma `AgentThread` (userId, title, messages Json, timestamps) + migração `add_agent_thread`.
- `AgentThreadsService` (list/get/upsert/remove); `/chat` persiste a cada turno.
- Frontend: `useAgent` gere `threadId` + lista (`useQuery ['agentThreads']`); `AgentChat` tem
  painel de histórico (abrir/alternar/apagar conversas) + botão "Nova conversa".

### Pendente / próximo PR
- ⏳ Streaming SSE (B5/F5).
- Geocoding automático da morada (hoje `location` é texto; lat/lng opcionais).
- Avançar para Fase 2 (tools de consulta: `list_projects`, `get_project`, `list_workers`).
