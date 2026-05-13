# Plano: Adicionar e Remover Workers no Admin Panel

## Context
O admin panel React (`ox-admin` — Next.js) permite visualizar e editar workers mas **não tem** como criar novos nem deletar existentes. O backend (`ox-backend`) também não possui esses endpoints. O admin precisa preencher os dados completos (nome, email, telefone, skills) para criar, e deletar permanentemente quando necessário.

---

## Arquivos a modificar

| Arquivo | O que muda |
|---|---|
| `ox-backend/src/modules/admin/admin.service.ts` | + `createWorker()` + `deleteWorker()` |
| `ox-backend/src/modules/admin/admin.controller.ts` | + `POST /admin/workers` + `DELETE /admin/workers/:id` |
| `ox-backend/src/modules/admin/dto/create-worker.dto.ts` | **novo** DTO de criação |
| `ox-admin/lib/queries/useWorkers.ts` | + `useCreateWorker()` + `useDeleteWorker()` |
| `ox-admin/components/features/workers/AddWorkerModal.tsx` | **novo** modal de criação |
| `ox-admin/app/[locale]/(dashboard)/workers/page.tsx` | + botão "Novo Worker" + modal |
| `ox-admin/app/[locale]/(dashboard)/workers/[id]/page.tsx` | + botão "Deletar Worker" + confirm dialog |
| `ox-admin/messages/pt.json` + `en.json` + `es.json` + `nl.json` | novas chaves i18n |

---

## Fase 1 — Backend

### 1. Novo DTO: `dto/create-worker.dto.ts`
```ts
export class CreateWorkerDto {
  name: string        // required
  email: string       // required
  phone?: string      // optional
  skills?: string[]   // optional, default []
}
```

### 2. `admin.service.ts` — dois novos métodos

**`createWorker(dto)`**
- Cria `User` com `role: 'worker'` e `authId: 'pending:<uuid>'`
- Cria `Worker` vinculado ao user com `skills: dto.skills ?? []`, `available: true`, `accessTier: 'standard'`
- Retorna `{ user, worker, isNew: true }`
- Padrão idêntico ao `lookupOrCreateClient` já existente

**`deleteWorker(workerId: string)`**
- Busca o `Worker` pelo id para obter `userId`
- Usa `prisma.$transaction` para deletar na ordem:
  1. `ProjectAssignment` (onde `workerId`)
  2. `CrewMember` (onde `workerId`)
  3. `WorkerLocation` (onde `workerId`)
  4. `Worker` (onde `id`)
  5. `User` (onde `id = userId`)

### 3. `admin.controller.ts` — dois novos endpoints
```
POST   /admin/workers           → @Roles('admin') createWorker
DELETE /admin/workers/:workerId → @Roles('admin') deleteWorker
```

---

## Fase 2 — Frontend

### 4. `useWorkers.ts` — novas hooks
```ts
interface CreateWorkerInput { name, email, phone?, skills? }

useCreateWorker()  // POST /admin/workers → invalida ['workers']
useDeleteWorker()  // DELETE /admin/workers/:id → invalida ['workers']
```

### 5. `AddWorkerModal.tsx` (novo componente)
- Modal com campos: Nome*, Email*, Telefone, Skills (texto separado por vírgula)
- Botão "Criar Worker" com loading state
- `toast.success` / `toast.error` e fecha ao sucesso

### 6. `workers/page.tsx`
- Botão "Novo Worker" no banner hero com ícone `UserPlus`
- State `showAddModal` para abrir/fechar o modal

### 7. `workers/[id]/page.tsx`
- Card "Zona de Perigo" ao final
- Botão "Deletar Worker" com confirmação inline
- Ao confirmar: deleta → toast → redirect para `/workers`

### 8. i18n
Novas chaves adicionadas em `pt.json`, `en.json`, `es.json`, `nl.json`:
- Workers page: `addWorkerBtn`, `addWorkerModalTitle`, campos do form, toasts
- Worker detail: `dangerZone`, `deleteWorkerBtn`, textos de confirmação, toasts

---

## Status de implementação

- [x] DTO `create-worker.dto.ts`
- [x] `admin.service.ts` — `createWorker` + `deleteWorker`
- [x] `admin.controller.ts` — endpoints POST + DELETE
- [x] `useWorkers.ts` — `useCreateWorker` + `useDeleteWorker`
- [x] `AddWorkerModal.tsx`
- [x] `workers/page.tsx` — botão + modal
- [x] `workers/[id]/page.tsx` — botão deletar + confirmação
- [x] i18n — 4 arquivos de tradução

---

## Verificação

1. `cd ox-backend && npm run start:dev`
2. `cd ox-admin && npm run dev` (porta 3001)
3. **Criar worker**: `/workers` → "Novo Worker" → preencher → "Criar Worker" → aparece na lista
4. **Deletar worker**: `/workers/:id` → "Deletar Worker" → confirmar → sumiu da lista
5. **Validação**: form sem nome/email não envia
