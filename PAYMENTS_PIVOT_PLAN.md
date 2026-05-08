# Plano: Pivot do Modelo de Pagamentos — Estilo CompanyCam

**Data:** 2026-05-07  
**Objetivo:** Transformar o sistema de pagamentos da OX de um marketplace com escrow/split automático (workers recebem 70% por fase) para um modelo onde o **contratante coleta do cliente final** via links de pagamento, e a OX cobra uma taxa de processamento — igual ao CompanyCam Payments.

---

## Resumo do Pivot

| Aspecto | Modelo Atual | Novo Modelo |
|---|---|---|
| Quem paga | Cliente (usuário da plataforma) | Cliente **do contratante** (pode ser externo) |
| Para quem vai o dinheiro | Worker (70%) + plataforma (30%) | Contratante − taxa OX (2–5%) |
| Trigger do pagamento | Validação de fase (automático) | Invoice/cobrança manual pelo contratante — sem validação obrigatória |
| Validação de evidências pelo cliente | Obrigatória para liberar pagamento | **Não existe** — fotos são documentação, não gatilho financeiro |
| Worker recebe via OX | Sim (Stripe Connect obrigatório) | Não (contratante paga workers fora da OX) |
| Taxa da plataforma | 30% do valor | ~2.5–5% de processamento |
| Link público de pagamento | Não | Sim (cliente não precisa de login) |

---

## O Que É Aproveitado do Código Atual

- **`StripeService`** — quase integralmente: PaymentIntent, SetupIntent, webhooks, payment methods
- **`EscrowTxn`** — renomeado semanticamente para `PaymentCollection` (mesma tabela, renomear campo status)
- **`Payment`** — reutilizado como registro de transação (recipientType muda de 'worker' para 'contractor')
- **`stripeCustomerId` em User** — mantido para clientes que salvam cartão
- **Admin dashboard** (ox-admin/payments) — adaptado para mostrar cobranças, não splits
- **PaymentsController** — endpoints reutilizados, novos adicionados
- **Webhook handler** (`payment_intent.succeeded`) — mantido, muda o que ativa
- **Payment methods** do cliente (salvar cartão, SetupIntent) — mantido integralmente

---

## O Que É Removido / Simplificado

- ❌ `@OnEvent('phase.validated')` → transferência automática 70/30 (removido)
- ❌ **Validação de evidências pelo cliente** — cliente não aprova/rejeita mais nada; fotos são só documentação
- ❌ `PhaseStatus.evidence_uploaded`, `under_review`, `rejected` → removidos
- ❌ Worker **Stripe Connect Express obrigatório** → vira feature opcional/futura
- ❌ `releaseEscrow` como trigger automático pós-fase → substituído por captura manual
- ❌ `phase.amount` como base de cálculo de transfer — desacoplado
- ❌ Split 70/30 em `releaseSplitPayment` — substituído por fee fixo da plataforma
- ❌ `contract.signed` → advance state machine baseado em escrow — simplificado
- ❌ Botões "Validar" e "Rejeitar" no painel de fases (ox-admin e app cliente)

---

## Arquitetura do Novo Modelo

```
Contratante (Admin OX)
    │
    ├─ Cria Invoice (cobrança) para um projeto/fase
    │       │
    │       └─ Gera link público de pagamento (Stripe Payment Link OU hosted page)
    │               │
    │               └─ Envia ao cliente final (email/WhatsApp)
    │
Cliente Final (sem login necessário)
    │
    └─ Acessa link → paga via cartão/Pix
            │
            └─ Stripe webhook: payment_intent.succeeded
                    │
                    ├─ OX retém taxa de processamento (2.5%)
                    ├─ Resto vai para conta do contratante (Transfer Connect) [Fase 2]
                    └─ Invoice marcada como 'paid'
                            │
                            └─ Notificação ao contratante
```

---

## Etapas de Implementação

---

### ETAPA 1 — Novo Modelo de Dados (Prisma)

**Status:** ✅ **Concluída** (schema + migração `add_invoice_models`).

**Arquivo:** `ox-backend/prisma/schema.prisma`

#### 1.1 — Novo modelo `Invoice`

```prisma
model Invoice {
  id          String        @id @default(cuid())
  number      String        @unique // INV-2026-001 (gerado)
  projectId   String
  project     Project       @relation(fields: [projectId], references: [id])
  phaseId     String?       // link opcional a uma fase
  phase       ProjectPhase? @relation(fields: [phaseId], references: [id])
  
  // Destinatário (cliente do contratante — pode ser externo)
  clientName  String
  clientEmail String        // para enviar o link
  clientPhone String?
  
  // Valores
  subtotal    Decimal       @db.Decimal(12, 2)
  feePercent  Decimal       @default(2.5) @db.Decimal(5, 2) // taxa OX
  feeAmount   Decimal       @db.Decimal(12, 2)
  totalAmount Decimal       @db.Decimal(12, 2) // subtotal + fee
  
  // Stripe
  stripePaymentLinkId   String?   // Stripe Payment Link ID
  stripePaymentLinkUrl  String?   // URL pública do link
  stripePaymentIntentId String?   // preenchido quando pago via link gerado
  
  // Status
  status      InvoiceStatus @default(draft)
  dueDate     DateTime?
  paidAt      DateTime?
  
  // Metadados
  notes       String?
  items       InvoiceItem[]
  createdAt   DateTime      @default(now())
  updatedAt   DateTime      @updatedAt
}

enum InvoiceStatus {
  draft       // rascunho — não enviado
  sent        // link enviado ao cliente
  paid        // pagamento confirmado
  cancelled   // cancelado
  overdue     // vencido sem pagamento
}

model InvoiceItem {
  id          String   @id @default(cuid())
  invoiceId   String
  invoice     Invoice  @relation(fields: [invoiceId], references: [id], onDelete: Cascade)
  description String
  quantity    Decimal  @default(1) @db.Decimal(10, 2)
  unitPrice   Decimal  @db.Decimal(12, 2)
  total       Decimal  @db.Decimal(12, 2)
}
```

