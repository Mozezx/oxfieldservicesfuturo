# Plano: Fases Opcionais (inspirado no CompanyCam)

**Status:** Pendente  
**Data:** 2026-05-08  
**Objetivo:** Eliminar a obrigatoriedade de criar fases em projetos, permitindo que projetos funcionem de ponta a ponta sem fases — exatamente como o CompanyCam, onde o projeto é a entidade central e fases são ferramentas organizacionais opcionais.

---

## Visão Geral

### Como o CompanyCam aborda isso
No CompanyCam, um projeto ("project") funciona de forma autônoma:
- Fotos/evidências são enviadas **diretamente ao projeto**, sem precisar de fase
- Checklists existem no nível do projeto, não apenas nas fases
- Fases/stages são opcionais — usadas apenas quando o job tem etapas distintas
- O trabalhador faz check-in no projeto e pode trabalhar sem nenhuma fase definida
- O cliente vê o progresso do projeto diretamente, não precisa ter fases para visualizar fotos

### Estado atual do sistema
- Fases são **tecnicamente opcionais** no backend (DTO tem `@IsOptional()`)
- Mas **funcionalmente obrigatórias**: evidências só existem vinculadas a fases, checklists só existem em fases, a conclusão do projeto depende de fases concluídas
- O formulário de criação no admin tem fases como passo "quase obrigatório" com 1 fase pré-preenchida
- No worker, sem fase não há como fazer upload de evidência
- No client, sem fase não há nada para visualizar

---

## Mudanças por Camada

---

## M1 — Backend: Evidence e Checklist Direto no Projeto

**Objetivo:** Permitir que evidências e checklists existam no nível do projeto, sem precisar de fase.

### M1.1 — Schema Prisma

Adicionar relações diretas de evidência e checklist ao projeto:

```prisma
model Project {
  // ... campos existentes ...
  
  // NOVO: evidências diretas (sem fase)
  directEvidences  ProjectEvidence[]
  directChecklists ProjectChecklist[]
}

model ProjectEvidence {
  id          String   @id @default(uuid())
  projectId   String
  project     Project  @relation(fields: [projectId], references: [id])
  uploadedById String
  uploadedBy  User     @relation(fields: [uploadedById], references: [id])
  url         String
  thumbnailUrl String?
  lat         Float?
  lng         Float?
  note        String?
  createdAt   DateTime @default(now())
  comments    ProjectEvidenceComment[]
}

model ProjectEvidenceComment {
  id          String          @id @default(uuid())
  evidenceId  String
  evidence    ProjectEvidence @relation(fields: [evidenceId], references: [id])
  authorId    String
  author      User            @relation(fields: [authorId], references: [id])
  text        String
  audioUrl    String?
  createdAt   DateTime        @default(now())
}

model ProjectChecklist {
  id        String   @id @default(uuid())
  projectId String
  project   Project  @relation(fields: [projectId], references: [id])
  items     Json     // [{ label, done, requiresPhoto, photoUrl }]
  createdAt DateTime @default(now())
  updatedAt DateTime @updatedAt
}
```

**Migração:** `add_direct_project_evidence_and_checklist`

### M1.2 — Módulo de Evidence do Projeto

Novos endpoints:

```
POST   /projects/:id/evidences          → upload evidence diretamente no projeto
GET    /projects/:id/evidences          → listar evidências diretas
DELETE /projects/:id/evidences/:evidId  → remover evidência
POST   /projects/:id/evidences/:evidId/comments → comentar
GET    /projects/:id/checklist          → buscar checklist do projeto
PATCH  /projects/:id/checklist          → atualizar checklist
```

Arquivo: `ox-backend/src/modules/projects/project-evidence.controller.ts`  
Arquivo: `ox-backend/src/modules/projects/project-evidence.service.ts`

### M1.3 — Lógica de Conclusão do Projeto sem Fases

Em `phases.service.ts`, no método `updateStatus()`, a lógica atual:
```typescript
// Se todas as fases completadas → avança projeto para "closing"
```

Deve ser modificada para:
- Se projeto **tem fases**: continua com lógica atual (todas fases concluídas → closing)
- Se projeto **não tem fases**: admin pode mover projeto para `closing` manualmente via `PATCH /projects/:id/status`

Arquivo: `ox-backend/src/modules/phases/phases.service.ts` (linhas 261-289)  
Arquivo: `ox-backend/src/modules/projects/projects.service.ts`

---

## M2 — Backend: Templates com Fases Opcionais

**Objetivo:** Templates também podem ser criados sem fases (representam apenas metadados do tipo de serviço).

### M2.1 — DTO de Template

