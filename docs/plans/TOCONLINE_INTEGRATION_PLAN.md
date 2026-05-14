# Plano de Integração TOConline — Faturação Eletrónica

**Data:** 2026-05-13
**Estado:** Rascunho
**Responsável:** Equipa Backend Ox Field Services

---

## 1. Objetivo

Integrar o TOConline (software de faturação certificado AT) ao backend da plataforma Ox Field Services para emissão automática de faturas legais portuguesas sempre que uma `Invoice` interna for marcada como paga ou enviada, garantindo conformidade fiscal (AT, SAFT-PT) sem substituir o fluxo de pagamentos Stripe existente.

---

## 2. Contexto & Âmbito

### O que já existe (Ox)

| Camada | Situação atual |
|--------|---------------|
| `Invoice` (Prisma) | Modelo interno com status `draft → sent → paid → overdue` |
| Stripe | Payment Links + PaymentIntents para cobrança ao cliente |
| `invoice.service.ts` | CRUD completo de faturas internas |
| Email (Resend) | Envio de faturas em HTML |
| HubSpot | Sync de deals/contacts já implementado |

### O que o TOConline irá acrescentar

- Emissão de **fatura fiscal certificada** (FT / FS / FR) comunicada à AT
- Número de fatura sequencial legalmente válido
- PDF fiscal com QR code ATCUD
- Exportação SAFT-PT automática (obrigação fiscal mensal)
- Conformidade com legislação portuguesa de faturação (Decreto-Lei 28/2019)

### Fora do âmbito desta integração

- Contabilidade automática (TOConline tem módulo separado)
- Faturação de fornecedores / compras
- Substituição do sistema de escrow/pagamentos Stripe

---

## 3. Arquitetura da Integração

```
┌──────────────────────────────────────────────────────────┐
│                    Ox Backend (NestJS)                    │
│                                                          │
│  InvoiceService          TOConlineModule (novo)          │
│  ┌────────────┐          ┌─────────────────────────┐     │
│  │ markAsSent │──event──▶│  TOConlineService       │     │
│  │ markAsPaid │          │  - syncClient()         │     │
│  └────────────┘          │  - createFiscalInvoice()│     │
│                          │  - communicateToAT()    │     │
│  Invoice (Prisma)        │  - downloadPDF()        │     │
│  + toconlineDocId?String └────────────┬────────────┘     │
│  + toconlineStatus?String             │ HTTP REST         │
│  + fiscalInvoiceNumber?String         │                   │
└──────────────────────────────────────┼───────────────────┘
                                       │
                          ┌────────────▼────────────┐
                          │   TOConline API          │
                          │   api-docs.toconline.pt  │
                          │                          │
                          │  /api/v1/customers       │
                          │  /api/v1/commercial_     │
                          │    sales_documents       │
                          │  /send_document_at_      │
                          │    webservice            │
                          └─────────────────────────┘
```

### Fluxo de dados

```
Invoice criada (Ox)
      │
      ▼
[M2] Trigger: Invoice sent/paid
      │
      ├─▶ [M3] Sync/criar cliente no TOConline
      │          (se não existir toconlineClientId)
      │
      ├─▶ [M3] Criar documento de venda no TOConline
      │          → retorna toconlineDocId + número fiscal
      │
      ├─▶ [M4] Comunicar documento à AT
      │          (via send_document_at_webservice)
      │
      ├─▶ [M4] Download PDF fiscal
      │          → guardar no Supabase Storage
      │
      └─▶ [M5] Enviar PDF ao cliente por email (Resend)
                + actualizar Invoice com números fiscais
```

---

## 4. Milestones de Implementação

### M1 — Setup & Configuração (Estimativa: 0.5 dia)

**Tarefas:**
- [ ] Criar conta TOConline e obter credenciais API (ficheiro `Empresa > Dados API`)
- [ ] Adicionar variáveis de ambiente ao `.env` e ao `docker-compose`
- [ ] Criar módulo `TOConlineModule` em `/ox-backend/src/modules/toconline/`
- [ ] Configurar `HttpModule` do NestJS com base URL e headers de autenticação
- [ ] Testar autenticação Bearer contra `GET /api/v1/company`

