# Plano: Worker Assignment — Modelo CompanyCam

> **Data:** 2026-05-07  
> **Contexto:** O sistema atual suporta apenas 1 worker por projeto (via `Contract`). Este plano introduz multi-worker assignment inspirado no modelo CompanyCam: atribuição direta pelo admin, grupos/crews, acesso por tarefa/fase, controle de visibilidade e notificação em cascata.  
> **Escopo:** Backend + ox-admin (web). Mudanças nos apps Flutter estão em [`WORKER_ASSIGNMENT_FLUTTER_PLAN.md`](WORKER_ASSIGNMENT_FLUTTER_PLAN.md).

---

## Diagnóstico do Estado Atual

| Aspecto | Estado Atual |
|---|---|
| Workers por projeto | 1 (via `Contract` com `workerId` único) |
| Forma de seleção | Admin escolhe via matching de candidatos |
| Aceitação pelo worker | Automática após assign (sem aceite explícito) |
| Visibilidade de projetos | Worker vê todos os projetos em que tem contrato |
| Grupos/Crews | Não existe |
| Tarefas por worker | Não existe (fases são do projeto, não do worker) |

## Modelo CompanyCam (referência)

- **Atribuição direta** pelo admin — sem aceite do worker
- **Múltiplos workers** por projeto simultaneamente
- **Grupos** (ex: "Truck 1") para atribuir crew inteiro de uma vez
- **Acesso restrito**: workers "Restricted" só veem projetos atribuídos a eles
- **Task-level assignment**: tarefas específicas atribuídas a workers individuais
- **Notificação automática** ao ser atribuído (push + in-app)

---

## Fases de Implementação

| Fase | Tema | Estado |
|------|------|--------|
| **1** | Multi-worker por projeto (foundation) | **Concluída** |
| **2** | Crews / grupos | **Concluída** |
| **3** | Task-level (fases por worker) | **Concluída** |
| **4** | Worker access tiers / visibilidade | **Concluída** |
| **5** | UX polish & notificações | **Concluída** |
| **6** | Portal web do cliente | **Concluída** |

---

### Fase 1 — Multi-Worker por Projeto (Foundation) ✅ **Concluída**

**Objetivo:** Quebrar a restrição de 1 worker/projeto e permitir N workers atribuídos a um mesmo projeto.

#### 1.1 Backend — Novo modelo `ProjectAssignment` ✅

**Arquivo:** `ox-backend/prisma/schema.prisma`

Adicionar modelo intermediário separando a atribuição da lógica financeira do `Contract`:

```prisma
model ProjectAssignment {
  id         String   @id @default(uuid())
  projectId  String
  workerId   String
  role       AssignmentRole @default(field_worker)
  assignedAt DateTime @default(now())
  assignedBy String   // userId do admin que atribuiu
  removedAt  DateTime?
  removedBy  String?

  project    Project  @relation(fields: [projectId], references: [id])
  worker     Worker   @relation(fields: [workerId], references: [id])
  assigner   User     @relation("AssignedBy", fields: [assignedBy], references: [id])

  @@unique([projectId, workerId])
  @@map("project_assignments")
}

enum AssignmentRole {
  lead_worker    // worker responsável principal (mantém contrato)
  field_worker   // worker de apoio/equipe
  supervisor
}
```

**Relações a adicionar:**
- `Project.assignments ProjectAssignment[]`
- `Worker.assignments ProjectAssignment[]`

**Migração Prisma:**
```bash
npx prisma migrate dev --name add_project_assignments
```

#### 1.2 Backend — AssignmentsModule ✅

Criar `ox-backend/src/modules/assignments/`:

**`assignments.service.ts`** — métodos principais:
- `assign(projectId, workerId, adminUserId, role?)` — cria `ProjectAssignment`, emite `worker.assigned_to_project`
- `unassign(projectId, workerId, adminUserId)` — seta `removedAt`, emite `worker.removed_from_project`
- `listByProject(projectId)` — retorna workers atribuídos com role e status
- `listByWorker(workerId)` — projetos visíveis para o worker
- Validações: worker `available === true`; não atribuir se já atribuído; respeitar status do projeto

