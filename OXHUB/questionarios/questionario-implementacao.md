# OXHUB — Questionário de Implementação

> Infraestrutura Digital da Construção Europeia
> Responda este questionário para definir como a plataforma será construída.

---

## 1. Stack Tecnológico

**1.1 Frontend**
- [ ] Next.js (React)
- [ ] Nuxt.js (Vue)
- [ ] Remix
- [ ] SvelteKit
- [ ] Outro: ___

**1.2 Backend / API**
- [ ] Node.js + Express/Fastify
- [ ] Next.js API Routes (fullstack)
- [ ] Django / FastAPI (Python)
- [ ] Laravel (PHP)
- [ ] Go
- [ ] Outro: ___

**1.3 Banco de Dados**
- [ ] PostgreSQL
- [ ] MySQL / MariaDB
- [ ] MongoDB
- [ ] Supabase (Postgres gerenciado)
- [ ] PlanetScale
- [ ] Outro: ___

**1.4 ORM / Query Builder**
- [ ] Prisma
- [ ] Drizzle
- [ ] TypeORM
- [ ] Sequelize
- [ ] Outro: ___

**1.5 Hospedagem / Deploy**
- [ ] Vercel
- [ ] Railway
- [ ] AWS (EC2 / ECS / Lambda)
- [ ] Google Cloud
- [ ] Azure
- [ ] VPS próprio (DigitalOcean, Hetzner, etc.)
- [ ] Outro: ___

---

## 2. Autenticação & Usuários

**2.1 Solução de Auth**
- [ ] NextAuth / Auth.js
- [ ] Clerk
- [ ] Supabase Auth
- [ ] Firebase Auth
- [ ] Auth0
- [ ] Custom JWT
- [ ] Outro: ___

**2.2 Tipos de usuário na plataforma**
- [ ] Cliente final (quem contrata serviços)
- [ ] Prestador de serviço (pessoa física)
- [ ] Empresa prestadora (pessoa jurídica)
- [ ] Fornecedor de materiais
- [ ] Locadora de equipamentos
- [ ] Administrador OXHUB
- [ ] Outros: ___

**2.3 Verificação de identidade (KYC)**
- [ ] Não é necessário na Fase 1
- [ ] Verificação manual por email/documentos
- [ ] Integração com serviço de KYC (ex: Stripe Identity, Onfido, Sumsub)
- [ ] Outro: ___

---

## 3. Pagamentos & Split Financeiro

**3.1 Gateway de pagamento preferido**
- [ ] Stripe (recomendado para Europa)
- [ ] Mollie (forte na Bélgica/Holanda)
- [ ] Adyen
- [ ] PayPal
- [ ] Outro: ___

**3.2 Como será feito o split automático de pagamento?**
- [ ] Stripe Connect (marketplace nativo)
- [ ] Wallets internas + transferência manual
- [ ] Combinação: wallet interna + payout automático
- [ ] Ainda não definido

**3.3 Escrow / Garantia**
- [ ] Nativo via Stripe (hold de fundos)
- [ ] Wallet interna da OXHUB (manual)
- [ ] Integração com escrow terceirizado
- [ ] Não implementar na Fase 1

**3.4 Moedas suportadas**
- [ ] Apenas EUR (€)
- [ ] EUR + GBP
- [ ] Multi-moeda europeia

**3.5 Métodos de pagamento**
- [ ] Cartão de crédito/débito
- [ ] SEPA Direct Debit
- [ ] Bancontact (Bélgica)
- [ ] iDEAL (Holanda)
- [ ] Outro: ___

---

## 4. Escopo Geográfico

**4.1 Países no lançamento (Fase 1)**
- [ ] Bélgica
- [ ] Holanda
- [ ] França
- [ ] Alemanha
- [ ] Portugal
- [ ] Outro: ___

**4.2 Idiomas na Fase 1**
- [ ] Português
- [ ] Inglês
- [ ] Francês
- [ ] Holandês (Flamengo)
- [ ] Alemão
- [ ] Outro: ___

---

## 5. Funcionalidades Core (Fase 1)

**5.1 O que é obrigatório no MVP?**
- [ ] Cadastro e perfil de parceiro/prestador
- [ ] Listagem de serviços com categorias
- [ ] Solicitação de orçamento pelo cliente
- [ ] Matching automático cliente ↔ prestador
- [ ] Chat/mensagens entre partes
- [ ] Pagamento e split automático
- [ ] Avaliações e reviews
- [ ] Dashboard de analytics para parceiros
- [ ] Painel administrativo OXHUB
- [ ] Outro: ___

