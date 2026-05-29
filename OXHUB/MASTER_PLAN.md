# MASTER PLAN — OXHUB / WORKHUB
**Solo dev · Vibecoding com IA · Brasil · Maio 2026**
**Última atualização:** Maio 2026 — Marketplace promovido para Fase 1

---

## VISÃO GERAL

Construir o ecossistema WORKHUB em cima da base existente do **ox-field-services-3**, sem alterar as interfaces existentes. Novos módulos de backend entram no `ox-backend` dentro da pasta `workhub/`. Novos frontends são apps separados no mesmo repositório.

### Estratégia de fases (decisão maio 2026)
**Fase 1 — Marketplace de materiais** → receita imediata com lojas parceiras belgas  
**Fase 2 — WORKHUB Core** → orçamentos, obras, clientes  
**Fase 3 — IA + Escala** → automação, medição, Peppol  

---

## CONTEXTO DO PRODUTO

> Fontes: `OXHUB/docs/ideia-ecossistema-geral.md` + Questionário de Produto (14 Mai 2026)

### Problemas centrais que a plataforma resolve

**Para o cliente (quem contrata):**
- Falta de controlo sobre prazos e progresso da obra
- Ausência de transparência entre compra de material e execução
- Cliente entra na plataforma e **acompanha o andamento em tempo real** — sem depender de relatos do empreiteiro

**Para o prestador / empreiteiro:**
- Dificuldade em comprar material de forma organizada por obra
- O empreiteiro e o trabalhador de campo poderão **comprar material e ferramentas diretamente pela app**, associado ao projeto em curso

**Diferencial declarado:** Inovação + equipa própria + gestão com segurança e transparência. Não há concorrente direto conhecido na Bélgica.

---

### Dados validados do questionário (Mai 2026)

| Campo | Resposta |
|-------|----------|
| País de lançamento | Bélgica |
| Concorrentes conhecidos | Nenhum identificado |
| Meta de faturamento sustentável | €35k/mês |
| Prazo desejado para lançamento | Rápido (MVP primeiro) |
| Investimento externo | Independente (bootstrapped) |
| Frequência de uso esperada | Mensal |
| Nível de clareza do cliente | Vaga (requer UX guiado) |

### Tipos de clientes alvo

- Proprietário individual, condomínio, empresa
- **Empreiteiro** (compra material pela app + repassa serviços a freelancers)

### Tipos de parceiros alvo

| Tipo | O que valoriza |
|------|---------------|
| Freelancer | Acesso a clientes, pagamento, menos burocracia |
| Pequena/média empresa | Reputação, volume de pedidos |
| Fornecedor de materiais | Canal de vendas direto |
| Locadora de equipamentos | Visibilidade, pedidos recorrentes |

### Fontes de receita confirmadas

1. **Comissão** por serviço executado (parceiro paga % ao OXHUB)
2. **Materiais** — margem no marketplace
3. Modelo de pagamento do parceiro: **ambos** (por projeto ou mensalidade)

### Funcionalidade obrigatória no MVP

> "Conectar cliente e prestadores de serviços freelancers"  
> "Chat em tempo real conectando direto ao responsável pela execução do trabalho"

### Mecanismo de confiança e penalidades

- Confiança baseada em **sistema de feedback por prestador** (avaliações públicas na plataforma)
- Responsável pela obra tem **penalidades** em caso de problemas (atrasos, falhas)

### Visão a 3 anos (declarada)

> "A maior plataforma de construção da Bélgica — a única que faz desde a venda ao serviço que o cliente precisa."

### Iniciativas estratégicas adicionais

- **Campanha para atrair empresas de logistics** como parceiros de entrega
- **Formação para equipas de terreno** (onboarding estruturado de parceiros)
- Criar um "esquadrão da construção" — rede de prestadores treinados e certificados pela OX

---

## FLUXO COMPLETO DO ECOSSISTEMA (ideia-ecossistema-geral.md)

```
1. Cliente entra no WorkHub
2. Escolhe serviço (pintura, elétrica, hidráulica, cerâmica, etc.)
3. Envia fotos / vídeos do local
4. Solicita orçamento
5. Sistema agenda visita técnica
6. Técnico faz medição no local (manual → Fase 2; app LiDAR → Fase 3)
7. Medição entra automaticamente no sistema
8. Sistema calcula materiais e mão de obra
9. Cliente recebe orçamento digital (PDF profissional: PT / FR / NL)
10. Cliente aprova (ou recusa com contraproposta)
11. Cliente paga pela plataforma
12. Sistema compra / organiza materiais (marketplace interno)
13. Delivery entrega no local da obra
14. Equipa executa com check-in/check-out e fotos de progresso
15. Cliente acompanha status em tempo real
16. Obra finalizada com relatório antes/depois
17. Cliente avalia equipa e prestadores
```

---

## MÓDULOS DO ECOSSISTEMA (mapeamento completo)

| Módulo | Descrição | Fase |
|--------|-----------|------|
| **WORKHUB CLIENT** | Portal do cliente: cadastro, orçamento, acompanhamento, avaliação | 2 |
| **OX MEASUREMENT APP** | App de medição técnica (câmera, AR, LiDAR) | 3 |
| **OX QUOTATION SYSTEM** | Geração de orçamento a partir de medição | 2 |
| **OX MATERIALS HUB** | Marketplace de materiais (Leroy Merlin style) | **1** |
| **DELIVERY & LOGISTICS** | Rastreio e entrega de materiais na obra | 2–3 |
| **FIELD SERVICE MANAGEMENT** | Gestão de equipa em campo (já existe no FSM base) | 2 |
| **WORKHUB PARTNERS** | Portal de parceiros: cadastro, oportunidades, comissão | 2 |
| **OX MANAGEMENT DASHBOARD** | Painel administrativo: KPIs, faturamento, obras | 2 |