**`assignments.controller.ts`** — rotas:
```
POST   /projects/:id/assignments          (admin) → assign
DELETE /projects/:id/assignments/:workerId (admin) → unassign
GET    /projects/:id/assignments           (admin) → listByProject
GET    /workers/:id/assignments            (admin) → listByWorker
```

#### 1.3 Backend — Notificações ✅

Adicionar ao `notifications.listeners.ts`:

- `worker.assigned_to_project` → notifica worker: "Você foi atribuído ao projeto {title}"
- `worker.removed_from_project` → notifica worker: "Você foi removido do projeto {title}"

Adicionar tipos no enum `NotificationType`:
- `worker_assigned_to_project`
- `worker_removed_from_project`

#### 1.4 Admin UI — Página de Atribuições do Projeto ✅

**Arquivo novo:** `ox-admin/components/features/assignments/AssignmentsPanel.tsx`

Layout:
```
┌────────────────────────────────────────────┐
│  Workers no Projeto                 [+ Atribuir] │
├────────────────────────────────────────────┤
│  Avatar  Nome         Role        Ação     │
│  [img]   João Silva   Lead Worker [Remover]│
│  [img]   Ana Costa    Field Worker[Remover]│
│  [img]   Carlos...    Supervisor  [Remover]│
└────────────────────────────────────────────┘
```

- Botão **"+ Atribuir Worker"** abre modal de busca/seleção
- Modal: lista workers disponíveis com filtro por nome e skill
- Dropdown de `role` ao atribuir
- Confirmação antes de remover
- Badge de status (disponível/em projeto)

**Arquivo novo:** `ox-admin/components/features/assignments/AssignWorkerModal.tsx`

Layout do modal:
```
┌─────────────────────────────────────┐
│  Atribuir Worker ao Projeto         │
│  🔍 [Buscar por nome ou skill...]   │
│  ─────────────────────────────────  │
│  ○ João Silva    ⭐4.8  ✓ disponível │
│    Skills: Elétrica, Hidráulica     │
│  ○ Ana Costa     ⭐4.5  ✓ disponível │
│    Skills: Pintura, Acabamento      │
│  ─────────────────────────────────  │
│  Role: [Lead Worker ▼]              │
│  [Cancelar]           [Confirmar]   │
└─────────────────────────────────────┘
```

**React Query hooks** — `ox-admin/lib/queries/useAssignments.ts`:
- `useProjectAssignments(projectId)`
- `useAssignWorker(projectId)`
- `useUnassignWorker(projectId)`

**Integração na página do projeto** (`/projects/[id]/page.tsx`):
- Adicionar tab ou seção "Equipe" com `AssignmentsPanel`
- Manter `MatchingPage` para seleção do `lead_worker` (quem tem contrato financeiro)

---

### Fase 2 — Crews / Grupos de Workers ✅ **Concluída**

**Objetivo:** Permitir que admins criem grupos reutilizáveis (ex: "Equipe Norte", "Truck 2") para atribuição em lote.

#### 2.1 Backend — Modelo `Crew` ✅

```prisma
model Crew {
  id          String      @id @default(uuid())
  name        String
  description String?
  organizationId String
  createdAt   DateTime    @default(now())
  createdBy   String

  members     CrewMember[]
  organization Organization @relation(...)
  @@map("crews")
}

model CrewMember {
  crewId    String
  workerId  String
  addedAt   DateTime @default(now())

  crew      Crew   @relation(fields: [crewId], references: [id])
  worker    Worker @relation(fields: [workerId], references: [id])

  @@id([crewId, workerId])
  @@map("crew_members")
}
```

#### 2.2 Backend — CrewsModule ✅

