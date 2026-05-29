# Estimativa de Custo — Equipe para o Ecossistema OXHUB / WORKHUB

**Data:** Maio 2026  
**Escopo:** OX Field Services (redesign) + WORKHUB completo (novo)  
**Mercado-alvo:** Bélgica (salários referência: Europa Ocidental / Remote)

---

## 1. ESCOPO DE INTERFACES A CRIAR

### 1.1 Redesign — OX Field Services (interfaces existentes geradas por IA)

| App | Plataforma | Telas estimadas |
|-----|-----------|----------------|
| ox-app-worker | React Native (mobile) | 35–45 telas |
| ox-app-admin | Web (dashboard) | 30–40 telas |
| ox-app-client | Web + mobile | 25–35 telas |
| ox-app-inspector | React Native (mobile) | 18–25 telas |
| **Subtotal Field Services** | | **~108–145 telas** |

### 1.2 Novo — WORKHUB Ecosystem

| Módulo | Plataforma | Telas estimadas |
|--------|-----------|----------------|
| WORKHUB CLIENT | Web + mobile | 45–60 telas |
| OX MEASUREMENT APP | Mobile (AR/câmera) | 25–35 telas |
| OX QUOTATION SYSTEM | Web | 28–38 telas |
| OX MATERIALS HUB | Web + mobile (e-commerce) | 55–75 telas |
| DELIVERY & LOGISTICS | Mobile (motorista) | 18–25 telas |
| FIELD SERVICE MANAGEMENT | Mobile + web | 35–45 telas |
| WORKHUB PARTNERS | Web portal | 28–38 telas |
| OX MANAGEMENT DASHBOARD | Web (admin) | 32–42 telas |
| **Subtotal WORKHUB** | | **~266–358 telas** |

### Total Geral: ~374–503 telas | Design System unificado obrigatório

---

## 2. EQUIPE NECESSÁRIA

### 2.1 Design (UX/UI)

| Papel | Responsabilidade | Contrato | Duração |
|-------|-----------------|----------|---------|
| **Lead UX/UI Designer** | Design system, arquitetura de informação, fluxos principais, revisão geral | Full-time | 18–24 meses |
| **UI Designer — Web** | Dashboards, portais web, e-commerce, admin | Full-time | 12–18 meses |
| **UI Designer — Mobile** | Apps React Native (worker, client, inspector, measurement, delivery) | Full-time | 12–18 meses |
| **UX Researcher** (opcional) | Testes com usuários, validação de fluxos, entrevistas | Part-time / Freelancer | 3–6 meses |

**Nota:** Com 3 designers trabalhando em paralelo, o design do ecossistema completo leva ~6–9 meses. Para MVP, ~3–4 meses.

---

### 2.2 Desenvolvimento

| Papel | Stack | Contrato | Duração |
|-------|-------|----------|---------|
| **Tech Lead / Arquiteto** | NestJS, Prisma, Supabase, system design | Full-time | 24 meses |
| **Backend Developer** | NestJS, PostgreSQL, APIs, integrações | Full-time | 18–24 meses |
| **Frontend Developer — Web** | Next.js / React, implementação das UIs | Full-time | 18–24 meses |
| **Mobile Developer** | React Native / Expo, 5+ apps | Full-time | 18–24 meses |
| **DevOps / Infraestrutura** | CI/CD, Supabase, deploy, segurança | Part-time / Freelancer | 12 meses |

---

### 2.3 Produto e Gestão

| Papel | Responsabilidade | Contrato |
|-------|-----------------|----------|
| **Product Manager** | Roadmap, priorização, comunicação stakeholders | Full-time |
| **QA Engineer** | Testes, regressão, UAT | Part-time |
| **Project Manager** (opcional para MVP) | Sprints, entrega, gestão da equipe | Part-time |

---

## 3. ESTIMATIVA DE CUSTO MENSAL — 3 CENÁRIOS

### CENÁRIO A — Lean / Bootstrapped (equipe remota, Europa de Leste / Brasil)
*Para MVP: primeiros 6–8 meses*

| Papel | Custo/mês (€) |
|-------|--------------|
| Lead UX/UI Designer | 2.000 – 3.000 |
| UI Designer Mobile | 1.500 – 2.500 |
| UI Designer Web | 1.500 – 2.200 |
| Tech Lead / Full-stack | 3.000 – 4.500 |
| Backend Developer | 2.500 – 3.500 |
| Frontend Developer | 2.000 – 3.000 |
| Mobile Developer | 2.500 – 3.500 |
| QA (part-time) | 800 – 1.200 |
| **TOTAL/MÊS** | **~17.800 – 23.400 €** |