**Env vars a adicionar:**
```env
TOCONLINE_API_URL=https://app.toconline.pt
TOCONLINE_ACCESS_TOKEN=<token_do_ficheiro_de_config>
TOCONLINE_AT_USERNAME=<nif_portal_financas>
TOCONLINE_AT_PASSWORD_BASE64=<password_em_base64>
TOCONLINE_DEFAULT_TAX_CODE=NOR
TOCONLINE_DOCUMENT_TYPE=FT
```

---

### M2 — Schema Prisma: campos TOConline na Invoice (Estimativa: 0.5 dia)

**Migration Prisma:**
```prisma
model Invoice {
  // ... campos existentes ...

  // TOConline
  toconlineDocId        String?   // ID do documento no TOConline
  toconlineDocNumber    String?   // Número fiscal (ex: "FT 2024/1")
  toconlineStatus       String?   // "pending" | "sent_at" | "error"
  toconlinePdfUrl       String?   // URL do PDF no Supabase Storage
  toconlineSentAt       DateTime? // Quando foi comunicado à AT
}

model Customer {
  // ... campos existentes ...
  toconlineClientId     String?   // ID do cliente no TOConline
}
```

**Tarefas:**
- [ ] Criar e aplicar migração Prisma
- [ ] Actualizar DTOs de Invoice com novos campos (readonly — não expostos para edição)

---

### M3 — TOConlineService: Clientes & Documentos (Estimativa: 1.5 dias)

**Estrutura de ficheiros:**
```
src/modules/toconline/
├── toconline.module.ts
├── toconline.service.ts
├── toconline-client.service.ts   # CRUD de clientes
├── toconline-invoice.service.ts  # CRUD de documentos de venda
├── dto/
│   ├── create-toconline-invoice.dto.ts
│   └── toconline-client.dto.ts
└── types/
    └── toconline.types.ts
```

**`toconline-client.service.ts` — Sync de clientes:**
```typescript
// POST /api/v1/customers
async syncClient(invoice: Invoice): Promise<string> {
  // 1. Verificar se o cliente já tem toconlineClientId
  // 2. Se não, criar cliente com NIF, nome, email, morada
  // 3. Guardar toconlineClientId no registo Customer/Invoice
  // Retorna: toconlineClientId
}
```

**Mapeamento Invoice Ox → Cliente TOConline:**

| Campo Ox (`Invoice`) | Campo TOConline | Obrigatório |
|----------------------|-----------------|-------------|
| `clientName` | `company_name` | ✅ |
| `clientEmail` | `email` | ✅ |
| `clientNif` (novo campo) | `tax_id` | Recomendado |
| `clientPhone` | `phone` | Não |
| `clientAddress` | `address` | Não |

**`toconline-invoice.service.ts` — Criação de documento:**
```typescript
// POST /api/v1/commercial_sales_documents
async createFiscalInvoice(invoice: Invoice): Promise<{ docId: string; docNumber: string }> {
  // Mapeamento de InvoiceItems para lines
  // document_type: "FT" (padrão) | "FR" se pagar na hora
  // Retorna imutável — não há PUT/DELETE
}
```

**Mapeamento Invoice Ox → Documento TOConline:**

| Campo Ox | Campo TOConline | Notas |
|----------|-----------------|-------|
| `invoice.clientName` | `customer_business_name` | ✅ obrigatório |
| `invoice.items[]` | `lines[]` | ✅ obrigatório |
| `item.description` | `lines[].description` | ✅ |
| `item.quantity` | `lines[].quantity` | ✅ |
| `item.unitPrice` | `lines[].unit_price` | ✅ |
| `invoice.dueDate` | `due_date` | Opcional |
| `FT` / `FR` | `document_type` | Env var |
| `NOR` (23%) | `lines[].tax_code` | Padrão PT |
| `invoice.totalAmount` | — (calculado pelo TOConline) | — |

**Tarefas:**
- [ ] Implementar `syncClient()` com upsert por email/NIF
- [ ] Implementar `createFiscalInvoice()` com mapeamento completo
- [ ] Tratamento de erros: TOConline retorna documentos imutáveis — em caso de erro, registar e alertar (não tentar re-criar silenciosamente)
- [ ] Unit tests com mocks do HttpService