#### 1.2 — Adicionar relação em `Project` e `ProjectPhase`

```prisma
// Em Project — adicionar:
invoices Invoice[]

// Em ProjectPhase — adicionar:
invoices Invoice[]
```

#### 1.3 — Adaptar `EscrowTxn` (mantém tabela, muda semântica)

O campo `recipientType` em `Payment` passa a aceitar `'contractor'` além de `'worker'` e `'platform'`.  
O `EscrowTxn` continua existindo como registro de fundos recebidos via PaymentIntent, agora vinculado a uma Invoice.

```prisma
// Em EscrowTxn — adicionar campo:
invoiceId String? @unique
invoice   Invoice? @relation(fields: [invoiceId], references: [id])
```

**Migration:** `add_invoice_models`

---

### ETAPA 2 — Backend: InvoiceService

**Status:** ✅ **Concluída** (`invoice.service.ts`, `dto/create-invoice.dto.ts`, `StripeService.createInvoicePaymentLink`).

**Novo arquivo:** `ox-backend/src/modules/payments/invoice.service.ts`

#### Métodos a implementar:

```typescript
// Criar invoice (rascunho)
createInvoice(dto: CreateInvoiceDto, projectId: string): Promise<Invoice>

// Calcular totais com fee
calculateInvoiceTotals(subtotal: number, feePercent: number): {
  feeAmount: number
  totalAmount: number
}

// Gerar número sequencial de invoice
generateInvoiceNumber(): Promise<string>  // INV-2026-001

// Enviar invoice ao cliente (gera link + envia email)
sendInvoice(invoiceId: string): Promise<{ url: string }>

// Criar Stripe Payment Link para a invoice
createPaymentLink(invoice: Invoice): Promise<{ id: string; url: string }>

// Marcar como paga (chamado pelo webhook)
markAsPaid(invoiceId: string, paymentIntentId: string): Promise<void>

// Cancelar invoice
cancelInvoice(invoiceId: string): Promise<void>

// Listar invoices de um projeto
listByProject(projectId: string): Promise<Invoice[]>

// Stats admin
getInvoiceStats(): Promise<InvoiceStats>
```

#### Reutilização de `StripeService`:

- **`createPaymentLink`** → usa `stripe.paymentLinks.create()` com `line_items` baseados nos `InvoiceItem`
  - `after_completion: { type: 'redirect', redirect: { url: '<confirmação URL>' } }`
  - `metadata: { invoiceId, projectId }`
- **`constructWebhookEvent`** — mantido
- **`getOrCreateCustomer`** — mantido para clientes que querem salvar cartão

**Alternativa mais simples ao Payment Link** (para fase inicial): gerar um `PaymentIntent` com `metadata.invoiceId` e expor uma **página pública** no `ox-admin` em `/pay/[invoiceId]` que monta o `PaymentElement` do Stripe. Isso reutiliza 100% do fluxo existente.

> **Recomendação:** começar com a página pública (menor mudança, mais controle sobre UX) e migrar para Stripe Payment Links em uma segunda iteração.

---

### ETAPA 3 — Backend: Adaptação do Webhook

**Status:** ✅ **Concluída** (`checkout.session.completed` para Payment Links + `payment_intent.succeeded` com `metadata.invoiceId`; fluxo legado `contractId` mantido).

**Pendente (outra frente do pivot):** remoção dos handlers `@OnEvent('phase.validated')` / desacoplamento de `contract.signed` em `PaymentsService`, conforme secção abaixo.

**Arquivo:** `ox-backend/src/modules/payments/stripe-webhook.controller.ts`

#### Mudanças no handler `payment_intent.succeeded`:

```typescript
// ATUAL:
// activateEscrow(contractId, chargeId)

// NOVO — verificar metadata:
const { contractId, invoiceId } = event.data.object.metadata

if (invoiceId) {
  await this.invoiceService.markAsPaid(invoiceId, paymentIntentId)
  // Emite: invoice.paid → notificação ao contratante
} else if (contractId) {
  // Fallback: fluxo legado (manter durante transição)
  await this.paymentsService.activateEscrow(contractId, chargeId)
}
```

#### Remover do PaymentsService:

- `@OnEvent('phase.validated')` — remover o handler de transferência automática
- `@OnEvent('contract.signed')` → `advanceProjectAfterEscrow` — desacoplar de pagamento

---

### ETAPA 4 — Backend: InvoiceController

**Status:** ✅ **Concluída** (`invoice.controller.ts`, token público HMAC + rotas REST).

**Novo arquivo:** `ox-backend/src/modules/payments/invoice.controller.ts`

