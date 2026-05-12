# Plano de Integração HubSpot — Ox Field Services

> Status: Planejamento  
> Última atualização: 2026-05-11

---

## Visão Geral

O objetivo é conectar o Ox Field Services ao HubSpot CRM para centralizar o ciclo de vida de clientes (Organizations/Users), projetos (Projects) e receita (Invoices/Payments) em um único painel de vendas e marketing. A integração é unidirecional na maior parte (app → HubSpot), com webhooks bidirecionais na fase final.

---

## Mapeamento de Entidades

| Ox Field Services | HubSpot Object | Observação |
|---|---|---|
| `Organization` | **Company** | 1-para-1; nome, plano, createdAt |
| `User` (role: client) | **Contact** | Associado à Company |
| `User` (role: worker) | **Contact** (lista separada) | Tag/propriedade `role=worker` |
| `Project` | **Deal** (pipeline "Projetos") | Estágio segue status do projeto |
| `Invoice` | Propriedades do Deal | Valor, link Stripe, data pagamento |
| `Contract` | Propriedades do Deal | Data assinatura, status |
| Evento de domínio | **Timeline Activity** | Fase concluída, evidência, pagamento |

---

## Arquitetura

```
┌─────────────────────────────┐
│       ox-backend (NestJS)   │
│                             │
│  Domain Events (EventEmitter)│
│       ↓                     │
│  HubspotModule              │
│  ├── hubspot.service.ts     │  ← chamadas à HubSpot API v3
│  ├── hubspot.mapper.ts      │  ← converte entidades → objetos HS
│  ├── hubspot.queue.ts       │  ← Bull queue (async, retry)
│  └── hubspot.controller.ts  │  ← recebe webhooks do HubSpot
│                             │
└────────────┬────────────────┘
             │ HTTPS REST
             ▼
       HubSpot API v3
       (Private App Token)
```

**Decisões de arquitetura:**
- Chamar HubSpot de forma assíncrona via Bull (mesma fila do `reports`) para nunca bloquear a API principal.
- Armazenar `hubspotId` em cada entidade do Prisma para evitar lookups desnecessários.
- Erros de sync logados em `HubspotSyncLog` (tabela nova) — não interrompem o fluxo principal do app.

---

## Fases de Implementação

### Fase 0 — MCP HubSpot (Ferramentas de Setup) ✅

**Escopo:**
- Adicionar `@hubspot/mcp-server` ao `.mcp.json` do projeto (Claude Code)
- Adicionar `@hubspot/mcp-server` ao `.cursor/mcp.json` (Cursor)
- Permite criar pipelines, propriedades customizadas e consultar IDs diretamente via MCP sem navegar no HubSpot

**Checklist:**
- [x] MCP configurado no Claude Code (`.mcp.json`)
- [x] MCP configurado no Cursor (`.cursor/mcp.json`)

---

### Fase 1 — Setup e Autenticação ✅ (pré-requisito)

**Escopo:**
- Criar Private App no HubSpot (scopes: `crm.objects.companies.write`, `crm.objects.contacts.write`, `crm.objects.deals.write`, `timeline.write`, `webhooks.write`)
- Adicionar variável de ambiente `HUBSPOT_PRIVATE_APP_TOKEN`
- Instalar SDK: `@hubspot/api-client`
- Scaffold do módulo `src/modules/hubspot/` com `HubspotModule`, `HubspotService`, `HubspotQueue`
- Criar propriedades customizadas no HubSpot (ver tabela abaixo)
- Adicionar campos `hubspotCompanyId`, `hubspotContactId`, `hubspotDealId` ao schema Prisma

**Propriedades customizadas a criar no HubSpot:**

| Objeto | Propriedade | Tipo |
|---|---|---|
| Company | `ox_organization_id` | Text |
| Company | `ox_plan` | Enumeration (free/pro/enterprise) |
| Contact | `ox_user_id` | Text |
| Contact | `ox_role` | Enumeration (client/worker/admin) |
| Deal | `ox_project_id` | Text |
| Deal | `ox_project_status` | Enumeration |
| Deal | `ox_invoice_stripe_link` | Text |
| Deal | `ox_contract_signed_at` | Date |
| Deal | `ox_workers_count` | Number |