### Tipos de usuários completos

`Cliente Final` · `Cliente Empresarial / Empreiteiro` · `Técnico de Medição` · `Orçamentista` · `Gestor de Obra` · `Equipa de Campo` · `Motorista / Entregador` · `Fornecedor de Material` · `Parceiro Comercial` · `Administrador` · `Financeiro` · `Designer / Projetista`

---

## RECURSOS DE IA (roadmap Fase 3)

- Ler fotos e identificar necessidades / defeitos
- Sugerir materiais automaticamente por tipo de serviço
- Estimar quantidades a partir de medidas
- Comparar preços entre fornecedores
- Criar orçamento automático por fotos + descrição
- Detectar erros de medição
- Gerar checklist de obra
- Prever atrasos com base em histórico
- Gerar relatório final multilíngue (PT / FR / NL)
- Criar comunicação automática com o cliente
- Organizar prioridades da equipa de campo

---

---

## ARQUITETURA GERAL

```
ox-field-services-3/
│
├── ox-backend/               ← NestJS — ESTENDER com módulos workhub/
├── ox-admin/                 ← manter como está
├── ox-app-admin/             ← manter como está
├── ox-app-client/            ← manter como está
├── ox-app-inspector/         ← manter como está
├── ox-app-worker/            ← manter como está
│
│   ── NOVOS ────────────────────────────────────────────
├── workhub-materials/        ← FASE 1 — marketplace (comprador) · porta 3002
├── workhub-supplier/         ← FASE 1 — portal do fornecedor (vendedor) · porta 3003
├── workhub-web/              ← FASE 2 — portal público WORKHUB
├── workhub-quotation/        ← FASE 2 — sistema de orçamentos
├── workhub-dashboard/        ← FASE 2 — dashboard de gestão
├── workhub-partners/         ← FASE 2 — portal de parceiros
├── workhub-app/              ← FASE 2 — app cliente mobile
├── workhub-app-measurement/  ← FASE 3 — app de medição
└── workhub-app-delivery/     ← FASE 3 — app do motorista
```

### Separação comprador / vendedor (decisão Mai 2026)

`workhub-materials` e `workhub-supplier` são dois apps Next.js independentes — mesmo backend, deploy e domínios separados:

| App | Quem usa | Domínio sugerido | Porta local |
|-----|----------|-----------------|-------------|
| `workhub-materials` | Comprador (cliente final, empreiteiro) | `materials.workhub.be` | 3002 |
| `workhub-supplier` | Fornecedor (loja parceira) | `supplier.workhub.be` | 3003 |

**Rotas do `workhub-supplier`:**
```
/cadastro          ← registro da loja (fora da sidebar)
/dashboard         ← KPIs: receita, pedidos, comissão
/produtos          ← listagem de produtos
/produtos/novo     ← cadastrar produto
/produtos/[id]     ← editar produto
/pedidos           ← pedidos recebidos + atualizar status
/financeiro        ← extrato financeiro + Stripe Connect
```

### Stack
| Camada | Tecnologia |
|--------|-----------|
| Backend | NestJS + Prisma + PostgreSQL (Supabase) |
| Web | Next.js 15 (App Router) + Tailwind + Shadcn/ui + React Query |
| Mobile | React Native (Expo) + NativeWind |
| Pagamentos | Stripe + Stripe Connect (split fornecedor) |
| Auth | Supabase Auth |
| Infra | Supabase + Vercel + EAS Build |
| Animações | Framer Motion (web) / Reanimated (mobile) |
| Formulários | React Hook Form + Zod |
| Gráficos | Recharts / Tremor |

---

## DESIGN SYSTEM — OBRIGATÓRIO EM TODOS OS PROJETOS

> Fonte da verdade: `OXHUB/design-system/DESIGN_SYSTEM.md`  
> **Todo novo frontend (Next.js ou React Native) DEVE aplicar estes tokens antes de qualquer outro código de UI.**

### Tokens obrigatórios — Web (globals.css)

```css
:root {
  --primary:   oklch(0.693 0.128 206);  /* #14B8C8 — teal principal */
  --background: oklch(0.977 0.003 247); /* #F5F7FA */
  --card:       oklch(1 0 0);           /* #FFFFFF */
  --radius:     1rem;                   /* 16px container · 12px interactive via calc */
}
.dark {
  --background: oklch(0.097 0.026 264); /* #0A0F1E */
  --card:       oklch(0.145 0.019 264); /* #111827 */
}
```

### Checklist de setup por projeto web

- [ ] Fonte **Inter** via `next/font/google` com variável `--font-inter`
- [ ] `globals.css` com tokens OX (primary teal, backgrounds, radius, dark mode)
- [ ] `next-themes` com `defaultTheme="dark"` e `attribute="class"`
- [ ] Botões com altura mínima **52px** e `border-radius: 12px`
- [ ] Inputs com altura **52px**, fill `surface-2`, focus border `primary`
- [ ] Cards sem sombra (`shadow-none`), `border-radius: 16px`
- [ ] Ícones **Lucide** (stroke 1.5px, 18/20/24px)
- [ ] Animações via **Framer Motion** (nunca keyframes CSS manuais)
- [ ] Modo dark funcional desde o primeiro commit

### Checklist de setup por projeto mobile (React Native)