```
POST   /invoices                      → createInvoice (admin)
GET    /invoices                      → listAll (admin)
GET    /invoices/stats                → getInvoiceStats (admin)
GET    /invoices/project/:projectId   → listByProject (admin)
GET    /invoices/:id                  → findOne (admin + público via token)
POST   /invoices/:id/send             → sendInvoice (admin)
POST   /invoices/:id/cancel           → cancelInvoice (admin)
DELETE /invoices/:id                  → delete draft only (admin)

// Público (sem auth) — para o cliente final pagar:
GET    /invoices/:id/public?token=    → dados públicos da invoice
POST   /invoices/:id/intent?token=    → cria PaymentIntent para a invoice
```

O `token` de acesso público é um hash derivado do `invoiceId` + secret (HMAC-SHA256), gerado no momento do `sendInvoice`. Isso evita expor invoices sem o link correto.

---

### ETAPA 5 — Email de Cobrança

**Status:** ✅ **Concluída** (`email.service.ts` + Resend; `sendInvoice` dispara o e-mail após gerar o link; `INVOICE_PAY_PUBLIC_BASE_URL` opcional para CTA na página OX).

**Novo arquivo:** `ox-backend/src/modules/notifications/email.service.ts`

Ou integrar com o sistema de notificações existente.

Template do email ao cliente final:
```
Assunto: [Nome do Projeto] — Cobrança #INV-2026-001

Olá {clientName},

{contractorName} enviou uma cobrança no valor de {totalAmount}.

[Pagar agora]  ← botão com link público

Vencimento: {dueDate}
Notas: {notes}
```

Serviço de email: **Resend** (simples, barato, API REST) ou **SendGrid**. Adicionar env var `RESEND_API_KEY`.

---

### ETAPA 6 — Página Pública de Pagamento (ox-admin)

**Status:** ✅ **Concluída** (`/pay/[invoiceId]`, `PaymentElement`, `/pay/[invoiceId]/success`, middleware público).

**Nova rota:** `ox-admin/app/pay/[invoiceId]/page.tsx` (fora do layout autenticado)

Esta é a página que o cliente final acessa pelo link do email, sem precisar de conta.

#### Componentes:

```
/pay/[invoiceId]
  └─ InvoicePublicPage
       ├─ InvoiceHeader (logo OX, número da invoice)
       ├─ InvoiceItemsTable (descrição, qtd, valor)
       ├─ InvoiceTotals (subtotal, taxa processamento, total)
       ├─ PaymentSection
       │    ├─ [não pago] → StripePaymentElement
       │    └─ [pago]     → SuccessState (confetti + recibo)
       └─ SecurityBadge (Stripe, SSL)
```

**Reutiliza do ox-app-client Flutter:**
- A lógica de `payment_screen.dart` vira uma versão Next.js usando `@stripe/react-stripe-js`
- `PaymentElement` (suporta card, Pix, boleto automaticamente por região)

---

### ETAPA 7 — ox-admin: Tela de Invoices

**Status:** ✅ **Concluída** — listagem `/invoices`, criar/editar com `CreateInvoiceForm`, detalhe, envio e KPIs; `payments/page` + `PaymentsChart` com `useInvoiceStats`; navegação «Cobranças»; backend `getInvoiceStats`, PATCH rascunho, `POST send` com reenvio de e-mail.

#### 7.1 — Nova página de listagem

**Arquivo:** `ox-admin/app/[locale]/(dashboard)/invoices/page.tsx`

Colunas da tabela:
- Número | Projeto | Cliente | Valor | Status | Vencimento | Ações

Status badges:
- `draft` → cinza / Rascunho
- `sent` → azul / Aguardando
- `paid` → verde / Pago
- `overdue` → vermelho / Vencido
- `cancelled` → cinza / Cancelado

Ações inline:
- Draft → [Editar] [Enviar] [Cancelar]
- Sent → [Reenviar link] [Cancelar]
- Paid → [Ver recibo]

#### 7.2 — Formulário de criação/edição

**Arquivo:** `ox-admin/components/features/invoices/CreateInvoiceForm.tsx`

Campos:
- Projeto (select) → auto-preenche clientName/email se o projeto tiver cliente vinculado
- Fase (select opcional) — para cobranças por fase
- Items (linhas dinâmicas: descrição, qtd, valor unitário)
- Vencimento (date picker)
- Notas (textarea)
- Preview do total + taxa OX

#### 7.3 — Adaptar tela de Payments existente

**Arquivo:** `ox-admin/app/[locale]/(dashboard)/payments/page.tsx`

Mudanças nos KPIs:
- "Total Pago Este Mês" → valor coletado via invoices
- "Liberado para Workers" → remover (ou renomear para "Transferido para Contratantes" — Fase 2)
- "Em Escrow" → "Aguardando Pagamento" (invoices sent)

Chart: adaptar para mostrar invoices pagas vs pendentes por semana.

---

### ETAPA 8 — Fases como Documentação (sem validação financeira)

**Status:** ✅ **Concluída** — `PhaseStatus` simplificado (`pending` | `in_progress` | `completed`) + migração; backend sem `validatePhase`/eventos de validação; ox-admin `PhaseTimeline` com «Enviar cobrança»; worker e **ox-app-client** sem fluxo «validar fase» (rota/ecrã `ValidatePhaseScreen` removidos).

