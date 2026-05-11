# Plano — Zona de Captura Livre (Admin Panel + DeepSeek)

> **Objetivo:** Adicionar ao admin panel uma zona de texto livre onde o utilizador escreve pensamentos soltos (ideias, tarefas, preocupações, inspirações) e o DeepSeek processa, extrai e categoriza automaticamente cada item.

---

## UI de Referência (imagem fornecida)

```
┌─────────────────────────────────────────┐
│  ZONA DE CAPTURA LIVRE — SEM FILTROS    │
│  Escreve tudo. Processa depois.         │
│  Máx. 5 min.                            │
│                                         │
│  ┌─────────────────────────────────┐   │
│  │ O que está na tua cabeça agora? │   │
│  │ Ideias, tarefas, preocupações,  │   │
│  │ inspirações...                  │   │
│  └─────────────────────────────────┘   │
│                                         │
│  [ Processar → ]   [ Limpar ]          │
├─────────────────────────────────────────┤
│  IDEIAS RECENTES CAPTURADAS             │
│                                         │
│  Sistema de orçamento em 3 categorias  [Ideia]  │
│  Parceria com arquiteto Ixelles        [Oport.] │
│  Automatizar faturas recorrentes       [Sistema]│
│  Contratar assistente administrativo  [Futuro]  │
└─────────────────────────────────────────┘
```

---

## Categorias possíveis (retornadas pelo DeepSeek)

| Categoria     | Label curto | Cor sugerida (Tailwind) |
|--------------|------------|------------------------|
| Ideia        | Ideia      | blue-500               |
| Oportunidade | Oport.     | amber-500              |
| Sistema      | Sistema    | violet-500             |
| Tarefa       | Tarefa     | green-500              |
| Futuro       | Futuro     | sky-500                |
| Preocupação  | Preoc.     | red-400                |

---

## Stack envolvida

- **Backend:** NestJS (`ox-backend`) — módulo `capture` novo
- **AI:** `AIService` existente em `ox-backend/src/modules/ai/ai.service.ts` — novo método
- **Banco de dados:** Prisma + Supabase — novo model `CaptureItem`
- **Frontend:** Next.js 14 App Router (`ox-admin`) — novo componente/secção no dashboard

---

## Marcos de Implementação

### M1 — Prisma: model `CaptureItem` [x]

**Arquivo:** `ox-backend/prisma/schema.prisma`

Adicionar model:

```prisma
model CaptureItem {
  id         String   @id @default(cuid())
  content    String           // texto do item extraído
  category   String           // Ideia | Oportunidade | Sistema | Tarefa | Futuro | Preocupação
  rawInput   String?          // texto original completo (para auditoria)
  orgId      String
  org        Organization @relation(fields: [orgId], references: [id], onDelete: Cascade)
  createdAt  DateTime @default(now())

  @@index([orgId, createdAt])
  @@map("capture_items")
}
```

Gerar e aplicar migração:
```bash
npx prisma migrate dev --name add_capture_item
```

---

### M2 — AIService: método `processCaptureText()` [x]

**Arquivo:** `ox-backend/src/modules/ai/ai.service.ts`

Adicionar tipo de retorno e método:

```typescript
export type CaptureResultItem = {
  content: string;
  category: 'Ideia' | 'Oportunidade' | 'Sistema' | 'Tarefa' | 'Futuro' | 'Preocupação';
};
```

Prompt para o DeepSeek:
- **System:** "Analisa texto livre e extrai pensamentos individuais. Para cada um, devolve categoria em português."
- **User:** texto do utilizador
- **Resposta esperada:** JSON array `[{"content":"...","category":"..."}]`
- Máx. 1000 tokens, temperatura 0.3

---

### M3 — Backend: módulo `capture` [x]

**Ficheiros novos:**
- `ox-backend/src/modules/capture/capture.module.ts`
- `ox-backend/src/modules/capture/capture.service.ts`
- `ox-backend/src/modules/capture/capture.controller.ts`
- `ox-backend/src/modules/capture/dto/process-capture.dto.ts`