- [ ] **NativeWind** com os mesmos tokens de cor em hex
- [ ] Fonte **Inter** via `expo-font` ou `@expo-google-fonts/inter`
- [ ] Ícones **lucide-react-native**
- [ ] Animações via **React Native Reanimated**
- [ ] Dark mode via `useColorScheme` do sistema

### Regras de não-violação

1. **Nunca** usar cor fora da paleta (`#14B8C8`, fundos, semânticas)
2. **Nunca** criar Button/Input/Modal do zero — usar Shadcn/ui como base
3. **Nunca** usar `useEffect + fetch` — usar TanStack Query
4. **Nunca** usar `useState` para campos de formulário — usar React Hook Form + Zod
5. **Nunca** usar animações CSS manuais — usar Framer Motion / Reanimated

---

## REGRAS DE IMPLEMENTAÇÃO — BANCO DE DADOS

> Aplicar em **todo** código que acesse o banco, em todas as fases.

### 1. Sempre usar `select` em vez de `include` aberto
```typescript
// ❌ carrega tudo — nunca fazer
include: { supplier: true }

// ✅ só o que a rota precisa devolver
include: { supplier: { select: { id: true, companyName: true, logo: true } } }
```

### 2. Todo `findMany` tem paginação
```typescript
// ❌ sem limite — explode com volume
prisma.material.findMany({ where: { active: true } })

// ✅ cursor-based ou offset com limite
prisma.material.findMany({ where: { active: true }, take: 20, skip, orderBy: { createdAt: 'desc' } })
```

### 3. Todo novo model tem `@@index` nos campos filtrados
Regra: qualquer campo usado em `where`, `orderBy` ou join precisa de índice.
```prisma
// ao criar o model já definir os índices — não adicionar depois
model Material {
  // ...campos...
  @@index([supplierId, active])
  @@index([categoryId, active])
  @@index([price])
}
```

### 4. Sem N+1 — carregar relações em uma query só
```typescript
// ❌ N+1: busca orders e depois faz query por order para pegar items
const orders = await prisma.order.findMany(...)
for (const order of orders) {
  order.items = await prisma.orderItem.findMany({ where: { orderId: order.id } })
}

// ✅ uma query com include/select aninhado
const orders = await prisma.order.findMany({
  include: { items: { select: { name: true, quantity: true, unitPrice: true } } }
})
```

### 5. Usar `_count` quando só precisa contar
```typescript
// ❌ carrega todos os produtos só para saber quantos são
include: { materials: true }

// ✅
include: { _count: { select: { materials: true } } }
```

---

## MÓDULOS BACKEND EXISTENTES (reutilizar direto)

| Módulo | Reutilizado para |
|--------|-----------------|
| `auth` | Login de todos os novos usuários |
| `users` | Base de todos os perfis |
| `payments` | Pagamentos via Stripe |
| `notifications` | Emails e push de pedidos |
| `documents` | Upload de comprovantes |
| `toconline` | Contabilidade belga e faturas |
| `hubspot` | CRM de leads e fornecedores |
| `ai` | Sugestão de materiais e análise |
| `gallery` | Fotos de produtos e entregas |

---

## NOVOS ROLES DE USUÁRIO

```prisma
// Adicionar ao enum Role existente no schema.prisma
CLIENT          // comprador final no marketplace
SUPPLIER        // loja de materiais parceira
PARTNER         // prestador de serviço (Fase 2)
DRIVER          // motorista de entrega (Fase 3)
MEASURER        // técnico de medição (Fase 3)
QUOTATION_AGENT // orçamentista interno (Fase 2)
```

---

## ═══════════════════════════════════════════════
## FASE 1 — MARKETPLACE DE MATERIAIS (Semanas 1–12)
## ═══════════════════════════════════════════════

**Objetivo:** Gerar receita imediata onboardando lojas de materiais belgas.  
**Modelo:** OXHUB é intermediário — loja cadastra produtos, cliente compra, OXHUB retém 10–15% de comissão.  
**Entregável:** Primeira loja ativa + primeira venda comissionada.

---

### MODELO DE NEGÓCIO DO MARKETPLACE

```
Cliente compra €200 em tinta
→ OXHUB retém 12% = €24 de comissão
→ Fornecedor recebe €176 via Stripe Connect
→ OXHUB fatura €24 automaticamente
```

**Stripe Connect** (Express accounts) — cada fornecedor tem conta conectada.  
Stripe faz o split automático no checkout: comissão fica para OXHUB, resto vai para o fornecedor.

---

### 1A. BACKEND — Novos módulos `workhub/`

Criar em `ox-backend/src/modules/workhub/`:

```
workhub/
├── suppliers/     ← lojas parceiras
├── categories/    ← categorias de materiais
├── materials/     ← catálogo de produtos
├── cart/          ← carrinho por usuário
└── orders/        ← pedidos + comissão
```

---

#### ✅ Módulo `suppliers`

**Endpoints:**
```
POST   /workhub/suppliers              — loja se cadastra
GET    /workhub/suppliers              — admin lista todas (com filtros)
GET    /workhub/suppliers/:id          — perfil da loja
PATCH  /workhub/suppliers/:id          — loja atualiza dados
POST   /workhub/suppliers/:id/approve  — admin aprova loja
POST   /workhub/suppliers/:id/reject   — admin recusa
GET    /workhub/suppliers/:id/earnings — extrato de repasses da loja
POST   /workhub/suppliers/stripe/onboard — inicia Stripe Connect Express
GET    /workhub/suppliers/stripe/callback — callback do onboarding Stripe
```