**Modelo CompanyCam:** fases e evidências são puramente documentação/comunicação. O cliente não precisa "validar" nada para que o pagamento seja desbloqueado. O contratante é quem decide quando cobrar.

#### O que muda no modelo de fases:

**Statuses removidos do fluxo financeiro:**
- `evidence_uploaded` → continua existindo (worker enviou foto/doc)
- `under_review` → **remover** — não há mais fila de aprovação pelo cliente
- `validated` → **renomear para `completed`** — marca que a fase foi concluída, sem implicação financeira
- `rejected` → **remover** — não faz sentido sem validação obrigatória

**Novo ciclo de vida de fase (simplificado):**
```
pending → in_progress → completed
                      ↘ [worker pode adicionar evidências a qualquer momento]
```

**O que o cliente vê:** galeria de fotos/documentos da fase (como no CompanyCam), sem botão de "aprovar" ou "rejeitar".

**O que o contratante vê:** painel da fase com evidências + botão **"Enviar cobrança"** disponível a qualquer momento (não precisa esperar fase completada).

```
Fase "Instalação"  [in_progress]
  📷 3 fotos enviadas
  [Ver evidências]  [Enviar cobrança]  ← disponível sempre
```

#### Mudanças no backend:

**`ox-backend/prisma/schema.prisma`** — simplificar `PhaseStatus`:
```prisma
enum PhaseStatus {
  pending
  in_progress
  completed   // era 'validated'
  // removidos: evidence_uploaded, under_review, rejected
}
```

**`ox-backend/src/modules/phases/phases.service.ts`**:
- Remover lógica de transição `under_review → validated → rejected`
- Remover emissão de `'phase.validated'` event (que triggerava pagamento)
- `updateStatus` só aceita: `pending → in_progress → completed`

**`ox-backend/src/modules/payments/payments.service.ts`**:
- Remover `@OnEvent('phase.validated')` inteiramente

**Arquivo:** `ox-admin/app/[locale]/(dashboard)/projects/[id]/page.tsx`
- Remover botões "Validar" e "Rejeitar" do painel de fases
- Adicionar botão "Enviar cobrança" em cada fase (abre `CreateInvoiceForm` pré-preenchido com `phaseId`)
- Mostrar galeria de evidências como visualização apenas (sem ação financeira)

---

### ETAPA 9 — Configuração de Taxa da Plataforma

**Status:** ✅ **Concluída** — `OX_PLATFORM_FEE_PERCENT` e `OX_FEE_MODEL` no backend; enum Prisma `InvoiceFeeModel` + migração `add_invoice_fee_model`; totais pass-through vs absorbed em `InvoiceService`, Payment Link Stripe sem linha extra no modelo absorbed; formulário admin, detalhe e `/pay` com i18n; exemplos em `.env.example`.

**Novo env var:** `OX_PLATFORM_FEE_PERCENT` (default: `2.5`)

A taxa é embutida no `totalAmount` da invoice e cobrada do cliente final (pass-through), ou descontada do repasse ao contratante — definir com o negócio.

**Dois modelos possíveis:**

| Modelo | Descrição | Implementação |
|---|---|---|
| **Pass-through** | Cliente paga subtotal + taxa | `totalAmount = subtotal * 1.025` |
| **Absorvido** | Contratante recebe subtotal − taxa | `transfer = subtotal * 0.975` |

> **Recomendação inicial:** Pass-through (mais simples, sem necessidade de Stripe Connect no contratante).

---

### ETAPA 10 — Worker Stripe Connect (Opcional/Futuro) ✅ **Concluída**

O Stripe Connect Express para workers **não é removido do código** — apenas deixa de ser obrigatório no fluxo principal. Fica como feature opt-in caso a OX queira, no futuro, oferecer pagamento de workers via plataforma.

Manter:
- `Worker.stripeAccountId`
- `createWorkerStripeAccount`
- `getOnboardingLink`
- `getWorkerAccountStatus`

Remover do fluxo obrigatório:
- Badge "Configure seu Stripe Connect" como bloqueador no app worker

---

## Ordem de Execução Recomendada

**Checklist:** ✅ Plano inteiro concluído (2026-05).

```
Sprint 1 — Núcleo backend:
  [x]  Prisma migration — Invoice + InvoiceItem + EscrowTxn.invoiceId + simplificar PhaseStatus
  [x]  InvoiceService — CRUD + calculateTotals + generateNumber + token HMAC
  [x]  InvoiceController — endpoints admin + endpoints públicos com token
  [x]  Webhook adaptation — invoiceId em metadata
  [x]  Simplificar phases.service — remover under_review/rejected/evidence_uploaded

Sprint 2 — Admin panel:
  [x]  Página pública /pay/[invoiceId] — fora do layout auth, com PaymentElement
  [x]  Tela de listagem /invoices com KPIs e tabela
  [x]  CreateInvoiceForm (drawer) com line items e preview de totais
  [x]  PhaseTimeline — remover Validar/Rejeitar; adicionar botão "Enviar cobrança"
  [x]  Adaptar KPIs do dashboard principal e da tela de payments
  [x]  Adicionar "Cobranças" no menu de navegação lateral

Sprint 3 — App cliente Flutter:
  [x]  Transformar ValidatePhaseScreen → PhaseGalleryScreen (remover approve/reject)
  [x]  Adaptar PhaseDetailScreen — status badges simplificados
  [x]  Adaptar ProjectDetailScreen — timeline informativa
  [x]  Reposicionar PaymentScreen → tela de cobranças recebidas (lista + WebView)
  [x]  Remover PaymentMethodsScreen do app cliente
  [x]  Adaptar notificações do cliente

Sprint 4 — App worker Flutter:
  [x]  PhaseExecutionScreen — remover estado "aguardando validação"
  [x]  EvidenceCommentsScreen — remover fluxo de resposta a rejeição
  [x]  Reposicionar PaymentsHistoryScreen → tela "Meu Desempenho"
  [x]  WorkerProfileScreen — Stripe Connect vira opt-in (remover bloqueador)
  [x]  Adaptar notificações do worker

Sprint 5 — Comunicação e polish:
  [x]  Email service (Resend) + template de cobrança com link
  [x]  Reenvio de link + notificação in-app quando invoice paga
  [x]  Estado de invoice vencida (cron job ou webhook)
```