**Custo MVP (6 meses):** €107.000 – €140.000

---

### CENÁRIO B — Startup (mix remote + Europa Ocidental)
*Para produto completo: 12–18 meses*

| Papel | Custo/mês (€) |
|-------|--------------|
| Lead UX/UI Designer | 4.000 – 5.500 |
| UI Designer Mobile | 3.000 – 4.000 |
| UI Designer Web | 2.800 – 3.800 |
| UX Researcher (freelance) | 1.500 – 2.500 |
| Tech Lead / Arquiteto | 6.000 – 8.000 |
| Backend Developer | 4.500 – 6.000 |
| Frontend Developer | 4.000 – 5.500 |
| Mobile Developer | 4.500 – 6.000 |
| DevOps (part-time) | 2.000 – 3.000 |
| Product Manager | 4.500 – 6.000 |
| QA Engineer (part-time) | 1.500 – 2.500 |
| **TOTAL/MÊS** | **~38.300 – 52.800 €** |

**Custo 12 meses:** €459.000 – €633.000  
**Custo 18 meses:** €689.000 – €950.000

---

### CENÁRIO C — Equipe Completa (Bélgica / Europa Ocidental, FT local)
*Para empresa estruturada, com investimento*

| Papel | Custo/mês (€ bruto + encargos ~40%) |
|-------|--------------------------------------|
| Lead UX/UI Designer | 7.000 – 9.000 |
| UI Designer Mobile | 5.500 – 7.000 |
| UI Designer Web | 5.000 – 6.500 |
| UX Researcher | 4.500 – 6.000 |
| Tech Lead / CTO | 10.000 – 14.000 |
| Backend Developer | 7.000 – 9.000 |
| Frontend Developer | 6.500 – 8.500 |
| Mobile Developer | 7.000 – 9.000 |
| DevOps | 6.500 – 8.500 |
| Product Manager | 7.000 – 9.000 |
| QA Engineer | 4.500 – 6.000 |
| Project Manager | 5.500 – 7.000 |
| **TOTAL/MÊS** | **~76.000 – 99.500 €** |

**Custo 12 meses:** €912.000 – €1.194.000

---

## 4. CUSTO ESPECÍFICO — DESIGN DO ECOSSISTEMA

### Volume de trabalho por designer
- Média de produção: 3–5 telas/dia (Figma, mobile-first, design system)
- Total de telas: ~374–503

| Nível da equipe | Telas/dia | Meses para concluir (3 designers) | Custo total design |
|-----------------|-----------|----------------------------------|-------------------|
| Lean (remoto) | 3 | ~8–10 meses | €50.000 – €75.000 |
| Standard | 4 | ~6–8 meses | €90.000 – €130.000 |
| Premium | 5 | ~5–6 meses | €150.000 – €200.000 |

### Entregáveis de design esperados
- [ ] Design System completo (tipografia, cores, componentes, tokens)
- [ ] Styleguide documentado
- [ ] Protótipos interativos Figma por módulo
- [ ] Handoff para devs (Figma + Zeplin / Figma Dev Mode)
- [ ] Guidelines de animação e microinteração
- [ ] Versões Web + Mobile para cada interface
- [ ] Dark mode (opcional para fase 2)

---

## 5. FASES E PRIORIDADES DE DESIGN

### Fase 1 — MVP (Meses 1–4) | Foco: Field Services redesign + WORKHUB core
**Interfaces prioritárias:**
1. Design System base (obrigatório primeiro)
2. ox-app-worker redesign (equipe de campo usa todo dia)
3. ox-app-admin redesign (gestor usa todo dia)
4. WORKHUB CLIENT — web (captação de clientes)
5. OX QUOTATION SYSTEM (geração de orçamentos)
6. OX MANAGEMENT DASHBOARD

**Equipe mínima Fase 1:** 2 designers + 1 tech lead + 2 devs

### Fase 2 — Expansão (Meses 5–10)
1. WORKHUB CLIENT — mobile
2. OX MATERIALS HUB (web + mobile)
3. OX MEASUREMENT APP
4. ox-app-client e ox-app-inspector redesign
5. WORKHUB PARTNERS portal