**Schema Prisma:**
```prisma
model Supplier {
  id              String     @id @default(cuid())
  userId          String     @unique
  companyName     String
  vatNumber       String?                       // BTW belga
  email           String
  phone           String?
  address         String?
  city            String?
  description     String?
  logo            String?
  status          SupplierStatus @default(PENDING)
  commissionPct   Float      @default(12)       // % retido pelo OXHUB
  stripeAccountId String?                       // Stripe Connect ID
  stripeOnboarded Boolean    @default(false)
  materials       Material[]
  orders          Order[]
  createdAt       DateTime   @default(now())
  updatedAt       DateTime   @updatedAt
}

enum SupplierStatus {
  PENDING
  APPROVED
  REJECTED
  SUSPENDED
}
```

---

#### ✅ Módulo `categories`

**Endpoints:**
```
GET  /workhub/categories           — lista categorias (público)
GET  /workhub/categories/:slug     — detalhe + subcategorias
POST /workhub/categories           — admin cria (admin only)
```

**Schema Prisma:**
```prisma
model MaterialCategory {
  id          String             @id @default(cuid())
  name        String
  slug        String             @unique
  icon        String?
  parentId    String?
  parent      MaterialCategory?  @relation("CategoryTree", fields: [parentId], references: [id])
  children    MaterialCategory[] @relation("CategoryTree")
  materials   Material[]
  active      Boolean            @default(true)
  sortOrder   Int                @default(0)
}
```

**Categorias iniciais a seed:**
```
Tinta & Revestimento
Pavimento & Cerâmica
Elétrica
Hidráulica
Ferramentas
Fixação & Parafusos
Isolamento
Portas & Janelas
Iluminação
Jardim & Exterior
```

---

#### ✅ Módulo `materials`

**Endpoints:**
```
GET    /workhub/materials                    — catálogo público (filtros: categoria, preço, marca, loja)
GET    /workhub/materials/:id                — detalhe do produto (público)
GET    /workhub/materials/supplier/:supplierId — produtos de uma loja
POST   /workhub/materials                    — fornecedor cadastra produto
PATCH  /workhub/materials/:id                — fornecedor atualiza produto
DELETE /workhub/materials/:id                — fornecedor remove produto
PATCH  /workhub/materials/:id/stock          — atualizar estoque
POST   /workhub/materials/:id/images         — upload de fotos (Supabase Storage)
```

**Schema Prisma:**
```prisma
model Material {
  id          String          @id @default(cuid())
  supplierId  String
  supplier    Supplier        @relation(fields: [supplierId], references: [id])
  categoryId  String
  category    MaterialCategory @relation(fields: [categoryId], references: [id])
  name        String
  slug        String          @unique
  description String?
  sku         String?
  brand       String?
  unit        String          // unidade, m², litro, kg, caixa
  price       Float
  priceOld    Float?          // para mostrar desconto
  stock       Int             @default(0)
  stockAlert  Int             @default(5)  // notifica quando abaixo
  images      String[]
  specs       Json?           // especificações técnicas livres
  active      Boolean         @default(true)
  featured    Boolean         @default(false)
  orderItems  OrderItem[]
  cartItems   CartItem[]
  createdAt   DateTime        @default(now())
  updatedAt   DateTime        @updatedAt
}
```

---

#### ✅ Módulo `cart`

**Endpoints:**
```
GET    /workhub/cart              — carrinho do usuário autenticado
POST   /workhub/cart/items        — adicionar item
PATCH  /workhub/cart/items/:id    — alterar quantidade
DELETE /workhub/cart/items/:id    — remover item
DELETE /workhub/cart              — limpar carrinho
GET    /workhub/cart/summary      — resumo: subtotal, comissão, entrega estimada
```

**Schema Prisma:**
```prisma
model Cart {
  id        String     @id @default(cuid())
  userId    String     @unique
  items     CartItem[]
  updatedAt DateTime   @updatedAt
}

model CartItem {
  id         String   @id @default(cuid())
  cartId     String
  cart       Cart     @relation(fields: [cartId], references: [id], onDelete: Cascade)
  materialId String
  material   Material @relation(fields: [materialId], references: [id])
  quantity   Int
  unitPrice  Float    // snapshot do preço no momento de adição
}
```

---

#### ✅ Módulo `orders`

**Endpoints:**
```
POST   /workhub/orders                       — criar pedido (vem do checkout)
GET    /workhub/orders                       — listar pedidos do usuário
GET    /workhub/orders/:id                   — detalhe do pedido
PATCH  /workhub/orders/:id/status            — fornecedor/admin atualiza status
POST   /workhub/orders/:id/confirm-delivery  — confirmar entrega com foto
GET    /workhub/orders/supplier/:supplierId  — pedidos recebidos pela loja
GET    /workhub/orders/admin                 — todos os pedidos (admin)
POST   /workhub/orders/stripe/webhook        — webhook Stripe para confirmação de pagamento
```

**Status do pedido:**
```
PENDING_PAYMENT → PAID → CONFIRMED → PREPARING → DISPATCHED → DELIVERED → CANCELLED
```