Rotas:
```
POST   /crews              (admin) → criar crew
GET    /crews              (admin) → listar crews da org
PATCH  /crews/:id          (admin) → renomear
DELETE /crews/:id          (admin) → deletar
POST   /crews/:id/members  (admin) → adicionar worker ao crew
DELETE /crews/:id/members/:workerId (admin) → remover worker

POST   /projects/:id/assign-crew  (admin) → atribuir crew inteiro ao projeto
  body: { crewId: string, role?: AssignmentRole }
  → cria ProjectAssignment para cada membro ativo do crew
```

#### 2.3 Admin UI — Gerenciamento de Crews ✅

**Nova página:** `ox-admin/app/[locale]/(dashboard)/crews/page.tsx`

Layout:
```
┌─────────────────────────────────────────────┐
│  Equipes / Crews                  [+ Nova Equipe] │
├──────────────────┬──────────────────────────┤
│  Equipe Norte    │  Membros da Equipe Norte  │
│  4 workers       │  ─────────────────────── │
│                  │  [img] João S. — Lead     │
│  Equipe Sul      │  [img] Ana C. — Field     │
│  3 workers       │  [img] Carlos M. — Field  │
│                  │  [img] Rita L. — Superv.  │
│  [+ Nova Equipe] │  [+ Adicionar Membro]     │
└──────────────────┴──────────────────────────┘
```

**Aprimoramento no `AssignWorkerModal`:**
- Tab "Worker Individual" / "Atribuir Equipe"
- Ao selecionar equipe → preview dos membros antes de confirmar

---

### Fase 3 — Task-Level Assignment (Fases por Worker) ✅ **Concluída**

**Objetivo:** Atribuir fases/tarefas específicas do projeto a workers específicos da equipe.

#### 3.1 Backend — Adicionar `assignedWorkerId` em `Phase` ✅

**Arquivo:** `ox-backend/prisma/schema.prisma`

```prisma
model Phase {
  // ... campos existentes ...
  assignedWorkerId String?
  assignedWorker   Worker? @relation("PhaseWorker", fields: [assignedWorkerId], references: [id])
}
```

Rota existente de update de fase deve aceitar `assignedWorkerId`:
```
PATCH /projects/:id/phases/:phaseId
  body: { assignedWorkerId?: string }
  validação: worker deve estar em ProjectAssignment do projeto
```

#### 3.2 Admin UI — Atribuição por Fase na Timeline ✅

**Arquivo:** `ox-admin/components/features/projects/PhaseTimeline.tsx`

Adicionar coluna/campo "Responsável" em cada fase:

```
┌──────────────────────────────────────────────────────┐
│ Fase 1: Instalação Elétrica      Status: pending      │
│ Prazo: 15/05/2026                                     │
│ Responsável: [João Silva ▼]  ← dropdown com workers  │
│                                  atribuídos ao projeto│
└──────────────────────────────────────────────────────┘
```

- Dropdown populado pelos workers em `ProjectAssignment` do projeto
- Salva via `PATCH /projects/:id/phases/:phaseId`
- Badge com avatar do worker responsável na visualização compacta

**App Worker** (futuro): Worker vê apenas as fases atribuídas a ele no projeto.

---

### Fase 4 — Controle de Visibilidade (Worker Access Tiers) ✅ **Concluída**

**Objetivo:** Workers "restricted" só veem projetos em que foram atribuídos. Workers "standard" veem todos.

#### 4.1 Backend — Campo `accessTier` no Worker ✅

```prisma
model Worker {
  // ... campos existentes ...
  accessTier WorkerAccessTier @default(standard)
}

enum WorkerAccessTier {
  standard    // vê todos os projetos
  restricted  // vê apenas projetos com ProjectAssignment
}
```

#### 4.2 Backend — Filtro de Projetos para Workers ✅