---

## Variáveis de Ambiente Novas

```env
# Taxa da plataforma
OX_PLATFORM_FEE_PERCENT=2.5
OX_FEE_MODEL=pass-through  # ou 'absorbed'

# Email
RESEND_API_KEY=re_xxxx
OX_FROM_EMAIL=noreply@oxfieldservices.com

# Segurança do link público
OX_INVOICE_LINK_SECRET=<random-32-chars>

# URL base para links de pagamento
OX_PAY_BASE_URL=https://app.oxfieldservices.com/pay
```

---

## Riscos e Mitigações

| Risco | Mitigação |
|---|---|
| Contratos existentes com escrow ativo | Manter fluxo legado no webhook (if contractId → fallback) |
| Workers que dependem do pagamento via plataforma | Manter `Worker.stripeAccountId`, apenas não exigir |
| Cliente externo sem conta OX | Link público com token HMAC — sem necessidade de login |
| Fraude no link público | Token com expiração (7 dias), invoice só paga uma vez |
| Pix/Boleto no Brasil | `PaymentElement` suporta automaticamente com `currency: 'brl'` |

---

---

## UI/UX — Mudanças por App

---

### OX ADMIN (Next.js)

---

#### A. Dashboard Principal (`app/[locale]/(dashboard)/page.tsx`)

**KPI Cards — Mudar:**

| Card atual | Card novo |
|---|---|
| Total Paid (escrow released) | Total Cobrado (invoices pagas no mês) |
| Escrow Held | Aguardando Pagamento (invoices sent) |
| — | Cobranças em Rascunho |

**Quick Actions — Mudar:**
- Remover "View Payments" → substituir por "Nova Cobrança"
- Manter "New Project" e "Manage Workers"

---

#### B. Navegação Lateral — Adicionar item

```
[FINANCIAL]
  ├─ Cobranças  ← NOVO  (/invoices)
  └─ Pagamentos          (/payments)  ← manter como histórico de transações
```

---

#### C. Tela de Projetos — Detalhe (`app/[locale]/(dashboard)/projects/[id]/page.tsx`)

**PhaseTimeline** (`components/features/projects/PhaseTimeline.tsx`) — principal mudança:

**Antes:**
```
[Fase 1: Fundação]  status: under_review
  Evidências: 3 fotos
  [✓ Validar]  [✗ Rejeitar]   ← remover completamente
```

**Depois:**
```
[Fase 1: Fundação]  status: in_progress
  Evidências: 3 fotos  [Ver galeria →]
  [+ Enviar cobrança desta fase]   ← novo botão, abre drawer
```

**Regras do novo botão "Enviar cobrança":**
- Visível em **qualquer status** de fase (não exige `completed`)
- Abre `CreateInvoiceForm` como drawer/modal pré-preenchido com:
  - `phaseId` selecionado
  - `projectId`
  - `clientEmail` do projeto (se existir)
  - `subtotal` = `phase.amount` (editável)

**Status badges de fase — simplificar:**

| Status atual | Status novo | Cor |
|---|---|---|
| `pending` | Pendente | Cinza |
| `in_progress` | Em andamento | Azul |
| `evidence_uploaded` | — (removido, merge com in_progress) | — |
| `under_review` | — (removido) | — |
| `validated` → `completed` | Concluída | Verde |
| `rejected` | — (removido) | — |

**Galeria de Evidências:** manter como visualização somente-leitura. Clicar abre lightbox (comportamento atual mantido). Sem botões de ação sobre as evidências no painel admin.

---

#### D. Nova Tela de Cobranças (`app/[locale]/(dashboard)/invoices/page.tsx`) — NOVO

**Layout:**
```
┌─────────────────────────────────────────────────────┐
│  Cobranças                        [+ Nova Cobrança]  │
├──────────┬──────────┬────────────┬───────────────────┤
│ Total    │ Pagas    │ Aguardando │ Vencidas          │
│ R$12.400 │ R$8.200  │ R$3.600    │ R$600             │
├──────────┴──────────┴────────────┴───────────────────┤
│ [Todas ▾] [Este mês ▾]          🔍 Buscar...         │
├───────────────────────────────────────────────────────┤
│ # │ Projeto │ Cliente │ Valor │ Status │ Venc. │ ···  │
│INV-001│ Casa Silva │ João S. │ R$2.000 │ 🟢 Paga │ — │ ···│
│INV-002│ Apto 301  │ Maria L.│ R$1.500 │ 🔵 Enviada│ 10/mai│ ···│
│INV-003│ Loja X    │ Pedro A.│ R$800   │ 🔴 Vencida│ 01/mai│ ···│
│INV-004│ Galpão Y  │ Ana C.  │ R$3.000 │ ⚪ Rascunho│ —  │ ···│
└───────────────────────────────────────────────────────┘
```