**Schema Prisma:**
```prisma
model Order {
  id              String      @id @default(cuid())
  clientId        String
  supplierId      String
  supplier        Supplier    @relation(fields: [supplierId], references: [id])
  items           OrderItem[]
  status          OrderStatus @default(PENDING_PAYMENT)
  subtotal        Float
  commissionPct   Float       // snapshot da comissão no momento
  commissionAmt   Float       // valor em € retido pelo OXHUB
  supplierReceives Float      // valor repassado ao fornecedor
  deliveryFee     Float       @default(0)
  total           Float
  address         String
  addressDetail   String?
  notes           String?
  stripePaymentId String?
  stripeTransferId String?
  deliveryPhoto   String?
  deliveredAt     DateTime?
  createdAt       DateTime    @default(now())
  updatedAt       DateTime    @updatedAt
}

model OrderItem {
  id         String   @id @default(cuid())
  orderId    String
  order      Order    @relation(fields: [orderId], references: [id], onDelete: Cascade)
  materialId String
  material   Material @relation(fields: [materialId], references: [id])
  name       String   // snapshot do nome
  quantity   Int
  unitPrice  Float    // snapshot do preço
  total      Float
}

enum OrderStatus {
  PENDING_PAYMENT
  PAID
  CONFIRMED
  PREPARING
  DISPATCHED
  DELIVERED
  CANCELLED
  REFUNDED
}
```

---

#### ✅ Lógica de comissão (service)

```typescript
// workhub/orders/commission.service.ts
calculateOrder(items: CartItem[], supplier: Supplier) {
  const subtotal = items.reduce((s, i) => s + i.unitPrice * i.quantity, 0)
  const commissionAmt = subtotal * (supplier.commissionPct / 100)
  const supplierReceives = subtotal - commissionAmt
  return { subtotal, commissionAmt, supplierReceives, total: subtotal + deliveryFee }
}
```

---

### 1B. FRONTENDS — `workhub-materials` + `workhub-supplier`

#### `workhub-materials` — Marketplace (comprador)
**Stack:** Next.js 16 + Tailwind + Shadcn/ui + Framer Motion + React Query + Stripe.js  
**Deploy:** Vercel · **Domínio:** `materials.workhub.be` · **Porta local:** 3002  
**Responsabilidade:** catálogo público, busca, carrinho, checkout, tracking de pedido do cliente

#### `workhub-supplier` — Portal do Fornecedor (vendedor)
**Stack:** idêntico ao materials  
**Deploy:** Vercel · **Domínio:** `supplier.workhub.be` · **Porta local:** 3003  
**Responsabilidade:** dashboard da loja, CRUD de produtos, gestão de pedidos recebidos, financeiro + Stripe Connect

---

#### ✅ Setup inicial

```bash
cd ox-field-services-3
npx create-next-app@latest workhub-materials --typescript --tailwind --app
cd workhub-materials
npx shadcn@latest init
npx shadcn@latest add button input card badge dialog drawer sheet
npx shadcn@latest add select command toast skeleton separator
npm install @tanstack/react-query axios framer-motion
npm install @stripe/react-stripe-js @stripe/stripe-js
npm install next-themes lucide-react
npm install react-hook-form zod @hookform/resolvers
```

Copiar para o projeto:
- `design-system/tailwind.config.ts` → substituir o gerado
- `design-system/tokens.css` → importar no `globals.css`
- `design-system/components-web.tsx` → `src/components/ui/ox/`

---

#### [~] Estrutura de rotas (`src/app/`) — falta: pedidos/[id] cliente, pedidos/[id] loja, pagamento Stripe, área admin

```
app/
├── (public)/                        ← layout público (header + footer)
│   ├── page.tsx                     ← home: hero + categorias + produtos em destaque
│   ├── produtos/
│   │   ├── page.tsx                 ← catálogo geral com filtros
│   │   └── [id]/
│   │       └── page.tsx             ← detalhe do produto
│   ├── categoria/
│   │   └── [slug]/
│   │       └── page.tsx             ← listagem por categoria
│   └── fornecedor/
│       └── page.tsx                 ← landing para captar fornecedores
│
├── (loja)/                          ← layout do portal do fornecedor
│   └── loja/
│       ├── cadastro/
│       │   └── page.tsx             ← formulário de inscrição da loja
│       ├── dashboard/
│       │   └── page.tsx             ← visão geral: pedidos, receita, produtos
│       ├── produtos/
│       │   ├── page.tsx             ← lista de produtos da loja
│       │   ├── novo/
│       │   │   └── page.tsx         ← cadastrar novo produto
│       │   └── [id]/
│       │       └── page.tsx         ← editar produto
│       ├── pedidos/
│       │   ├── page.tsx             ← pedidos recebidos
│       │   └── [id]/
│       │       └── page.tsx         ← detalhe do pedido + atualizar status
│       └── financeiro/
│           └── page.tsx             ← repasses, comissões, extrato
│
├── (cliente)/                       ← layout autenticado cliente
│   └── conta/
│       ├── carrinho/
│       │   └── page.tsx
│       ├── checkout/
│       │   └── page.tsx             ← endereço + pagamento Stripe
│       ├── pedidos/
│       │   ├── page.tsx
│       │   └── [id]/
│       │       └── page.tsx         ← tracking do pedido
│       └── perfil/
│           └── page.tsx
│
└── (admin)/                         ← layout admin interno
    └── admin/
        ├── fornecedores/
        │   └── page.tsx             ← aprovar/rejeitar lojas
        ├── produtos/
        │   └── page.tsx             ← moderar catálogo
        └── pedidos/
            └── page.tsx             ← visão geral de todos os pedidos
```

---

#### [~] Componentes a criar (`src/components/`) — falta: ProductFilters, CheckoutForm, OrderCard, OrderStatus, SupplierCard, EarningsChart, OrdersTable