---

### Fase 2 — Sync de Companies e Contacts

**Escopo:**
- Ao criar `Organization` → `POST /crm/v3/objects/companies`
- Ao criar `User` (client) → `POST /crm/v3/objects/contacts` + associar à Company
- Ao atualizar email/nome/plano → `PATCH /crm/v3/objects/{id}`
- Ao desativar Organization → atualizar propriedade `lifecyclestage: churned`

**Eventos ouvidos:**
```
organization.created
organization.plan_upgraded
user.created
user.profile_updated
```

**Fluxo:**
```
organization.created
  → HubspotQueue.add('sync-company', { organizationId })
  → HubspotService.upsertCompany()
  → salva hubspotCompanyId na Organization
```

---

### Fase 3 — Sync de Deals (Projetos)

**Escopo:**
- Criar pipeline "Projetos de Campo" no HubSpot com os estágios:

| Estágio HubSpot | Status Ox |
|---|---|
| Prospect | `draft` |
| Em Andamento | `in_progress` |
| Fases Concluídas | `phases_completed` |
| Pagamento Pendente | `pending_payment` |
| Concluído (Won) | `completed` |
| Cancelado (Lost) | `cancelled` |

- Ao criar `Project` → criar Deal e associar ao Company (Organization) e ao Contact (cliente)
- A cada mudança de status → `PATCH` no Deal para atualizar estágio e propriedades
- Ao criar `Invoice` → atualizar `amount` e `ox_invoice_stripe_link` no Deal
- Ao pagar Invoice → marcar Deal como Won + registrar data

**Eventos ouvidos:**
```
project.created
project.status_changed
project.completed
project.cancelled
invoice.created
invoice.paid
contract.signed
```

---

### Fase 4 — Timeline Activities (Linha do Tempo)

Registrar eventos granulares na linha do tempo do Deal e do Contact para dar contexto histórico sem poluir propriedades principais.

**Eventos → Timeline Activities:**

| Evento Ox | Título no HubSpot |
|---|---|
| `phase.completed` | "Fase [nome] concluída" |
| `evidence.uploaded` | "Evidência enviada: [tipo]" |
| `signature.completed` | "Assinatura digital coletada" |
| `payment.transferred` | "Pagamento liberado: R$ [valor]" |
| `worker.assigned` | "Worker [nome] atribuído" |
| `review_request.sent` | "Solicitação de avaliação enviada" |

**Implementação:**
- Criar Event Template no HubSpot via API antes de usar
- `POST /crm/v3/timeline/events` com `objectId` do Deal ou Contact

---

### Fase 5 — Webhooks HubSpot → App (Bidirecional)

Permitir que ações feitas no HubSpot (ex: vendedor cria um deal manualmente, atualiza status) reflitam no app.

**Escopo mínimo:**
- `POST /hubspot/webhook` (endpoint público com validação de assinatura)
- Eventos subscritos no HubSpot:
  - `deal.propertyChange` → atualizar observações internas do Project
  - `contact.creation` → checar se já existe User; se não, criar convite
- Validar `X-HubSpot-Signature-v3` em todo request recebido

---

### Fase 6 — Automação de Marketing (Opcional / Futuro)

- Enrollment automático em Sequences quando Project é criado (boas-vindas ao cliente)
- Re-engagement após 30 dias sem novo projeto
- Envio de NPS via HubSpot após `project.completed`
- Relatórios de receita por plano (free/pro/enterprise) usando propriedades customizadas

---

## Schema Prisma — Alterações

```prisma
// Adicionar em Organization
hubspotCompanyId  String?

// Adicionar em User
hubspotContactId  String?

// Adicionar em Project
hubspotDealId     String?

// Nova tabela de auditoria
model HubspotSyncLog {
  id         String   @id @default(cuid())
  entityType String   // organization | user | project | invoice
  entityId   String
  action     String   // create | update | timeline_event
  status     String   // success | error
  error      String?
  createdAt  DateTime @default(now())
}
```

---

## Estrutura de Arquivos