**Status badges:**
- ⚪ Rascunho — `draft`
- 🔵 Enviada — `sent` (link enviado, aguardando pagamento)
- 🟢 Paga — `paid`
- 🔴 Vencida — `overdue`
- ⬛ Cancelada — `cancelled`

**Menu de ações (···) por status:**
- Rascunho → Editar | Enviar | Cancelar
- Enviada → Copiar link | Reenviar por email | Cancelar
- Paga → Ver recibo
- Vencida → Reenviar | Cancelar

---

#### E. Formulário de Cobrança (`components/features/invoices/CreateInvoiceForm.tsx`) — NOVO

**Drawer/modal com duas abas:**

**Aba 1 — Dados:**
```
Projeto *          [select — auto-preenche cliente]
Fase (opcional)    [select das fases do projeto]
Cliente            [nome, auto-preenchido do projeto]
Email do cliente * [input — para enviar o link]
Vencimento         [date picker]
Notas              [textarea]
```

**Aba 2 — Itens:**
```
┌─────────────────────────────────────────────┐
│ Descrição          │ Qtd │ Valor unit. │ Total│
│ Mão de obra fase 1 │  1  │  R$1.500    │R$1.500│
│ Materiais          │  1  │  R$500      │  R$500│
│ [+ Adicionar item]                           │
├─────────────────────────────────────────────┤
│                        Subtotal:   R$2.000  │
│                        Taxa OX (2.5%): R$50 │
│                        Total:      R$2.050  │
└─────────────────────────────────────────────┘
[Cancelar]                  [Salvar rascunho] [Enviar agora →]
```

---

#### F. Tela de Pagamentos — Adaptar (`app/[locale]/(dashboard)/payments/page.tsx`)

Mantida como **histórico de transações processadas** (invoices pagas via Stripe).

**KPIs — Mudar:**

| KPI atual | KPI novo |
|---|---|
| Total This Month | Total Recebido (este mês) |
| Released to Workers | — (remover) |
| In Escrow | Volume em Processamento |

**Tabela de transações — Mudar colunas:**

| Coluna atual | Coluna nova |
|---|---|
| Worker | Cliente |
| Type (escrow/transfer) | Invoice # |
| Status (held/released) | Status (processando/confirmado) |

**PaymentsChart** — adaptar séries:
- Remover "In Escrow" / "Released"
- Adicionar: "Cobrado" (invoice sent) vs "Recebido" (invoice paid) por semana

---

#### G. Página Pública de Pagamento (`app/pay/[invoiceId]/page.tsx`) — NOVO

Fora do layout autenticado. URL: `oxfieldservices.com/pay/inv_abc123?t=<hmac-token>`

```
┌─────────────────────────────────────────┐
│  🔷 OX Field Services                   │
├─────────────────────────────────────────┤
│  Cobrança #INV-2026-001                 │
│  [Nome do Projeto]                      │
│  Emitido por: [Nome do Contratante]     │
├─────────────────────────────────────────┤
│  Itens:                                 │
│  Mão de obra fase 1 ......... R$1.500  │
│  Materiais ................... R$500   │
│  ─────────────────────────────────────  │
│  Subtotal .................. R$2.000   │
│  Taxa de processamento (2.5%).. R$50   │
│  Total a pagar ............. R$2.050   │
├─────────────────────────────────────────┤
│  [   Stripe PaymentElement   ]          │
│  (card / Pix / Boleto automático)       │
│                                         │
│  [       Pagar R$2.050       ]          │
├─────────────────────────────────────────┤
│  🔒 Pagamento seguro via Stripe         │
└─────────────────────────────────────────┘
```

**Estado "Pago":**
```
┌─────────────────────────────────────────┐
│  ✅ Pagamento confirmado!               │
│                                         │
│  Cobrança #INV-2026-001                 │
│  R$2.050 — recebido em 07/05/2026       │
│                                         │
│  [Baixar recibo PDF]                    │
└─────────────────────────────────────────┘
```

---

### OX APP CLIENT (Flutter)

---

#### A. `ValidatePhaseScreen` → Transformar em `PhaseGalleryScreen`

**Arquivo:** `lib/features/phases/validate_phase_screen.dart`

Esta é a mudança mais crítica no app cliente.

**Antes (remover completamente):**
- Botões [✓ APROVAR] e [✗ REJEITAR]
- Captura de assinatura digital
- Input de motivo de rejeição
- Lógica de liberar escrow no approve

**Depois — tela de galeria de documentação:**
```
┌──────────────────────────────────┐
│  ← Fundação e Estrutura          │
│  [in_progress]                   │
├──────────────────────────────────┤
│  Evidências do Trabalho    3 📷  │
│                                  │
│  [foto 1] [foto 2] [foto 3]      │
│                                  │
│  Nota do trabalhador:            │
│  "Fundação concluída conforme... │
├──────────────────────────────────┤
│  💬 Deixar comentário (opcional) │
│  [________________________]      │
│  [Enviar comentário]             │
└──────────────────────────────────┘
```