```
marketplace/
├── ProductCard.tsx          ← card do produto (imagem, nome, preço, loja, estoque)
├── ProductGrid.tsx          ← grid responsivo de produtos
├── ProductFilters.tsx       ← sidebar: categoria, preço (range), marca, loja, em stock
├── ProductImages.tsx        ← galeria com zoom
├── ProductSpecs.tsx         ← especificações técnicas em tabela
├── CategoryNav.tsx          ← navegação por categorias com ícones
├── CartDrawer.tsx           ← drawer lateral do carrinho
├── CartItem.tsx             ← linha do carrinho (foto, nome, qtd, preço)
├── CheckoutForm.tsx         ← endereço + Stripe Elements
├── OrderCard.tsx            ← card de pedido com status e timeline
├── OrderStatus.tsx          ← badge + timeline de status do pedido
│
supplier/
├── SupplierCard.tsx         ← card da loja no catálogo
├── SupplierForm.tsx         ← formulário de cadastro da loja
├── ProductForm.tsx          ← formulário de cadastro/edição de produto
├── EarningsChart.tsx        ← gráfico de receita (Recharts AreaChart)
├── OrdersTable.tsx          ← tabela de pedidos recebidos
│
shared/
├── SearchBar.tsx            ← barra de busca com autocomplete
├── PriceRange.tsx           ← slider de filtro de preço
├── StockBadge.tsx           ← "Em stock" / "Últimas X unid." / "Esgotado"
└── QuantitySelector.tsx     ← +/- com validação de stock
```

---

#### [~] Fluxo de checkout (Stripe) — página de checkout existe; falta página de pagamento com Stripe Elements e webhook

```
1. Cliente clica "Finalizar compra"
2. POST /workhub/orders → cria order com status PENDING_PAYMENT
3. Backend cria PaymentIntent no Stripe com:
   - amount: total em cêntimos
   - application_fee_amount: commissionAmt em cêntimos
   - transfer_data.destination: supplier.stripeAccountId
4. Frontend recebe clientSecret → monta Stripe Elements
5. Cliente confirma pagamento
6. Stripe dispara webhook → PATCH order status para PAID
7. Notificação automática para fornecedor + cliente
```

---

#### [ ] Fluxo de onboarding do fornecedor (Stripe Connect) — backend tem endpoints; falta testar e configurar no dashboard Stripe

```
1. Loja preenche cadastro → status PENDING
2. Admin aprova → APPROVED
3. Loja clica "Conectar conta bancária"
4. Backend cria Stripe Connect Express account
5. Redireciona para onboarding Stripe
6. Stripe redireciona de volta → stripeOnboarded = true
7. Loja já pode receber repasses automáticos
```

---

### 1C. DASHBOARD ADMIN (extensão do `ox-admin` existente)

Adicionar seção **Marketplace** no `ox-admin` já existente — sem criar novo app.

#### [ ] Páginas a adicionar no ox-admin — não iniciado

```
/marketplace/fornecedores        ← lista + aprovar/rejeitar
/marketplace/fornecedores/[id]   ← detalhe da loja + produtos + ganhos
/marketplace/produtos            ← moderar catálogo geral
/marketplace/pedidos             ← todos os pedidos + filtros
/marketplace/financeiro          ← comissões recebidas + repasses
```

#### [ ] Componentes para o admin — não iniciado

- `<SupplierApprovalCard />` — card com botões aprovar/rejeitar + VAT + documentos
- `<MarketplaceKPIs />` — total de vendas, comissão do mês, fornecedores ativos
- `<OrdersAdminTable />` — tabela com filtros por status, fornecedor, data

---

### 1D. SEED DE DADOS INICIAIS ✅

```typescript
// scripts/seed-marketplace.ts
// Categorias: 10 categorias base
// 1 supplier de teste (próprio)
// 20 materiais de exemplo com fotos
// Rodar: npx ts-node scripts/seed-marketplace.ts
```

---

### CRONOGRAMA FASE 1

```
✅ Semana 1   Schema Prisma + migrations (Supplier, Category, Material, Cart, Order)
              Seed de categorias e roles

✅ Semana 2   Backend: módulo suppliers (CRUD + aprovação + Stripe Connect onboarding)
              Backend: módulo categories (CRUD)

✅ Semana 3   Backend: módulo materials (CRUD + upload imagens + filtros)
              Backend: módulo cart (CRUD + summary)

✅ Semana 4   Backend: módulo orders (criar + status + comissão)
              ⚠️  Stripe webhook pendente (STRIPE_WEBHOOK_SECRET não configurado)

✅ Semana 5   workhub-materials: setup + design tokens + componentes base
              Home page Leroy Merlin style + CategoryNav + ProductGrid

✅ Semana 6   Página de produto (detalhe + galeria + add to cart)
              Busca por query param + fallback mock

✅ Semana 7   CartDrawer ✅ + checkout page ✅
              Página /conta/checkout/pagamento com Stripe Elements ✅
              Fix: supplierId + response parsing no checkout ✅

✅ Semana 8   Portal do fornecedor: cadastro + dashboard + pedidos + financeiro
              ⚠️  Stripe Connect onboarding não testado em produção

✅ Semana 9   Portal do fornecedor: produtos CRUD completo (novo + editar + remover)
              ⚠️  Admin no ox-admin: não iniciado

✅ Semana 9+  Separação em app dedicado: workhub-supplier (porta 3003)
              - Rota (loja) removida do workhub-materials
              - workhub-supplier criado com todas as páginas migradas
              - Links na landing de fornecedor apontam para supplier.workhub.be
              - API do marketplace limpa (só funções do comprador)

✅ Semana 10  Notificações: email fornecedor + cliente ✅
               - Email ao cliente ao criar pedido (PENDING_PAYMENT)
               - Email ao fornecedor quando Stripe confirma pagamento (PAID)
               - Email ao cliente em cada mudança de estado relevante
               Tracking de pedido /conta/pedidos/[id] ✅
               - Timeline visual de estados
               - Lista de produtos com imagens
               - Resumo financeiro + endereço de entrega
               - Banner de sucesso pós-pagamento Stripe

[ ] Semana 11  Deploy Vercel + domínio + testes end-to-end
               Onboarding do primeiro fornecedor real

[ ] Semana 12  Primeira venda · Ajustes · Monitoramento
               Documentar processo de onboarding de novos fornecedores
```