### Fase 3 — Plataforma Completa (Meses 11–18)
1. DELIVERY & LOGISTICS app
2. Integrações visuais (Peppol, e-commerce avançado)
3. Refinamentos e testes de usabilidade
4. Design para IA features

---

## 6. CUSTOS NÃO RECORRENTES (One-time)

| Item | Custo estimado (€) |
|------|--------------------|
| Design System completo (base) | 8.000 – 20.000 |
| Licenças Figma (3 designers, 1 ano) | 1.500 – 3.000 |
| Ferramentas de gestão (Linear, Notion, etc.) | 500 – 1.500/ano |
| Testes de usabilidade com usuários reais (Bélgica) | 3.000 – 8.000 |
| Setup DevOps / infraestrutura inicial | 2.000 – 5.000 |
| Domínios, emails, certificados, staging | 500 – 1.500/ano |

---

## 7. CENÁRIO D — Solo Dev (você) + 1 Designer de Interfaces

> Modelo mais simples possível: você vibecoda 100% do desenvolvimento, contrata apenas um designer UX/UI para criar as interfaces em Figma.

### Como funciona na prática
- **Você:** backend (NestJS/Prisma), frontend web (Next.js), mobile (React Native/Expo), DevOps, produto
- **Designer:** Design System, Figma de todas as telas, handoff, iterações conforme feedback

### Produção esperada
- Designer entrega telas em Figma → você implementa com IA (Cursor, Claude, Copilot)
- Velocidade de implementação com vibecoding: 3–8× mais rápido que dev manual
- Risco: gargalo na implementação (você é o único dev)

### Custo mensal

| Item | EUR/mês | BRL/mês |
|------|---------|---------|
| Designer UX/UI Sênior (remoto, Brasil/Portugal) | €1.800 – €3.000 | R$ 11.200 – R$ 18.600 |
| Designer UX/UI Mid-level (remoto, Brasil) | €900 – €1.600 | R$ 5.600 – R$ 9.900 |
| Ferramentas (Figma, Linear, Notion) | €80 – €150 | R$ 500 – R$ 930 |
| Infraestrutura (Supabase, hosting, domínios) | €150 – €300 | R$ 930 – R$ 1.860 |
| **TOTAL mínimo (mid designer)** | **~€1.130 – €2.050** | **~R$ 7.030 – R$ 12.700** |
| **TOTAL ideal (sênior designer)** | **~€2.030 – €3.450** | **~R$ 12.600 – R$ 21.400** |

### Tempo estimado para MVP (você + 1 designer)
- Design do MVP: 6–10 semanas
- Implementação com vibecoding: 12–20 semanas em paralelo/sequência
- **Total MVP funcional: 4–6 meses**

### O que o designer entrega
1. Design System base (cores, tipografia, componentes)
2. Telas prioritárias do MVP em Figma (60–90 telas)
3. Protótipos interativos para validar fluxos
4. Handoff com especificações para implementação
5. Iterações conforme você implementa e testa

### Restrição deste cenário
- Não é escalável além do MVP sem contratar mais devs
- Sua capacidade de entrega limita o roadmap
- Ideal para validar o produto e chegar nos primeiros clientes pagantes

---

## 7B. EQUIPE MÍNIMA VIÁVEL (MVT)

> Time menor possível para entregar o produto sem depender só de você.

| Papel | Tipo | Custo EUR/mês | Custo BRL/mês |
|-------|------|--------------|--------------|
| **Você** (tech lead + backend + produto) | Fundador | — | — |
| **Lead UX/UI Designer** | Freelancer remoto sênior | €2.000 – €3.200 | R$ 12.400 – R$ 19.800 |
| **Frontend Dev Web** (Next.js/React) | Freelancer remoto | €1.800 – €3.000 | R$ 11.200 – R$ 18.600 |
| **Mobile Dev** (React Native) | Freelancer remoto | €2.000 – €3.200 | R$ 12.400 – R$ 19.800 |
| Infraestrutura + ferramentas | Serviços | €300 – €600 | R$ 1.860 – R$ 3.700 |
| **TOTAL MVT/mês** | | **€6.100 – €10.000** | **R$ 37.800 – R$ 62.000** |

**MVP com MVT: 4–5 meses → custo total: €24.000 – €50.000 / R$ 149.000 – R$ 310.000**

