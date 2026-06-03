# Melhoria de Ponta a Ponta: Cadastro de Produtos e Recebimento de Pedidos (Store Worker)

Este plano descreve a evolução da aba de Ferramentas no painel de administração, transformando-a num **Store Worker** (Marketplace interno) com uma UI moderna e um fluxo end-to-end real. 

O plano foi refinado para tratar o código existente como uma **evolução e rebrand**, reutilizando componentes e resolvendo conflitos de domínio (empréstimo vs compra), em vez de uma reconstrução do zero.

## User Review Required

> [!IMPORTANT]
> **Decisão sobre Checkout vs Store**: O plano assume a **Decisão B (Separação)**: Manteremos o inventário de empréstimos (`/tools` ou renomeado para "Inventário/Empréstimos") separado do catálogo de compras (`/store-worker/catalog`). Misturar os dois no mesmo fluxo causaria conflitos entre "SKU comprável" e "Ativo físico emprestado". Concorda com esta separação?

## Proposed Changes (Faseadas)

---

### FASE 1 — Fundação (Backend & Admin Admin Operacional)

#### [MODIFY] `ox-backend/prisma/schema.prisma`
- Expandir o modelo `Tool` (mantendo-o distinto do B2B `Material`):
  - `description String?`
  - `brand String?`
  - `price Decimal?`
  - `stock Int @default(0)`
  - `active Boolean @default(true)` (para ocultar do catálogo sem apagar)
  - `productCode String?`
- Expandir `ToolRequisitionItem`:
  - Adicionar `toolId String?` (FK opcional para manter referência ao produto, além do snapshot de texto).
- Gerar migrações.

#### [MODIFY] `ox-backend` (Controladores e Serviços)
- **Tool Service**: Atualizar os DTOs (`CreateToolDto`, `UpdateToolDto`) para aceitar os novos campos.
- Garantir filtragem por `active=true` e `organizationId` no endpoint de listagem.
- **ToolRequisition Service**:
  - Validar se o `unitPrice` enviado corresponde ao `Tool.price`.
  - Bloquear pedidos se `stock < quantity`.
  - Decrementar o `Tool.stock` quando a requisição passar para `APPROVED` ou `DELIVERED`.

#### [MODIFY] `ox-admin/components/layout/dashboard-nav.ts`
- Renomear/Separar navegação:
  - Criar secção **STORE WORKER**:
    - **Catálogo de Produtos** (`/store-worker/catalog`)
    - **Pedidos de Compra** (`/store-worker/orders`)
  - (Opcional, dependendo da decisão) Manter "Empréstimos/Inventário" em `MANAGEMENT` para gerir `ToolCheckout`.
  - Adicionar redirects (`next.config.mjs` ou middleware) de `/tools/requisitions` para `/store-worker/orders`.

#### [MODIFY] UI do Admin Panel (Refactor)
Em vez de apagar os componentes existentes, vamos adaptá-los:
- **Catálogo**: Mover/adaptar `app/[locale]/(dashboard)/tools/page.tsx` para `/store-worker/catalog/page.tsx`.
  - Adaptar o `ToolCard` existente (adicionar prop `mode: 'store' | 'checkout'`) para mostrar preço e stock.
  - Reutilizar o `NewToolModal` ou `ToolForm` existente, adicionando os novos campos do formulário (preço, marca, stock).
- **Pedidos**: Mover `app/[locale]/(dashboard)/tools/requisitions/...` para `/store-worker/orders/...`.
  - O `RequisitionsPageClient.tsx` atual já é robusto. Vamos apenas injetar o cálculo do total do pedido, suporte a i18n (`storeWorker`), e melhorar a visualização dos detalhes da requisição.

---

### FASE 2 — E2E Real (Worker App)

O objetivo desta fase é abandonar os dados *hardcoded* (`_kProducts` mock) e fechar o ciclo de ponta a ponta.

#### [MODIFY] `ox-app-worker` (Frontend Mobile)
- **Catálogo Dinâmico**: Alterar a tela de "Shopping" (`workers_shopping_screen.dart` ou similar) para consumir o endpoint `GET /tools` (filtrando por ativos e com stock).
- Renderizar os produtos usando as imagens, preços e descrições vindos da API.
- **Integração de Checkout**: Ao confirmar o carrinho, enviar o payload correto para o endpoint de criação de `ToolRequisition` com as quantidades e preços finais.
- **UX**: Garantir que as abas de "Pedir Emprestado" e "Comprar (Store)" estejam claras para o trabalhador.

---

### FASE 3 — Polish (Nice-to-have)

Melhorias contínuas pós-lançamento:
- **Kanban para Pedidos**: Adicionar uma vista alternativa (Kanban board) ao `RequisitionsPageClient` no admin panel.
- **Promoções / Badges**: Suporte a tags dinâmicas ("Promo", "Novo") baseadas em regras de negócio.
- **Tratamento de Dados Legados**: Script para atualizar as *tools* antigas (preencher `active=true`, `stock=0`, etc.).

## Verification Plan

### Automated Tests
- Validar as alterações no Prisma gerando a *migration* e rodando `npm run build` no backend.
- Checar se as regras de stock falham corretamente em testes de API (se existirem).
- Confirmar *build* do Admin Panel.

### Manual Verification (E2E)
1. **Admin**: Entrar no "Store Worker > Catálogo", editar uma ferramenta legada para ter `stock=10` e `price=50.00`.
2. **Worker App**: Abrir a loja, verificar que o produto aparece com os dados corretos (sem ser mock).
3. **Worker App**: Comprar 2 unidades e submeter o pedido.
4. **Admin**: Ir a "Pedidos de Compra", verificar o novo pedido.
5. **Backend**: Aprovar o pedido no Admin, e garantir na base de dados que o stock da ferramenta desceu para 8.