---

### ENTREGÁVEIS FASE 1

- ✅ Schema Prisma com todos os models do marketplace
- ✅ API completa: suppliers, categories, materials, cart, orders
- [ ] Stripe Connect funcionando (split automático de pagamento)
- ✅ Catálogo público com filtros e busca (`workhub-materials`)
- [~] Checkout completo com Stripe Elements — falta página de pagamento (`/conta/checkout/pagamento`)
- ✅ Portal do fornecedor separado em app dedicado (`workhub-supplier`)
  - ✅ `/cadastro` — registro da loja
  - ✅ `/dashboard` — KPIs + Stripe Connect CTA
  - ✅ `/produtos` — CRUD completo
  - ✅ `/pedidos` — gestão de pedidos recebidos
  - ✅ `/financeiro` — extrato + Stripe Connect
- [ ] Seção marketplace no ox-admin
- [ ] Deploy em produção (dois projetos Vercel: materials + supplier)
- [ ] **Primeira loja parceira ativa + primeira venda comissionada**

---

### MÉTRICAS DE SUCESSO FASE 1

| Métrica | Meta mês 1 | Meta mês 3 |
|---------|-----------|-----------|
| Fornecedores ativos | 1 | 5 |
| Produtos no catálogo | 20 | 150 |
| Pedidos/mês | 5 | 30 |
| GMV (volume de vendas) | €500 | €5.000 |
| Receita OXHUB (comissão ~12%) | €60 | €600 |

---

## ═══════════════════════════════════════════════
## FASE 2 — WORKHUB CORE (Semanas 13–28)
## ═══════════════════════════════════════════════

**Objetivo:** Conectar o marketplace com o ciclo completo de obras.
**Entrega:** Cliente solicita → medição → orçamento → aprovação → execução → relatório.

---

### 2A. BACKEND — Novos módulos

#### [ ] Módulo `catalog` — serviços disponíveis
```
GET  /workhub/catalog/services
POST /workhub/catalog/services   (admin)
```
Schema: `Service { id, name, slug, category, unit, basePrice, images }`

#### [ ] Módulo `quotation` — orçamentos
```
POST   /workhub/quotations
GET    /workhub/quotations
GET    /workhub/quotations/:id
PATCH  /workhub/quotations/:id
POST   /workhub/quotations/:id/approve
POST   /workhub/quotations/:id/reject
POST   /workhub/quotations/:id/pdf
```
Status: `REQUESTED → MEASURING → CALCULATING → SENT → APPROVED → REJECTED → EXECUTING → DONE`

#### [ ] Módulo `measurement` — medições técnicas
```
POST   /workhub/measurements
GET    /workhub/measurements/:id
PATCH  /workhub/measurements/:id
POST   /workhub/measurements/:id/complete
```

#### [ ] Módulo `partners` — prestadores de serviço
```
POST   /workhub/partners/apply
GET    /workhub/partners
PATCH  /workhub/partners/:id/approve
GET    /workhub/partners/:id/opportunities
POST   /workhub/partners/opportunities/:id/accept
```

#### [ ] Módulo `workhub-projects` — obras
```
POST   /workhub/projects
GET    /workhub/projects
GET    /workhub/projects/:id/timeline
```

---

### 2B. FRONTENDS FASE 2

| App | Quem usa | Prioridade |
|-----|----------|-----------|
| `workhub-web` | Cliente final (solicitar obra) | Alta |
| `workhub-quotation` | Orçamentista interno | Alta |
| `workhub-dashboard` | Gestor / admin | Média |
| `workhub-partners` | Parceiros prestadores | Média |
| `workhub-app` | Cliente mobile | Baixa |

> Estrutura detalhada de cada app: ver versão anterior do MASTER_PLAN ou criar task específica ao iniciar.

---

### CRONOGRAMA FASE 2

```
Semana 13–14  Backend: catalog + quotation + measurement
Semana 15–16  workhub-web: landing + fluxo de solicitação
Semana 17–18  workhub-quotation: interface do orçamentista + PDF
Semana 19–20  workhub-dashboard: KPIs + obras + orçamentos
Semana 21–22  workhub-partners: cadastro + oportunidades
Semana 23–24  workhub-app: app cliente mobile (Expo)
Semana 25–28  Integração marketplace ↔ orçamento (sugerir materiais da loja)
              Testes, ajustes, deploy
```

---

### ENTREGÁVEIS FASE 2

- [ ] Cliente solicita orçamento com fotos pelo workhub-web
- [ ] Orçamentista gera PDF de orçamento profissional
- [ ] Cliente aprova ou recusa pela plataforma
- [ ] Obra é criada e acompanhada até o relatório final
- [ ] Parceiros recebem e aceitam obras
- [ ] **Marketplace sugere materiais durante geração do orçamento** ← integração killer

---

## ═══════════════════════════════════════════════
## FASE 3 — IA + ESCALA (Semanas 29–44)
## ═══════════════════════════════════════════════

**Objetivo:** Automatizar o máximo. Chegar em €5k/mês de receita recorrente.

