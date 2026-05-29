# Otimizações de Banco de Dados — ox-backend
**Prioridade:** Baixa — fazer após Fase 1 estabilizar  
**Risco:** Zero para índices, baixo para refatorações de código

---

## 1. Índices faltando em models existentes

Nenhuma mudança de schema, só `ADD INDEX`. Agrupar numa única migration.

### `Worker`
```prisma
@@index([userId])          // já existe via @unique mas confirmar
@@index([available])       // matching: busca workers disponíveis
```

### `Phase`
```prisma
@@index([projectId, status])   // listar fases por projeto + filtrar por status
```

### `Assignment`
```prisma
@@index([projectId, removedAt])  // assignments ativos de um projeto
```

### `Payment`
```prisma
@@index([escrowId])
@@index([recipientId, recipientType])  // pagamentos recebidos por um worker
```

---

## 2. `include: { worker: true }` no auth — over-fetching

**Arquivo:** `src/modules/auth/auth.service.ts` e `supabase.strategy.ts`  
**Problema:** Carrega o model `Worker` completo em toda requisição autenticada, mesmo quando só precisa do `id`.  
**Impacto:** Baixo agora, relevante em alta carga.

**Fix:**
```typescript
// antes
include: { worker: true }

// depois
include: {
  worker: { select: { id: true, stripeAccountId: true, accessTier: true } }
}
```

Testar com os apps Flutter após a mudança — o `worker` retornado no JWT context é usado em vários controllers.

---

## 3. Includes aninhados em `contracts.service.ts`

**Arquivo:** `src/modules/contracts/contracts.service.ts`  
**Problema:** `project: { include: { phases: true } }` carrega todas as fases quando só precisa confirmar existência do projeto.

**Casos específicos:**
- Linha ~82: `worker: { include: { user: true } }` — substituir por `select` dos campos usados
- Linha ~198: `project: { include: { phases: true } }` — avaliar se todas as fases são realmente usadas ou se dá para usar `_count`

**Fix geral:**
```typescript
// antes
project: { include: { phases: true } }

// depois — se só precisa contar
project: { select: { id: true, _count: { select: { phases: true } } } }

// depois — se precisa dos dados mas não tudo
project: { select: { id: true, status: true, phases: { select: { id: true, status: true } } } }
```

---

## 4. Índices nos novos models do marketplace

**Estes entram junto com as migrations da Fase 1 — não deixar para depois.**

Já estão documentados no MASTER_PLAN, mas registrar aqui para não esquecer:

```prisma
model Material {
  @@index([supplierId, active])
  @@index([categoryId, active])
  @@index([active, featured])
  @@index([price])
  @@index([createdAt])
}

model Order {
  @@index([clientId, createdAt])
  @@index([supplierId, status])
  @@index([status, createdAt])
}

model CartItem {
  @@index([cartId])
}
```

---

## Ordem de execução sugerida

1. **Junto com Fase 1** — índices dos models do marketplace (item 4)
2. **Após Fase 1 estabilizar** — migration de índices nos models existentes (item 1)
3. **Com tempo e testes** — refatorar auth e contracts (itens 2 e 3)

---

*Análise feita em Maio 2026 sobre ox-field-services-3/ox-backend*