Em `ox-backend/src/modules/templates/dto/create-template.dto.ts`, remover `@ArrayMinSize(1)`:

```typescript
// ANTES:
@IsArray()
@ArrayMinSize(1)  // ← REMOVER
@ValidateNested({ each: true })
@Type(() => CreatePhaseTemplateDto)
phases: CreatePhaseTemplateDto[];

// DEPOIS:
@IsOptional()
@IsArray()
@ValidateNested({ each: true })
@Type(() => CreatePhaseTemplateDto)
phases?: CreatePhaseTemplateDto[];
```

---

## M3 — Admin Panel: Formulário de Criação sem Fase Obrigatória

**Arquivo:** `ox-admin/components/features/projects/CreateProjectForm.tsx`

### M3.1 — Remover fase pré-preenchida

Estado inicial atual (linha 42-55) tem 1 fase por padrão. Alterar para array vazio:
```typescript
// ANTES:
const [phases, setPhases] = useState<PhaseForm[]>([
  { id: crypto.randomUUID(), name: '', order: 1, amount: '', checklist: [] },
]);

// DEPOIS:
const [phases, setPhases] = useState<PhaseForm[]>([]);
```

### M3.2 — Step 3 vira "Fases (opcional)"

O passo de fases deve:
- Ter título "Fases do Projeto (opcional)"
- Mostrar estado vazio com botão "Adicionar fase" e explicação: *"Você pode adicionar fases agora ou depois. Projetos sem fases também funcionam normalmente."*
- Não bloquear o avanço para o próximo passo se não houver fases

### M3.3 — Aviso de projeto sem fases na revisão

No passo de revisão, se `phases.length === 0`:
```
⚠️  Nenhuma fase definida. O projeto será criado sem fases.
    Você poderá adicionar fases depois pela página do projeto.
```

### M3.4 — Validação de envio sem bloquear

A validação atual na linha 156-170 já filtra fases inválidas. Remover qualquer lógica que bloqueie submit por `phases.length === 0`.

---

## M4 — Admin Panel: Project Detail com "Adicionar Fase" pós-criação

**Arquivo:** `ox-admin/app/[locale]/(dashboard)/projects/[id]/page.tsx`

### M4.1 — Estado vazio em PhaseTimeline

**Arquivo:** `ox-admin/components/features/projects/PhaseTimeline.tsx`

Quando `phases.length === 0`, mostrar:
```
┌─────────────────────────────────────────────────┐
│  Sem fases                                       │
│  Este projeto não possui fases definidas.       │
│  [+ Adicionar fase]                              │
└─────────────────────────────────────────────────┘
```

### M4.2 — Modal "Adicionar Fase" no projeto existente

Novo componente: `ox-admin/components/features/projects/AddPhaseModal.tsx`

Campos: nome, valor, order (auto-incremental), checklist (opcional).  
Endpoint: `POST /projects/:id/phases` (já existe no backend — apenas expor no UI).

### M4.3 — Gallery de evidências diretas do projeto

Nova seção na página de detalhes do projeto, abaixo do PhaseTimeline:  
**"Evidências Gerais"** — mostra evidências enviadas diretamente ao projeto (não vinculadas a fase).

---

## M5 — Worker App: Trabalhar sem Fase

**Objetivo:** Worker pode fazer upload de evidências e atualizar checklist diretamente no projeto.

### M5.1 — Tela de Projeto sem Fase

**Arquivo:** `ox-app-worker/lib/features/execution/phase_execution_screen.dart`

Quando o projeto não tem fases (ou nenhuma fase foi atribuída ao worker):
- Mostrar tela `ProjectDirectWorkScreen` (novo widget)
- Exibir: nome do projeto, endereço, cliente, checklist do projeto (se houver), botão de upload de foto

### M5.2 — Upload de Evidência Direto no Projeto

Novo endpoint consumido: `POST /projects/:id/evidences`

Mesmo comportamento do upload atual de fase: captura GPS, miniatura, nota de voz — mas envia direto ao projeto sem `phaseId`.

### M5.3 — Checklist no Nível do Projeto

Consumir: `GET /projects/:id/checklist` e `PATCH /projects/:id/checklist`

Mostrar checklist na tela do projeto, mesmo sem fases. Worker pode marcar itens, anexar foto se `requiresPhoto`.

### M5.4 — Navegação

Na lista de projetos do worker (`ProjectListScreen`), ao tocar em um projeto:
- Se tem fases atribuídas ao worker → abre `PhaseExecutionScreen` (comportamento atual)
- Se NÃO tem fases → abre `ProjectDirectWorkScreen` (novo)