---

### M4 — Comunicação AT & PDF (Estimativa: 1 dia)

**Comunicar documento à AT:**
```typescript
// PATCH /send_document_at_webservice
async communicateToAT(toconlineDocId: string): Promise<void> {
  // Payload: { entity_username, entity_password (base64) }
  // Actualiza toconlineStatus = "sent_at" + toconlineSentAt
}
```

**Download e armazenamento do PDF:**
```typescript
// GET /api/v1/commercial_sales_documents/{id}/download_pdf
async downloadAndStorePdf(toconlineDocId: string, invoiceId: string): Promise<string> {
  // Download do PDF fiscal
  // Upload para Supabase Storage bucket "invoices-fiscal"
  // Retorna URL pública
  // Actualiza Invoice.toconlinePdfUrl
}
```

**Tarefas:**
- [ ] Implementar `communicateToAT()` com credenciais cifradas em env var
- [ ] Implementar `downloadAndStorePdf()` usando SupabaseService existente
- [ ] Criar bucket `invoices-fiscal` no Supabase (com RLS — só admins)
- [ ] Tratar erros de comunicação AT (credenciais inválidas, timeout, documento já comunicado)

---

### M5 — Event Listeners & Orquestração (Estimativa: 1 dia)

**Integrar no fluxo existente via EventEmitter2:**

```typescript
// toconline.listener.ts
@OnEvent('invoice.sent')
async handleInvoiceSent(payload: { invoiceId: string }) {
  await this.orchestrateFiscalFlow(payload.invoiceId);
}

@OnEvent('invoice.paid')
async handleInvoicePaid(payload: { invoiceId: string }) {
  // Só emite FR (Fatura-Recibo) se ainda não tiver sido emitida FT
  await this.orchestrateFiscalFlow(payload.invoiceId);
}

private async orchestrateFiscalFlow(invoiceId: string): Promise<void> {
  // 1. syncClient()
  // 2. createFiscalInvoice()
  // 3. communicateToAT()
  // 4. downloadAndStorePdf()
  // 5. Enviar email com PDF fiscal (via EmailService existente)
  // 6. Actualizar Invoice com toconlineDocId, toconlineDocNumber, toconlinePdfUrl
}
```

**Emitir eventos no InvoiceService existente:**
```typescript
// invoice.service.ts — adicionar ao markAsSent() e markAsPaid()
this.eventEmitter.emit('invoice.sent', { invoiceId: invoice.id });
```

**Tarefas:**
- [ ] Criar `ToconlineListener` com handlers para `invoice.sent` e `invoice.paid`
- [ ] Adicionar emissão de eventos no `invoice.service.ts`
- [ ] Registar `TOConlineModule` no `AppModule`
- [ ] E2E test do fluxo completo (sandbox TOConline)
- [ ] Adicionar retry com backoff exponencial para falhas de rede (Bull queue opcional)

---

### M6 — Admin Dashboard: visibilidade fiscal (Estimativa: 0.5 dia)

**No painel admin (`/ox-admin/app/.../invoices/[id]/`):**
- [ ] Mostrar número de fatura fiscal (`toconlineDocNumber`)
- [ ] Badge de estado AT (`toconlineStatus`: pendente / comunicado / erro)
- [ ] Botão "Descarregar PDF Fiscal" (link para `toconlinePdfUrl`)
- [ ] Botão "Re-comunicar AT" (para casos de erro — chama endpoint admin)

**Novo endpoint admin:**
```
POST /admin/invoices/:id/communicate-at
```

---

## 5. Autenticação TOConline

A API usa **Bearer Token** obtido via ficheiro de configuração descarregado em `Empresa > Dados API` no painel TOConline.

```http
Authorization: Bearer <TOCONLINE_ACCESS_TOKEN>
Content-Type: application/vnd.api+json
```

O token não expira automaticamente (confirmar com suporte TOConline). Renovação manual via painel.

---

## 6. Tipos de Documento & IVA