### 3A. Backend — Expansões IA
- `POST /ai/materials/suggest` — IA sugere materiais por tipo de obra (Claude vision)
- `POST /ai/quotation/estimate` — IA estima custo por fotos + descrição
- `POST /ai/report/generate` — IA gera relatório final em PT/FR/NL
- `POST /invoices/peppol` — faturação eletrônica belga

### 3B. Apps Fase 3
- `workhub-app-measurement` — app do técnico de medição (React Native)
- `workhub-app-delivery` — app do motorista de entrega (React Native)

### 3C. Integrações avançadas
- Sync de preços com Leroy Merlin / Gamma / Hubo (quando API disponível)
- Multilíngue: FR + NL + EN em todos os frontends (`next-intl`)
- Chat em tempo real (Supabase Realtime)
- Peppol (faturação eletrônica belga)

---

## DATABASE — ADIÇÕES AO SCHEMA PRISMA (Fase 1)

```prisma
// Adicionar em: ox-backend/prisma/schema.prisma

enum SupplierStatus { PENDING APPROVED REJECTED SUSPENDED }
enum OrderStatus    { PENDING_PAYMENT PAID CONFIRMED PREPARING DISPATCHED DELIVERED CANCELLED REFUNDED }

model Supplier         { ... }   // ver seção 1A
model MaterialCategory { ... }   // ver seção 1A
model Material         { ... }   // ver seção 1A
model Cart             { ... }   // ver seção 1A
model CartItem         { ... }   // ver seção 1A
model Order            { ... }   // ver seção 1A
model OrderItem        { ... }   // ver seção 1A
```

---

## INTEGRAÇÕES — CHECKLIST GERAL

| Integração | Fase | Status |
|-----------|------|--------|
| Supabase Auth | 1 | ✅ Existente |
| Supabase Storage (fotos) | 1 | ✅ Existente |
| Stripe Payments | 1 | ✅ Existente — configurar para materiais |
| **Stripe Connect Express** | **1** | **🔧 Configurar** |
| Stripe Webhook (orders) | 1 | 🔧 Configurar |
| HubSpot CRM | 1 | ✅ Existente |
| Notificações email | 1 | ✅ Existente — configurar templates |
| Toconline (contabilidade BE) | 1 | ✅ Existente |
| PDF generation | 2 | 📦 Instalar `@react-pdf/renderer` |
| Anthropic API (IA) | 3 | ✅ Existente — expandir uso |
| Peppol (fatura eletrônica) | 3 | 📦 Pesquisar lib |
| next-intl (multilíngue) | 3 | 📦 Instalar |
| Leroy Merlin / Gamma API | 3 | ❓ A pesquisar |

---

## SETUP INICIAL — CHECKLIST FASE 1

### Backend
- ✅ Backup do schema.prisma atual
- ✅ Criar pasta `src/modules/workhub/` no ox-backend
- ✅ Adicionar roles `CLIENT`, `SUPPLIER` ao enum existente
- ✅ Criar e rodar migration para novos models
- [ ] Configurar CORS para `materials.workhub.be` (ou domínio escolhido)
- [ ] Configurar Stripe Connect no dashboard Stripe (ativar Express accounts)
- [ ] Adicionar variáveis: `STRIPE_WEBHOOK_SECRET`, `STRIPE_CONNECT_CLIENT_ID`
- ✅ Seed de categorias iniciais (10 categorias)

### Frontend `workhub-materials`
- ✅ `npx create-next-app@latest workhub-materials`
- ✅ Instalar dependências (ver seção 1B)
- ✅ Importar tokens OX no `globals.css` (Inter, primary teal, backgrounds)
- ✅ Configurar `.env.local` com NEXT_PUBLIC_API_URL + Stripe key + NEXT_PUBLIC_SUPPLIER_URL
- ✅ Configurar `next-themes` com `defaultTheme="light"`
- ✅ Rota `(loja)` removida — fornecedor usa app separado

### Frontend `workhub-supplier` (separado em Mai 2026)
- ✅ App criado em `workhub-supplier/` (porta 3003)
- ✅ Mesmos tokens OX, mesmas deps que `workhub-materials`
- ✅ Rotas: `/cadastro`, `/dashboard`, `/produtos`, `/produtos/novo`, `/produtos/[id]`, `/pedidos`, `/financeiro`
- ✅ Sidebar layout dedicado para fornecedor
- ✅ `lib/api.ts` com apenas as funções de supplier/orders do fornecedor
- [ ] Configurar autenticação (login/logout com token)

### Deploy
- [ ] Criar projeto na Vercel para `workhub-materials` → `materials.workhub.be`
- [ ] Criar projeto na Vercel para `workhub-supplier` → `supplier.workhub.be`
- [ ] Configurar variáveis de ambiente na Vercel (ambos)
- [ ] Configurar webhook Stripe apontando para produção

---

## CUSTO OPERACIONAL MENSAL (solo)

| Item | EUR/mês | BRL/mês |
|------|---------|---------|
| Claude Pro / API | €18 | ~R$ 112 |
| Cursor Pro | €18 | ~R$ 112 |
| Supabase Free → Pro | €0–25 | R$ 0–155 |
| Vercel Free → Pro | €0–20 | R$ 0–124 |
| Domínios + email | €10 | ~R$ 62 |
| EAS Build (mobile, Fase 2+) | €0–30 | R$ 0–186 |
| **TOTAL** | **€46–121/mês** | **~R$ 285–751/mês** |

---

*Master Plan — OXHUB/WORKHUB — Maio 2026 — Solo dev + IA*
*Fase 1 priorizada: Marketplace de materiais para receita imediata*