- Sem botão de aprovar/rejeitar
- Cliente pode deixar comentário de texto (comunicação, não gatilho de pagamento)
- Evidências são só visualização (lightbox ao tocar)

**Renomear arquivo:** `validate_phase_screen.dart` → `phase_gallery_screen.dart`

---

#### B. `PhaseDetailScreen` — Simplificar

**Arquivo:** `lib/features/phases/phase_detail_screen.dart`

**Remover:**
- Badge de status `under_review` e `rejected`
- Botão "Revisar evidências" que levava à ValidatePhaseScreen com ação de aprovar

**Manter/adaptar:**
- Lista de evidências com thumbnails
- Navegar para `PhaseGalleryScreen` (nova) ao tocar

**Status badges simplificados:**
```dart
// Antes:
PhaseStatus.evidence_uploaded → "Aguardando revisão" (amarelo)
PhaseStatus.under_review      → "Em análise" (laranja)
PhaseStatus.validated         → "Aprovado" (verde)
PhaseStatus.rejected          → "Rejeitado" (vermelho)

// Depois:
PhaseStatus.pending      → "Pendente" (cinza)
PhaseStatus.in_progress  → "Em andamento" (azul)
PhaseStatus.completed    → "Concluída" (verde)
```

---

#### C. `ProjectDetailScreen` — Adaptar timeline de fases

**Arquivo:** `lib/features/projects/project_detail_screen.dart`

**Antes:** Timeline vertical com botão "Revisar" em fases `under_review`.

**Depois:** Timeline informativa — ao tocar em qualquer fase abre `PhaseGalleryScreen` para ver as fotos.

```
Fases do Projeto
━━━━━━━━━━━━━━━━
● Fase 1: Fundação        ✅ Concluída
  3 fotos  [Ver →]

● Fase 2: Estrutura       🔵 Em andamento
  1 foto   [Ver →]

○ Fase 3: Acabamento      ⬜ Pendente
```

---

#### D. `PaymentScreen` — Reposicionar

**Arquivo:** `lib/features/payments/payment_screen.dart`

No novo modelo, o cliente **não inicia o pagamento pelo app**. O pagamento acontece pelo link público enviado por email.

**Opções:**

**Opção A (recomendada):** Remover a `PaymentScreen` do app cliente. O cliente paga pelo link no email (sem necessidade do app).

**Opção B:** Manter a tela mas reposicioná-la como "Minhas Cobranças" — o cliente vê invoices recebidas e pode pagar diretamente pelo app usando um WebView apontando para `/pay/[invoiceId]`.

```
Cobranças Recebidas
━━━━━━━━━━━━━━━━━━━
[Casa Silva — Fase 1]
R$2.050 • Vence 10/mai
[Pagar agora →]          ← abre WebView /pay/inv_abc
━━━━━━━━━━━━━━━━━━━━━━━
[Apto 301 — Fase 2]
R$1.500 • Pago ✅
```

> **Recomendação:** Opção B — mantém engajamento no app e reutiliza a página pública de pagamento.

---

#### E. `PaymentMethodsScreen` — Avaliar remoção

**Arquivo:** `lib/features/payments/payment_methods_screen.dart`

Se o cliente paga pelo link público (Stripe PaymentElement sem login), não faz sentido ter cartões salvos no app.

**Decisão:** Remover a tela e os endpoints de payment methods do cliente. O Stripe PaymentElement gerencia o pagamento de forma self-contained sem necessidade de account no app.

---

#### F. Notificações do Cliente — Adaptar

**Arquivo:** `lib/features/notifications/notifications_screen.dart`

**Notificações a remover:**
- "Fase aprovada — pagamento liberado"
- "Valor depositado no worker"

**Notificações novas:**
- "Nova cobrança recebida de [Contratante] — R$2.050" → abre tela de cobranças
- "Sua cobrança foi paga com sucesso" (confirmação)

---

### OX APP WORKER (Flutter)

---

#### A. `PhaseExecutionScreen` — Remover referência a "aguardando validação"

**Arquivo:** `lib/features/execution/phase_execution_screen.dart`

**Remover:**
- Qualquer texto/estado "Aguardando aprovação do cliente"
- Badge de status `under_review` / `evidence_uploaded`
- Fluxo de "worker aguarda cliente validar para receber"

**Manter:**
- Upload de evidências (foto, vídeo, GPS) — é a feature core de documentação
- Status `in_progress` → `completed` (worker marca fase como concluída)

**Novo estado final da fase (após worker completar):**
```
┌────────────────────────────────┐
│  ✅ Fase marcada como concluída│
│                                │
│  As evidências foram salvas e  │
│  estão disponíveis para o      │
│  cliente visualizar.           │
│                                │
│  O pagamento será solicitado   │
│  pelo gestor do projeto.       │
└────────────────────────────────┘
```

---

#### B. `EvidenceCommentsScreen` — Simplificar

**Arquivo:** `lib/features/execution/evidence_comments_screen.dart`

**Remover:**
- Lógica de "responder a rejeição do cliente"
- Campo de resposta a `rejected` feedback

**Manter:**
- Visualização de comentários informativos do cliente (não são mais rejeições)
- Upload de nova evidência adicional (worker pode adicionar fotos extras)

---

#### C. `PaymentsHistoryScreen` — Reposicionar

**Arquivo:** `lib/features/payments/payments_history_screen.dart`