```
ox-backend/src/modules/hubspot/
├── hubspot.module.ts
├── hubspot.service.ts          ← upsertCompany, upsertContact, upsertDeal, createTimelineEvent
├── hubspot.mapper.ts           ← Organization→Company, User→Contact, Project→Deal
├── hubspot.queue.ts            ← Bull producer (add jobs)
├── hubspot.processor.ts        ← Bull consumer (processa jobs com retry)
├── hubspot.controller.ts       ← POST /hubspot/webhook
├── hubspot.config.ts           ← token, pipeline IDs, stage IDs
└── dto/
    ├── company.dto.ts
    ├── contact.dto.ts
    └── deal.dto.ts
```

---

## Variáveis de Ambiente

```env
HUBSPOT_PRIVATE_APP_TOKEN=pat-na1-xxxx
HUBSPOT_PORTAL_ID=12345678
HUBSPOT_APP_ID=xxxx          # ID numérico do Private App (visível na URL da settings do app)
HUBSPOT_PROJECTS_PIPELINE_ID=xxxx
HUBSPOT_WEBHOOK_SECRET=xxxx  # Client Secret do Private App (usado na validação v3)
```

---

## Checklist de Execução

### Fase 1 — Setup
- [x] Criar Private App no HubSpot com os scopes corretos
- [x] Adicionar `HUBSPOT_PRIVATE_APP_TOKEN` ao `.env`
- [x] Instalar `@hubspot/api-client`
- [x] Criar propriedades customizadas via MCP (9 propriedades criadas)
- [x] Scaffold do `HubspotModule` no NestJS
- [x] Adicionar campos `hubspotCompanyId/ContactId/DealId` ao schema Prisma
- [x] Criar tabela `HubspotSyncLog`
- [x] Rodar migração Prisma
- [x] Pipeline configurado: ID `default` (plano free = 1 pipeline; stageMap mapeado no código)
- [x] Preencher `HUBSPOT_PROJECTS_PIPELINE_ID` no `.env`

### Fase 2 — Companies e Contacts ✅
- [x] Implementar `upsertCompany()` no `HubspotService`
- [x] Implementar `upsertContact()` e associação Company↔Contact
- [x] Registrar listeners nos eventos `organization.created` e `user.created`
- [ ] Testar com Organization real em staging

### Fase 3 — Deals ✅
- [x] Criar pipeline "Projetos de Campo" no HubSpot com os 6 estágios
- [x] Implementar `upsertDeal()` com mapeamento de estágios
- [x] Listener em `project.created`, `project.status_changed`, `invoice.paid`
- [ ] Testar ciclo completo de um projeto (criação → conclusão)

### Fase 4 — Timeline Activities ✅
- [x] Implementar `createActivityNote()` no service (Notes API — funciona com Private App token)
- [x] Listeners em `phase.evidence_uploaded`, `worker.assigned`, `contract.signed`, `payment.released`
- [ ] Testar com projeto real (criar evidência ou assinar contrato)

### Fase 5 — Webhooks ✅
- [x] Criar endpoint `POST /hubspot/webhook` com validação de assinatura v3 (HMAC-SHA256 + anti-replay 5 min)
- [x] Endpoint admin `POST /hubspot/admin/subscribe-webhooks` para registrar subscriptions via API (requer `HUBSPOT_APP_ID`)
- [x] Implementar handlers para `deal.propertyChange` e `contact.creation`

### Fase 6 — Marketing (Futuro)
- [ ] Definir Sequences de boas-vindas
- [ ] Configurar re-engagement automático
- [ ] NPS pós-projeto

---

## Riscos e Mitigações

| Risco | Mitigação |
|---|---|
| Rate limit da API HubSpot (100 req/10s) | Bull queue com concurrency=5 e retry com backoff exponencial |
| HubSpot fora do ar durante criação de entidade | `hubspotCompanyId` nullable; job de reconciliação periódica (CRON) |
| Dados divergentes entre app e HubSpot | `HubspotSyncLog` + endpoint admin `/hubspot/reconcile` para re-sync manual |
| Token expirado/revogado | Alertar via notificação admin quando chamadas retornarem 401 |
| PII (dados pessoais) | Não enviar campos sensíveis além do necessário; seguir LGPD |