No endpoint de listagem de projetos usada pelo worker app:
```
GET /projects  (worker)
→ se accessTier === 'restricted': retorna apenas projetos com assignment ativo
→ se accessTier === 'standard': retorna todos
```

#### 4.3 Admin UI — Configuração do AccessTier ✅

**Arquivo:** `ox-admin/app/[locale]/(dashboard)/workers/[id]/page.tsx`

Adicionar campo no perfil do worker:
```
Visibilidade de Projetos
  ○ Standard   (acessa todos os projetos)
  ● Restricted (acessa apenas projetos atribuídos)
```

---

### Fase 5 — UX Polish & Notificações ✅ **Concluída**

#### 5.1 Dashboard do Admin — Widget "Projetos sem Workers" ✅

**Arquivo:** `ox-admin/app/[locale]/(dashboard)/page.tsx`

Adicionar card de alerta:
```
┌────────────────────────────────────┐
│ ⚠️  3 projetos ativos sem workers  │
│ atribuídos                         │
│ [Ver projetos →]                   │
└────────────────────────────────────┘
```

Query: projetos com `status NOT IN ['draft', 'closed']` e `assignments` vazio.

#### 5.2 Página de Projeto — Aba "Equipe" ✅

**Arquivo:** `ox-admin/app/[locale]/(dashboard)/projects/[id]/page.tsx`

Reorganizar tabs da página de projeto para incluir "Equipe":

```
[ Detalhes ] [ Equipe ] [ Fases ] [ Pagamentos ] [ Documentos ]
                ↑
         AssignmentsPanel aqui
         + link para MatchingPage (Lead Worker)
```

#### 5.3 Lista de Workers — Badge "Em Projeto" ✅

**Arquivo:** `ox-admin/app/[locale]/(dashboard)/workers/page.tsx`

Adicionar coluna/badge mostrando quantos projetos ativos o worker tem atribuídos:
```
João Silva  ⭐4.8  Elétrica  [2 projetos ativos]  [Perfil]
```

#### 5.4 Notificações — Centro de Notificações ✅

Garantir que `worker.assigned_to_project` e `worker.removed_from_project` apareçam no painel de notificações do admin e no app worker com deep-link para o projeto.

---

### Fase 6 — Portal Web do Cliente (Modelo CompanyCam) ✅ **Concluída**

**Objetivo:** Oferecer ao cliente do contratante acesso ao projeto via link público no navegador — sem precisar instalar o app Flutter. Inspirado no "Guest Access" e "Project Timeline" do CompanyCam. É **aditivo**: o app Flutter continua funcionando normalmente para clientes que o têm instalado.

#### Como funciona

```
Admin gera link de acompanhamento no InvitePanel
    │
    └─ oxfieldservices.com/project/<token>
            │
            └─ Cliente abre no navegador (sem login, sem app)
                    ├─ Vê timeline de fases + status
                    ├─ Vê galeria de fotos/evidências
                    ├─ Pode deixar comentários (opcional)
                    └─ Acessa link de pagamento da invoice (já previsto no PAYMENTS_PIVOT)
```

#### 6.1 Backend — Endpoint público de projeto

**Arquivo:** `ox-backend/src/modules/projects/projects.controller.ts`

Novo endpoint público (sem guard de autenticação):

```
GET /projects/public/:token
  → valida token HMAC (mesmo padrão de /invites e /invoices)
  → retorna: título, status, fases (nome, status, evidências públicas), cliente
  → NÃO retorna: valores financeiros, dados internos, workers, org
```

**Geração do token** em `ProjectsService`:

```typescript
generatePublicToken(projectId: string): string
  // HMAC-SHA256(projectId, OX_PROJECT_LINK_SECRET)
  // mesmo padrão já adotado no InvoiceService
```

**Novo env var:** `OX_PROJECT_LINK_SECRET=<random-32-chars>`

#### 6.2 Backend — Comentários públicos por fase (opcional)

**Arquivo:** `ox-backend/prisma/schema.prisma`