**Endpoints:**

| Método | Rota                    | Descrição                                   |
|--------|-------------------------|---------------------------------------------|
| POST   | `/capture/process`      | Processa texto com DeepSeek, salva itens    |
| GET    | `/capture/recent`       | Retorna os 20 mais recentes da org          |
| DELETE | `/capture/:id`          | Apaga um item capturado                     |

**Body do POST `/capture/process`:**
```json
{ "text": "texto livre aqui..." }
```

**Response do POST:**
```json
{
  "items": [
    { "id": "cuid", "content": "Sistema de orçamento em 3 categorias", "category": "Ideia" },
    { "id": "cuid", "content": "Parceria com arquiteto", "category": "Oportunidade" }
  ]
}
```

**Guards:** `JwtAuthGuard` + `RolesGuard` (`admin` role obrigatório)

**Registrar no `AppModule`.**

---

### M4 — Frontend: componente `CapturaLivre` [x]

**Localização:** `ox-admin/src/components/capture/CapturaLivre.tsx`

**Partes do componente:**

1. **Header:** título "ZONA DE CAPTURA LIVRE — SEM FILTROS" + subtítulo
2. **Textarea:** placeholder completo, resize vertical, max-height com scroll
3. **Botões:**
   - `Processar →` — chama `POST /capture/process`, mostra loading spinner
   - `Limpar` — limpa o textarea
4. **Lista "IDEIAS RECENTES CAPTURADAS":**
   - Busca via `GET /capture/recent` (React Query)
   - Cada linha: texto + badge colorido por categoria
   - Botão de apagar (ícone X) por item
   - Refetch automático após processar

**Integrar na página do dashboard admin** (ex.: `/[locale]/dashboard` ou página dedicada `/captura`).

---

### M5 — Testes manuais [ ]

- [ ] Escrever texto com 4+ tipos de ideia misturados e verificar que DeepSeek extrai e categoriza corretamente
- [ ] Verificar que os itens aparecem em "IDEIAS RECENTES" imediatamente após processar
- [ ] Verificar que "Limpar" apaga o textarea mas não apaga os itens guardados
- [ ] Verificar que apagar um item individual funciona (UI + base de dados)
- [ ] Testar com texto vazio (deve mostrar erro de validação)
- [ ] Testar sem DEEPSEEK_API_KEY configurada (deve mostrar erro claro)

---

## Dependências entre marcos

```
M1 (Prisma) → M2 (AI method) + M3 (módulo backend) → M4 (frontend)
```

M2 e M3 podem ser desenvolvidos em paralelo após M1.

---

## Ficheiros a criar/editar (resumo)

| Ficheiro | Ação |
|----------|------|
| `ox-backend/prisma/schema.prisma` | Editar — adicionar `CaptureItem` |
| `ox-backend/src/modules/ai/ai.service.ts` | Editar — adicionar `processCaptureText()` |
| `ox-backend/src/modules/capture/capture.module.ts` | Criar |
| `ox-backend/src/modules/capture/capture.service.ts` | Criar |
| `ox-backend/src/modules/capture/capture.controller.ts` | Criar |
| `ox-backend/src/modules/capture/dto/process-capture.dto.ts` | Criar |
| `ox-backend/src/app.module.ts` | Editar — registrar `CaptureModule` |
| `ox-admin/src/components/capture/CapturaLivre.tsx` | Criar |
| Página do dashboard admin | Editar — incluir `<CapturaLivre />` |

---

## Notas técnicas

- O `AIService` já usa o SDK OpenAI apontado para `https://api.deepseek.com` — reutilizar sem alterações na configuração
- O `orgId` vem do JWT do utilizador admin logado (já existe padrão no projeto)
- Usar `@IsNotEmpty()` e `@MaxLength(3000)` no DTO para evitar textos excessivamente grandes
- React Query invalida `['capture', 'recent']` após processar com sucesso