**5.2 Sistema de ranking (Bronze/Silver/Gold/Platinum)**
- [ ] Implementar desde a Fase 1
- [ ] Implementar na Fase 2
- [ ] Implementar na Fase 3

**5.3 Planos de assinatura (Basic/PRO/Business/Enterprise)**
- [ ] Todos desde a Fase 1
- [ ] Apenas Basic + PRO no MVP
- [ ] Sem assinatura na Fase 1 (somente comissão)

---

## 6. Marketplace & Matching

**6.1 Como o cliente encontra um prestador?**
- [ ] Busca por categoria + localização
- [ ] O cliente posta um projeto e prestadores fazem propostas
- [ ] OXHUB faz o matching automático
- [ ] Combinação dos anteriores

**6.2 Geolocalização é obrigatória?**
- [ ] Sim, fundamental desde o MVP
- [ ] Sim, mas pode ser por código postal
- [ ] Não é necessária no MVP

**6.3 Como funciona o processo de orçamento?**
- [ ] Cliente descreve o serviço → prestadores enviam propostas
- [ ] Prestador tem preço fixo na listagem
- [ ] Ambos (preço fixo para serviços simples, proposta para obras maiores)

---

## 7. Mobile

**7.1 App mobile é necessário?**
- [ ] Sim, nativo (React Native / Flutter)
- [ ] Sim, mas PWA é suficiente para o MVP
- [ ] Não, apenas web responsivo por agora

**7.2 Se app nativo, qual plataforma primeiro?**
- [ ] iOS + Android simultâneo
- [ ] Android primeiro
- [ ] iOS primeiro

---

## 8. Integrações (Fases 2 e 3)

**8.1 PEPPOL (e-invoicing europeu)**
- [ ] Essencial — deve entrar na Fase 2
- [ ] Fase 3 está bem
- [ ] Não sei o que é, precisamos conversar

**8.2 ERP**
- [ ] SAP
- [ ] Odoo
- [ ] QuickBooks / Exact
- [ ] Custom API genérica
- [ ] Não é prioridade

**8.3 IA para orçamentos automáticos (Fase 3)**
- [ ] Usar API da Anthropic (Claude)
- [ ] Usar OpenAI API
- [ ] Modelo proprietário
- [ ] Definir depois

---

## 9. Design & Branding

**9.1 O design do HTML atual (dark, orange, Bebas Neue) é o design final?**
- [ ] Sim, seguir exatamente este visual
- [ ] É base, mas precisa de ajustes
- [ ] Não, será redesenhado

**9.2 Component library / UI kit**
- [ ] CSS puro / Tailwind (como está no HTML)
- [ ] shadcn/ui + Tailwind
- [ ] Radix UI
- [ ] MUI (Material UI)
- [ ] Outro: ___

---

## 10. Prioridade e Timeline

**10.1 Qual é o prazo estimado para o MVP (Fase 1)?**
- [ ] 1–2 meses
- [ ] 3–4 meses
- [ ] 6 meses
- [ ] Sem prazo definido

**10.2 Você vai construir sozinho ou com equipe?**
- [ ] Sozinho (solo dev)
- [ ] Equipe pequena (2–3 pessoas)
- [ ] Equipe maior
- [ ] Ainda não definido

**10.3 Qual é a primeira coisa que deve funcionar no MVP?**
> Descreva em uma frase o fluxo mais importante que precisa existir no dia 1:

```
___________________________________________
```

**10.4 O que pode ficar para depois sem comprometer o lançamento?**
> Ex: chat em tempo real, app mobile, ERP, etc.

```
___________________________________________
```

---

## 11. Dados & Compliance

**11.1 GDPR**
- [ ] Precisa de suporte desde o MVP
- [ ] Implementar depois do lançamento
- [ ] Já tenho um DPO / advogado cuidando disso

**11.2 Onde ficam armazenados os dados?**
- [ ] Obrigatoriamente dentro da UE
- [ ] Qualquer região é aceitável por agora

---

*Preencha e envie de volta — a partir das respostas, definimos a arquitetura e iniciamos a implementação.*