```prisma
model PhaseComment {
  id        String   @id @default(uuid())
  phaseId   String
  phase     ProjectPhase @relation(fields: [phaseId], references: [id])
  authorName String  // nome livre — cliente não tem conta
  body      String
  createdAt DateTime @default(now())

  @@map("phase_comments")
}
```

Rota pública:
```
POST /projects/public/:token/phases/:phaseId/comments
  body: { authorName, body }
  → cria PhaseComment; emite evento phase.client_commented
  → notifica admin e workers atribuídos à fase
```

#### 6.3 Admin UI — Botão "Link de Acompanhamento" no InvitePanel

**Arquivo:** `ox-admin/components/features/projects/InvitePanel.tsx`

Adicionar nova seção abaixo do link de convite existente:

```
┌──────────────────────────────────────────────────┐
│  Link de acesso ao app          [Gerar convite]  │
│  oxfieldservices.com/i/abc...   [Copiar][WhatsApp]│
├──────────────────────────────────────────────────┤
│  Link de acompanhamento web  ← NOVO              │
│  oxfieldservices.com/project/xyz...              │
│  [Copiar] [WhatsApp]                             │
│  ⓘ Cliente vê fotos e progresso sem instalar app │
└──────────────────────────────────────────────────┘
```

- Link gerado automaticamente ao criar o projeto (sem expiração, pode ser regenerado)
- Botão "Regenerar link" invalida o token anterior

**React Query hook** — adicionar em `ox-admin/lib/queries/useProjects.ts`:
- `useProjectPublicLink(projectId)` → `GET /projects/:id/public-token`
- `useRegeneratePublicLink(projectId)` → `POST /projects/:id/public-token/regenerate`

#### 6.4 Página pública de acompanhamento (ox-admin)

**Novo arquivo:** `ox-admin/app/project/[token]/page.tsx` (fora do layout autenticado — mesmo padrão de `app/pay/[invoiceId]/page.tsx`)

Layout:

```
┌─────────────────────────────────────────────────┐
│  🔷 OX Field Services                           │
│  Casa Silva — Reforma Completa                  │
│  Status: Em Execução                            │
├─────────────────────────────────────────────────┤
│  PROGRESSO DAS FASES                            │
│                                                 │
│  ● Fase 1: Fundação          ✅ Concluída       │
│    📷 5 fotos  [Ver galeria →]                  │
│                                                 │
│  ● Fase 2: Estrutura         🔵 Em andamento    │
│    📷 2 fotos  [Ver galeria →]                  │
│    💬 [Deixar comentário]                       │
│                                                 │
│  ○ Fase 3: Acabamento        ⬜ Pendente        │
├─────────────────────────────────────────────────┤
│  💳 Cobranças Pendentes                         │
│  INV-001 — R$2.050  Vence 10/mai               │
│  [Pagar agora →]  ← link para /pay/[invoiceId] │
└─────────────────────────────────────────────────┘
```

**Componentes a criar:**
- `ox-admin/components/public/ProjectTimeline.tsx` — timeline read-only de fases
- `ox-admin/components/public/PhaseGallery.tsx` — lightbox de fotos por fase
- `ox-admin/components/public/CommentForm.tsx` — formulário de comentário (nome + texto)
- `ox-admin/components/public/PendingInvoices.tsx` — lista invoices sent com link de pagamento

**Notas de implementação:**
- Página usa `fetch` server-side (Next.js RSC) para buscar `/projects/public/:token`
- Galeria de fotos reutiliza URLs das evidências já armazenadas (S3/Storage)
- Invoices pendentes exibidas somente se existirem (seção oculta caso não haja)
- SEO: `noindex, nofollow` via `robots` meta tag — link privado, não deve ser indexado

#### 6.5 Notificações — Comentário do cliente

Adicionar em `notifications.listeners.ts`:

- `phase.client_commented` → notifica admin + worker responsável pela fase: "Cliente comentou na fase {faseName}"