No novo modelo, workers **não recebem via OX**. O contratante paga fora da plataforma.

**Opção A:** Remover a tela de pagamentos do app worker completamente. Substituir por tela de "Resumo do Trabalho" mostrando fases concluídas (sem valor financeiro).

**Opção B:** Manter a tela mas reposicionar como **"Meu Desempenho"** — mostra quantas fases foram concluídas, avaliação do contratante, histórico de projetos. Sem valores em dinheiro.

```
Meu Desempenho
━━━━━━━━━━━━━━
Fases concluídas este mês: 8
Avaliação média: ⭐⭐⭐⭐⭐ 4.8
Projetos ativos: 2
━━━━━━━━━━━━━━
Histórico
● Casa Silva — Fase 2  ✅  02/mai
● Apto 301 — Fase 1   ✅  28/abr
```

> **Recomendação:** Opção B — mantém engajamento sem criar expectativa financeira via plataforma.

---

#### D. `WorkerProfileScreen` — Stripe Connect vira opt-in

**Arquivo:** `lib/features/profile/worker_profile_screen.dart`

**Antes:**
```
⚠️ Configure seu banco para receber pagamentos
[Configurar Stripe Connect]  ← bloqueador proeminente
```

**Depois:**
```
Conta Bancária (opcional)
Configure para receber pagamentos direto pela plataforma
[Configurar →]  ← menos prominente, sem bloqueador
```

Remove o banner de alerta e o estado de "não pode trabalhar sem Stripe Connect". A seção vira uma configuração opcional no perfil.

---

#### E. Notificações do Worker — Adaptar

**Remover notificações:**
- "Fase validada — pagamento de R$X liberado"
- "Transferência recebida"

**Adicionar notificações:**
- "Fase marcada como concluída — [Contratante] foi notificado" (confirmação de upload)
- "Comentário do cliente na fase [X]" (comunicação)

---

## Resumo do Impacto por Arquivo

### Backend (ox-backend)
| Arquivo | Ação |
|---|---|
| `prisma/schema.prisma` | Adicionar Invoice, InvoiceItem; modificar EscrowTxn; simplificar PhaseStatus |
| `payments/payments.service.ts` | Remover @OnEvent phase.validated; simplificar advanceProject |
| `payments/stripe.service.ts` | Adicionar createPaymentLink; manter o resto |
| `payments/stripe-webhook.controller.ts` | Adaptar handler payment_intent.succeeded |
| `payments/invoice.service.ts` | **NOVO** |
| `payments/invoice.controller.ts` | **NOVO** |
| `notifications/email.service.ts` | **NOVO** |
| `phases/phases.service.ts` | Simplificar transições de status; remover emissão de phase.validated |

### ox-admin (Next.js)
| Arquivo | Ação |
|---|---|
| `app/[locale]/(dashboard)/page.tsx` | Atualizar KPIs do dashboard |
| `app/[locale]/(dashboard)/payments/page.tsx` | Adaptar KPIs, colunas da tabela, chart |
| `app/[locale]/(dashboard)/projects/[id]/page.tsx` | Adicionar botão "Enviar cobrança" por fase |
| `components/features/projects/PhaseTimeline.tsx` | Remover Validar/Rejeitar; simplificar status badges; adicionar botão Invoice |
| `app/[locale]/(dashboard)/invoices/page.tsx` | **NOVO** — listagem de cobranças |
| `components/features/invoices/CreateInvoiceForm.tsx` | **NOVO** — formulário com line items |
| `app/pay/[invoiceId]/page.tsx` | **NOVO** — página pública de pagamento (fora do layout auth) |
| `components/ui/sidebar.tsx` ou nav | Adicionar item "Cobranças" no menu Financial |

### ox-app-client (Flutter)
| Arquivo | Ação |
|---|---|
| `features/phases/validate_phase_screen.dart` | **TRANSFORMAR** → `phase_gallery_screen.dart` (remover approve/reject) |
| `features/phases/phase_detail_screen.dart` | Remover badges under_review/rejected; adaptar navegação |
| `features/projects/project_detail_screen.dart` | Adaptar timeline; remover botão "Revisar" |
| `features/payments/payment_screen.dart` | **REPOSICIONAR** → tela de cobranças recebidas com WebView |
| `features/payments/payment_methods_screen.dart` | **REMOVER** (cliente paga pelo link público) |
| `features/notifications/notifications_screen.dart` | Adaptar textos de notificação |
| `router/app_router.dart` | Atualizar rotas (remover validate, adicionar gallery) |

### ox-app-worker (Flutter)
| Arquivo | Ação |
|---|---|
| `features/execution/phase_execution_screen.dart` | Remover estado "aguardando validação"; adaptar estado final |
| `features/execution/evidence_comments_screen.dart` | Remover lógica de resposta a rejeição |
| `features/payments/payments_history_screen.dart` | **REPOSICIONAR** → tela "Meu Desempenho" (sem valores financeiros) |
| `features/profile/worker_profile_screen.dart` | Tornar Stripe Connect opt-in (sem bloqueador) |
| `features/profile/stripe_connect_provider.dart` | Remover verificação obrigatória do flow principal |
| `features/notifications/notifications_screen.dart` | Adaptar textos de notificação |

---

*Plano criado em 2026-05-07. Aproveita ~70% do código de pagamentos existente.*