| Tipo | Código | Quando usar |
|------|--------|-------------|
| Fatura | `FT` | Emissão padrão (pagamento diferido) |
| Fatura Simplificada | `FS` | Clientes sem NIF, valor < 1000€ |
| Fatura-Recibo | `FR` | Pagamento imediato (gera recibo automático) |

| IVA | Código | Taxa |
|-----|--------|------|
| Normal | `NOR` | 23% |
| Intermédia | `INT` | 13% |
| Reduzida | `RED` | 6% |
| Isento | `ISE` | 0% |

Para serviços de campo (field services), usar `NOR` (23%) por defeito. Serviços com isenção IVA devem incluir motivo de isenção (`tax_exemption_reason`).

---

## 7. Considerações de Compliance

### Imutabilidade dos documentos
O TOConline **não permite editar ou cancelar** documentos após criação. Para anular uma fatura, é necessário emitir uma **Nota de Crédito** (`NC`). O sistema Ox deve:
- Nunca criar duplicados (verificar `toconlineDocId` antes de criar)
- Implementar lógica de anulação via nota de crédito quando `Invoice` for cancelada

### SAFT-PT
O TOConline gera automaticamente o ficheiro SAFT-PT para submissão mensal à AT. Nenhuma acção adicional do backend é necessária — o ficheiro é exportado manualmente pelo contabilista via painel.

### Numeração sequencial
O TOConline gere a numeração fiscal sequencial automaticamente. O número fiscal (`toconlineDocNumber`) deve ser guardado na `Invoice` Ox para referência cruzada.

### Retenção na fonte
Para serviços sujeitos a retenção (ex: prestadores individuais), configurar o campo `retention_percentage` na linha de documento.

---

## 8. Tratamento de Erros

| Cenário | Estratégia |
|---------|-----------|
| TOConline indisponível | Retry com backoff (3x), depois alertar admin |
| Credenciais AT inválidas | Alertar imediatamente, não bloquear pagamento |
| Documento já criado (duplicado) | Verificar `toconlineDocId` antes — nunca recriar |
| PDF indisponível | Retry após 30s (TOConline pode demorar a gerar) |
| Cliente sem NIF | Emitir `FS` (Fatura Simplificada) em vez de `FT` |

Todos os erros devem ser registados em tabela `ToconlineLog` ou via `console.error` estruturado com `invoiceId` + `errorCode` + `rawResponse`.

---

## 9. Variáveis de Ambiente

```env
# TOConline API
TOCONLINE_API_URL=https://app.toconline.pt
TOCONLINE_ACCESS_TOKEN=<obter_em_empresa_dados_api>

# Credenciais Portal das Finanças (para comunicação AT)
TOCONLINE_AT_USERNAME=<nif_da_empresa>
TOCONLINE_AT_PASSWORD_BASE64=<password_portal_financas_em_base64>

# Configurações fiscais padrão
TOCONLINE_DEFAULT_DOCUMENT_TYPE=FT
TOCONLINE_DEFAULT_TAX_CODE=NOR
```

---

## 10. Dependências & Pré-requisitos

- [ ] Conta TOConline activa com plano que inclui API (confirmar plano)
- [ ] Credenciais Portal das Finanças da empresa emissora
- [ ] NIF dos clientes a recolher no formulário de criação de Invoice
- [ ] Bucket `invoices-fiscal` criado no Supabase Storage
- [ ] Certificado AT activo na conta TOConline

---

## 11. Ordem de Execução Sugerida

```
M1 (Setup) → M2 (Schema) → M3 (Service) → M4 (AT + PDF) → M5 (Events) → M6 (UI)
```

Estimativa total: **~5 dias de desenvolvimento** + testes.

---

## 12. Referências

- [Documentação API TOConline](https://api-docs.toconline.pt)
- [Documentos de Venda — Endpoints](https://api-docs.toconline.pt/apis/vendas/documentos-de-venda)
- [Comunicação de Documentos à AT](https://api-docs.toconline.pt/apis/vendas/comunicacao-de-documentos-a-at)
- [Produtos e Serviços — API](https://api-docs.toconline.pt/apis/empresa/produtos-e-servicos)
- [HubSpot Integration Plan](./HUBSPOT_INTEGRATION_PLAN.md) — referência de padrão de integração seguido no projeto