Adicionar tipo no enum `NotificationType`:
- `phase_client_commented`

---

## Resumo de Arquivos Afetados

### Backend (`ox-backend/`)

| Arquivo | Ação |
|---|---|
| `prisma/schema.prisma` | Adicionar `ProjectAssignment`, `Crew`, `CrewMember`, `PhaseComment`; campo `assignedWorkerId` em `Phase`; campo `accessTier` em `Worker` |
| `prisma/migrations/` | Nova migração por fase |
| `src/modules/assignments/` | **Criar** módulo completo |
| `src/modules/crews/` | **Criar** módulo completo |
| `src/modules/notifications/notifications.listeners.ts` | Adicionar handlers para novos eventos |
| `src/modules/projects/projects.controller.ts` | Endpoint público `GET /projects/public/:token` + geração/regeneração de token |
| `src/modules/projects/projects.service.ts` | Filtro por `accessTier` na listagem; `generatePublicToken`; endpoint de comentário público |
| `src/modules/projects/projects.module.ts` | Importar `AssignmentsModule` |
| `src/modules/notifications/notifications.listeners.ts` | Handler `phase.client_commented` |

### Admin (`ox-admin/`)

| Arquivo | Ação |
|---|---|
| `components/features/assignments/AssignmentsPanel.tsx` | **Criar** |
| `components/features/assignments/AssignWorkerModal.tsx` | **Criar** |
| `components/features/projects/PhaseTimeline.tsx` | Adicionar dropdown de worker por fase |
| `components/features/projects/InvitePanel.tsx` | Adicionar seção "Link de acompanhamento web" |
| `app/[locale]/(dashboard)/projects/[id]/page.tsx` | Adicionar aba "Equipe" |
| `app/[locale]/(dashboard)/crews/page.tsx` | **Criar** página de crews |
| `app/[locale]/(dashboard)/workers/[id]/page.tsx` | Adicionar campo `accessTier` |
| `app/[locale]/(dashboard)/workers/page.tsx` | Badge "projetos ativos" |
| `app/[locale]/(dashboard)/page.tsx` | Widget de projetos sem workers |
| `app/project/[token]/page.tsx` | **Criar** — página pública de acompanhamento (fora do layout auth) |
| `components/public/ProjectTimeline.tsx` | **Criar** — timeline read-only |
| `components/public/PhaseGallery.tsx` | **Criar** — lightbox de fotos |
| `components/public/CommentForm.tsx` | **Criar** — formulário de comentário do cliente |
| `components/public/PendingInvoices.tsx` | **Criar** — invoices pendentes com link de pagamento |
| `lib/queries/useAssignments.ts` | **Criar** hooks React Query |
| `lib/queries/useCrews.ts` | **Criar** hooks React Query |

---

## Ordem de Execução Recomendada

> **Status:** PAYMENTS_PIVOT_PLAN ✅ **100% concluído**. Todas as dependências estão satisfeitas — fases 2–6 podem ser executadas diretamente.

```
[x] WORKER_ASSIGNMENT — Fase 1 (ProjectAssignment)           ✅ Concluída
    ↓
[x] PAYMENTS_PIVOT — completo                                 ✅ Concluído
    Invoice, webhook, PhaseStatus simplificado, Flutter apps,
    email Resend, taxa da plataforma, Stripe Connect opt-in.
    ↓
[x] Adaptar MatchingPage                                    ✅
      Substituir condições baseadas em Contract/status
      por presença de ProjectAssignment com role: lead_worker.
      (ver seção "Compatibilidade e Conflitos")
    ↓
[x] WORKER_ASSIGNMENT — Fase 3 (Task Assignment)              ✅
      PhaseStatus já simplificado — migração add_phase_worker_assignment
      pode rodar imediatamente.
    ↓
[ ] WORKER_ASSIGNMENT — Fase 2 (Crews)
    ↓
[x] WORKER_ASSIGNMENT — Fase 4 (Access Tiers)              ✅
    ↓
[x] WORKER_ASSIGNMENT — Fase 5 (UX Polish)                       ✅
      Widget dashboard, abas na obra (Equipe/Fases/Pagamentos/Documentos),
      coluna projetos ativos na lista de workers, notificações admin + cópia i18n.
    ↓
[x] WORKER_ASSIGNMENT — Fase 6 (Portal Web do Cliente)              ✅
      /pay/[invoiceId] já existe (PAYMENTS_PIVOT ✅).
      Endpoint público GET `/projects/public/:token`, POST comentários, PhaseComment,
      InvitePanel + página `/project/[token]` no ox-admin.
```