### Quando usar a MVT
- Quando você precisar acelerar a entrega além do vibecoding solo
- Quando tiver receita inicial (€5k–10k/mês) e quiser escalar
- Quando precisar de mobile e web em paralelo ao mesmo tempo

---

## 8. COMPARAÇÃO GERAL — TODOS OS CENÁRIOS (EUR e BRL)

> Câmbio de referência: **1 EUR ≈ R$ 6,20** (maio 2026, aproximado)

### Custo mensal por cenário

| Cenário | Equipe | EUR/mês | BRL/mês |
|---------|--------|---------|---------|
| **D — Solo + 1 Designer** | 2 pessoas | €1.100 – €3.450 | R$ 6.800 – R$ 21.400 |
| **MVT — Mínima Viável** | 4 pessoas | €6.100 – €10.000 | R$ 37.800 – R$ 62.000 |
| **A — Lean Remota** | 8 pessoas | €17.800 – €23.400 | R$ 110.000 – R$ 145.000 |
| **B — Startup Híbrida** | 11 pessoas | €38.300 – €52.800 | R$ 237.000 – R$ 327.000 |
| **C — Completa Bélgica** | 12 pessoas | €76.000 – €99.500 | R$ 471.000 – R$ 617.000 |

### Custo total até MVP (6 meses)

| Cenário | EUR total | BRL total |
|---------|-----------|-----------|
| **D — Solo + 1 Designer** | €6.600 – €20.700 | R$ 41.000 – R$ 128.000 |
| **MVT — Mínima Viável** | €24.000 – €50.000 | R$ 149.000 – R$ 310.000 |
| **A — Lean Remota** | €107.000 – €140.000 | R$ 663.000 – R$ 868.000 |
| **B — Startup Híbrida** | €230.000 – €317.000 | R$ 1.426.000 – R$ 1.965.000 |
| **C — Completa Bélgica** | €456.000 – €597.000 | R$ 2.827.000 – R$ 3.701.000 |

### Custo total até produto completo (18 meses)

| Cenário | EUR total | BRL total |
|---------|-----------|-----------|
| **D — Solo + 1 Designer** | €20.000 – €62.000 | R$ 124.000 – R$ 384.000 |
| **MVT — Mínima Viável** | €73.000 – €150.000 | R$ 453.000 – R$ 930.000 |
| **A — Lean Remota** | €320.000 – €421.000 | R$ 1.984.000 – R$ 2.610.000 |
| **B — Startup Híbrida** | €689.000 – €950.000 | R$ 4.272.000 – R$ 5.890.000 |
| **C — Completa Bélgica** | €1.368.000 – €1.791.000 | R$ 8.482.000 – R$ 11.104.000 |

---

## 9. RECOMENDAÇÃO PRÁTICA PARA O CONTEXTO ATUAL

Dado que o projeto está em fase **bootstrapped / solo dev**, a recomendação é:

### Contratação imediata (mínimo viável de equipe)
| Prioridade | Papel | Tipo | EUR/mês | BRL/mês |
|-----------|-------|------|---------|---------|
| 1 | **Lead UX/UI Designer** | Freelancer remoto sênior | €2.000 – €3.200 | R$ 12.400 – R$ 19.800 |
| 2 | **Frontend Developer Web** | Freelancer remoto | €1.800 – €3.000 | R$ 11.200 – R$ 18.600 |
| 3 | **Mobile Developer** (React Native) | Freelancer remoto | €2.000 – €3.200 | R$ 12.400 – R$ 19.800 |

**Custo mínimo operacional: €5.800 – €9.400/mês | R$ 36.000 – R$ 58.000/mês**

> Com essa equipe de 3 pessoas + você como tech lead/backend, já é possível entregar o MVP em 5–7 meses.

### Onde encontrar
- **Designers:** Dribbble, Behance, Toptal, Fiverr Pro, LinkedIn (Portugal, Brasil, Polônia)
- **Devs:** Toptal, Deel, Workana, LinkedIn, referências pessoais
- **Avaliação de designers:** teste pago de 1–2 telas do campo existente (€150–300 / R$ 930–1.860)

---

*Câmbio de referência: 1 EUR ≈ R$ 6,20 (maio 2026, aproximado)*  
*Documento gerado em Maio 2026 — referência para planejamento inicial*
