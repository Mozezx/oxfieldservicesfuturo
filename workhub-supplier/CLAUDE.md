@../workhub-materials/AGENTS.md

# workhub-supplier

Portal exclusivo para fornecedores da plataforma OXHUB. Separado do marketplace (`workhub-materials`) para manter clara a separação entre quem compra e quem vende.

## Porta
`npm run dev` → porta **3003**

## Estrutura de rotas
- `/cadastro` — registro da loja (fora do layout de sidebar)
- `/dashboard` — visão geral: receita, pedidos, comissão
- `/produtos` — listagem de produtos
- `/produtos/novo` — cadastrar produto
- `/produtos/[id]` — editar produto
- `/pedidos` — pedidos recebidos + atualizar status
- `/financeiro` — extrato financeiro + Stripe Connect

## Regras
- Nunca misturar lógica de comprador (cart, checkout) neste app
- Auth token em `localStorage.getItem('wh_token')`
- NEXT_PUBLIC_API_URL aponta para o ox-backend (porta 3000)