---

## Compatibilidade e Conflitos com PAYMENTS_PIVOT_PLAN

### Conflito 1 — `PhaseTimeline.tsx` (Baixo)

Ambos os planos modificam este componente:
- **PAYMENTS_PIVOT:** remove botões Validar/Rejeitar → adiciona botão "Enviar cobrança"
- **WORKER_ASSIGNMENT Fase 3:** adiciona dropdown "Responsável" (worker por fase)

**Resolução:** mudanças são aditivas e coexistem. Implementar no mesmo PR (passo 7 acima).

### Conflito 2 — `PhaseStatus` enum (Baixo)

**PAYMENTS_PIVOT** remove `evidence_uploaded`, `under_review`, `rejected` e renomeia `validated → completed`.  
**WORKER_ASSIGNMENT Fase 3** adiciona `assignedWorkerId` à tabela `Phase`.

**Resolução:** a migration do `assignedWorkerId` deve rodar DEPOIS (ou junto) da migration que simplifica o enum. Nunca antes.

### Conflito 3 — Semântica do `Contract` como instrumento financeiro (Médio)

Este é o conflito principal:

| Plano | Posição sobre `Contract` |
|---|---|
| WORKER_ASSIGNMENT (original) | `Contract` não é alterado — instrumento financeiro do `lead_worker` |
| PAYMENTS_PIVOT | `Contract`/`EscrowTxn` desacoplados do fluxo principal; `Invoice` vira o novo instrumento; escrow vira legado |

**Resolução — MatchingPage pós-pivot:**

A lógica atual da `MatchingPage` (`/matching/[projectId]/page.tsx`) usa `Contract` como indicador de vínculo:

```typescript
// ATUAL (pré-pivot):
isFirstAssign: status === 'matched' && !contract
isSwap: status === 'contract_signed' && contract && !signed && !escrow
```

Após o PAYMENTS_PIVOT ser implementado, esta lógica deve ser substituída por:

```typescript
// PÓS-PIVOT:
hasLeadWorker: assignments.some(a => a.role === 'lead_worker' && !a.removedAt)
canAssign: !hasLeadWorker && status !== 'closed'
canSwap: hasLeadWorker && status !== 'closed' && !workStarted
// workStarted = qualquer fase com status !== 'pending'
```

O `Contract` pode continuar sendo criado opcionalmente como **registro formal de assinatura**, mas deixa de ser o gatilho de transição de status do projeto. Quem controla o vínculo worker↔projeto passa a ser o `ProjectAssignment`.

### Resumo de compatibilidade

| Aspecto | Status |
|---|---|
| `ProjectAssignment` model | Aditivo — sem conflito |
| `Crew`/`CrewMember` models | Aditivo — sem conflito |
| `Phase.assignedWorkerId` | Coordenar migration com PAYMENTS_PIVOT (PhaseStatus) |
| `PhaseTimeline.tsx` | Implementar mudanças de ambos os planos no mesmo PR |
| `MatchingPage` condições | **Reescrever** após PAYMENTS_PIVOT (passo 3 da ordem acima) |
| `Contract` criação no assign | Torna-se opcional pós-pivot; `ProjectAssignment` é o vínculo principal |