---

## M6 — Client App: Visualização sem Fase

**Objetivo:** Cliente vê o projeto com fotos e progresso sem precisar ter fases.

### M6.1 — Tela de Detalhe do Projeto

**Arquivo:** `ox-app-client/lib/features/phases/phase_detail_screen.dart`

Refatorar para suportar dois modos:
- **Com fases**: comportamento atual (lista de fases, status, evidências por fase)
- **Sem fases**: mostrar diretamente a galeria de evidências do projeto + checklist + status geral

### M6.2 — Gallery Unificada

Novo widget `ProjectGalleryWidget` que mescla:
- Evidências diretas do projeto (`/projects/:id/evidences`)
- Evidências de fases (`/projects/:id/phases/:phaseId` → evidências) — quando existirem

Mostrar em grid cronológico, com filtro opcional por fase.

### M6.3 — Estado Vazio Amigável

Quando projeto não tem fases E não tem evidências:
```
📷 Nenhuma foto ainda
   O prestador ainda não enviou evidências do serviço.
```

---

## M7 — Ajuste de Status do Projeto sem Fases

**Objetivo:** Admin pode avançar o status do projeto manualmente quando não há fases.

### M7.1 — Endpoint de Avanço Manual

```
PATCH /projects/:id/status
Body: { status: "in_execution" | "closing" | "completed" }
```

Regras:
- Só admin pode chamar
- Se projeto tem fases: status só pode avançar via conclusão de fases (lógica atual)
- Se projeto NÃO tem fases: admin pode avançar livremente

### M7.2 — UI no Admin Panel

Na página de detalhe do projeto, quando não há fases:
- Mostrar dropdown/botão de status: `[Em execução] [Finalizar]`
- Confirmar antes de avançar: *"Tem certeza que deseja marcar este projeto como concluído?"*

---

## Ordem de Implementação

| # | Milestone | Prioridade | Dependência |
|---|-----------|------------|-------------|
| 1 | M1 — Backend: Evidence + Checklist direto no projeto | Alta | — |
| 2 | M2 — Backend: Templates com fases opcionais | Baixa | — |
| 3 | M3 — Admin: Formulário sem fase obrigatória | Alta | — |
| 4 | M7 — Backend + Admin: Status manual | Média | M1 |
| 5 | M4 — Admin: Project detail + AddPhase + Gallery | Média | M1, M3 |
| 6 | M5 — Worker: Trabalhar sem fase | Alta | M1 |
| 7 | M6 — Client: Visualização sem fase | Média | M1 |

---

## Checklist de Implementação

### Backend
- ✅ M1.1 — Migração Prisma: `ProjectEvidence`, `ProjectEvidenceComment`, `ProjectChecklist`
- ✅ M1.2 — `project-evidence.controller.ts` + `project-evidence.service.ts`
- ✅ M1.3 — Endpoint `PATCH /projects/:id/advance-status` + `POST /projects/:projectId/phases`
- ✅ M2.1 — Remover `@ArrayMinSize(1)` do `create-template.dto.ts`
- ✅ M7.1 — Endpoint `PATCH /projects/:id/advance-status` (admin only, sem fases)

### Admin Panel (ox-admin)
- ✅ M3.1 — Estado inicial de fases como array vazio
- ✅ M3.2 — Step 3 com título "opcional" e empty state
- ✅ M3.3 — Aviso na revisão quando sem fases
- ✅ M3.4 — Remover bloqueio de submit por fases vazias
- ✅ M4.1 — Empty state em `PhaseTimeline.tsx`
- ✅ M4.2 — `AddPhaseModal.tsx` + hook `useAddProjectPhase`
- ✅ M4.3 — Seção "Evidências Gerais" na página de projeto
- ✅ M7.2 — Controle de status manual quando sem fases (UI)

### Worker App (ox-app-worker)
- ✅ M5.1 — `ProjectDirectWorkScreen` widget
- ✅ M5.2 — Upload de evidência direto ao projeto
- ✅ M5.3 — Checklist no nível do projeto
- ✅ M5.4 — Lógica de navegação com/sem fase

### Client App (ox-app-client)
- ✅ M6.1 — `phase_detail_screen.dart` com modo sem fases
- ✅ M6.2 — `ProjectGalleryWidget` unificado
- ✅ M6.3 — Empty state amigável

---

## O que NÃO muda

- A estrutura de fases existente permanece intacta — projetos que já usam fases continuam funcionando exatamente como antes
- `PhaseStatus` enum não muda
- Atribuição de worker a fase não muda
- Pagamentos por fase não mudam
- Checklists dentro de fases não mudam
