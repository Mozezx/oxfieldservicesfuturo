# OXHUB / WORKHUB — Plano de Engenharia de Software

---

> **AVISO IMPORTANTE**
> Este documento **não é um plano definitivo de desenvolvimento**. Trata-se de uma **abordagem inicial para planeamento de engenharia de software**, com o objetivo de mapear o que já existe, identificar o que falta construir e propor uma ordem lógica de implementação com estimativas de tempo aproximadas. Os prazos indicados são estimativas baseadas em desenvolvimento solo (vibe-coding) e podem variar significativamente conforme a equipa, as prioridades de negócio e a complexidade real encontrada durante o desenvolvimento. Este documento deve ser revisto e ajustado regularmente.

---

## 1. Visão Geral do Ecossistema

O **WORKHUB** é uma plataforma integrada que centraliza toda a cadeia da construção civil na Bélgica: do primeiro contacto do cliente até ao relatório final da obra. O ecossistema é composto por **8 módulos principais** que comunicam entre si através de uma API central.

### Mapa de Módulos

| # | Módulo | Utilizadores Principais | Status Atual |
|---|---|---|---|
| 1 | WORKHUB CLIENT | Cliente Final, Cliente Empresarial | 40% implementado |
| 2 | OX MEASUREMENT APP | Técnico de Medição | 0% — por fazer |
| 3 | OX QUOTATION SYSTEM | Orçamentista | 0% — por fazer |
| 4 | OX MATERIALS HUB | Fornecedor, Gestor de Obra | 0% — por fazer |
| 5 | DELIVERY & LOGISTICS | Entregador, Equipa de Campo | 0% — por fazer |
| 6 | FIELD SERVICE MANAGEMENT | Gestor de Obra, Equipa, Inspetor | 75% implementado |
| 7 | WORKHUB PARTNERS | Parceiros, Profissionais | 50% implementado |
| 8 | OX MANAGEMENT DASHBOARD | Administrador, Financeiro | 35% implementado |

---

## 2. O Que Já Está Implementado

O projeto base `ox-field-services-3` é um **marketplace de field service sofisticado** que serve de fundação sólida para todo o ecossistema WORKHUB. Não começamos do zero.

### Stack Tecnológica Existente

**Backend**
- NestJS 11 + TypeScript + Prisma ORM
- PostgreSQL com 46 modelos de dados
- Redis (filas de processamento assíncrono)
- Stripe Connect (pagamentos + sistema de escrow)
- Firebase Admin SDK (autenticação + notificações push)
- Supabase Storage (ficheiros, imagens, assinaturas digitais)
- OpenAI SDK (IA — já integrado, mas pouco usado)
- Puppeteer (geração de PDFs)
- TesseractJS (OCR para extração de texto de documentos)

**Frontend Web (Admin)**
- Next.js 14 + React 18 + TypeScript
- Tailwind CSS + Framer Motion
- TanStack Query + Supabase JS

**Apps Mobile (Flutter)**
- `ox-app-client` — App do cliente
- `ox-app-worker` — App dos trabalhadores em campo
- `ox-app-inspector` — App do inspetor de qualidade
- Riverpod (state management), GoRouter, Firebase Messaging
- Suporte offline (sqflite), Google Maps, multi-idioma (PT/EN/ES/NL)

### Funcionalidades Já Implementadas

**Infraestrutura Core**
- [x] Autenticação multi-role (cliente, worker, admin, inspetor) via Supabase JWT
- [x] JWT com tokens de acesso (15 min) e refresh (7 dias)
- [x] Sistema de notificações push (Firebase Cloud Messaging) — 22+ tipos de eventos
- [x] Suporte multi-idioma (Português, Inglês, Espanhol, Neerlandês)
- [x] Docker-compose com Nginx, Redis, PostgreSQL
- [x] API RESTful documentada (Swagger/OpenAPI)

**Gestão de Projetos e Fases**
- [x] Ciclo de vida completo: `draft → matched → contract_signed → active_escrow → in_execution → closing → closed`
- [x] Fases de obra com estados: `pending → in_progress → under_review → completed`
- [x] Atribuição de técnicos a fases com papéis (lead_worker, field_worker, supervisor)
- [x] Templates reutilizáveis de projetos e fases
- [x] Gestão de equipas (crews + membros)
- [x] State machine para transições de estado

**Field Service — Operações em Campo**
- [x] Check-in/check-out geolocalizado
- [x] Upload de evidências (fotos/vídeos, incluindo HEIC/HEIF)
- [x] Comparação antes/depois com análise de IA
- [x] Relatório de progresso diário
- [x] Ferramenta de checkout de equipamentos
- [x] Walkthrough guiado por IA

**Controlo de Qualidade**
- [x] App do inspetor (redesenhado — dark/light mode, glassmorphic nav)
- [x] Validação de fases pelo inspetor (aprovação/rejeição com comentários)
- [x] Comentários em evidências
- [x] Captura e validação de assinatura digital

**Pagamentos e Financeiro**
- [x] Stripe Connect — onboarding de workers (contas custom)
- [x] Sistema de escrow (pagamento retido, libertado por fase concluída)
- [x] Geração de faturas com modelos de comissão (pass-through e absorbed)
- [x] Transferências automáticas de pagamento para workers
- [x] Portal público para aprovação de fatura pelo cliente

**Administração**
- [x] Dashboard admin (ox-admin em Next.js)
- [x] Gestão de utilizadores e workers
- [x] Integração CRM HubSpot (webhooks)
- [x] Estatísticas e analytics básicas

---

## 3. O Que Falta Construir

### MÓDULO 1 — WORKHUB CLIENT (60% restante)

**O que falta:**
- Fluxo de solicitação de serviço (seleção de tipo: pintura, cerâmica, hidráulica, etc.)
- Upload de fotos/vídeos no ato de pedido de orçamento
- Agendamento de visita técnica
- Acompanhamento do status da cotação em tempo real
- Visualização e aprovação de orçamento (PDF inline no app)
- Marketplace de materiais acessível pelo app
- Rastreio de entrega de materiais
- Relatório final com fotos antes/depois

**Estimativa:** 5–6 semanas

---

### MÓDULO 2 — OX MEASUREMENT APP (0% → novo app Flutter)

**O que criar:**
- Novo app Flutter dedicado aos técnicos de medição
- Input de medidas manuais (portas, janelas, paredes, pisos, tetos)
- Câmera com anotações e marcações visuais
- Criação de planta simplificada (cômodos + dimensões)
- Geração automática da lista de materiais a partir das medidas
- Sincronização com o backend (módulo Measurements)
- Exportação em PDF e integração com o OX Quotation System
- *(Fase 4)* Suporte a AR/LiDAR para medição automática

**Backend necessário:**
- Módulo `measurements` no NestJS
- Modelos Prisma: `Measurement`, `MeasurementRoom`, `MeasurementItem`
- Ligação automática medição → orçamento

**Estimativa:** 8–10 semanas (app + backend)

---

### MÓDULO 3 — OX QUOTATION SYSTEM (0% → novo módulo backend + frontend)

**O que criar:**
- Módulo `quotations` no NestJS
- Modelos Prisma: `QuotationRequest`, `Quotation`, `QuotationItem`
- Status do orçamento: `requested → measuring → quoting → quoted → approved → rejected → in_execution`
- Editor de orçamento com itens de mão de obra e materiais + margens comerciais
- Geração de PDF profissional (OFFERTE / DEVIS / ORÇAMENTO) com Puppeteer
- Envio automático ao cliente por email
- Bridge automático: orçamento aprovado → cria `Project` com fases no sistema existente
- Páginas no ox-admin para gestão completa de orçamentos

**Estimativa:** 6–8 semanas

---

### MÓDULO 4 — OX MATERIALS HUB (0% → novo frontend web + módulo backend)

**O que criar:**
- Módulo `materials` + `suppliers` no NestJS (catálogo, fornecedores, preços, stock)
- Modelos Prisma: `Material`, `MaterialCategory`, `Supplier`, `SupplierProduct`, `ProjectMaterialList`, `MaterialCart`
- Novo frontend Next.js `ox-materials-hub`:
  - Catálogo navegável por categoria
  - Comparação de preços entre fornecedores
  - Visualização de disponibilidade em stock
  - Carrinho de compras vinculado ao projeto
- Geração automática da lista de compras a partir do orçamento aprovado
- Integração manual inicial com Leroy Merlin, Gamma, Hubo, Brico (fase 1: catálogo manual; fase 4: API automática)

**Estimativa:** 8–10 semanas

---

### MÓDULO 5 — DELIVERY & LOGISTICS (0% → novo módulo)

**O que criar:**
- Módulo `delivery` no NestJS
- Modelos Prisma: `DeliveryOrder`, `DeliveryItem`, `DeliveryTracking`
- Status de entrega: `pending → scheduled → in_transit → delivered → confirmed`
- Foto de confirmação de entrega no local da obra
- Notificação automática à equipa quando os materiais chegarem
- Rastreio básico (atualização manual — fase 1; GPS em tempo real — fase 4)
- Associação da entrega ao projeto e à lista de materiais

**Estimativa:** 4–5 semanas

---

### MÓDULO 6 — FIELD SERVICE MANAGEMENT (25% restante)

**O que falta:**
- Relatório final automático em PDF com fotos antes/depois
- Checklist de obra configurável por tipo de serviço
- Controle de horas e produtividade por técnico
- Integração com módulo de delivery (equipa é notificada quando o material chega)

**Estimativa:** 3–4 semanas

---

### MÓDULO 7 — WORKHUB PARTNERS (50% restante)

**O que falta:**
- Sistema de comissão automatizado (% por projeto ou por fase concluída)
- Ranking de qualidade baseado em avaliações dos clientes
- Portal de oportunidades (profissionais candidatam-se a obras disponíveis)
- Validação de documentos (VCA, seguro de responsabilidade, registos profissionais)
- Histórico consolidado de serviços e pagamentos por parceiro

**Estimativa:** 4–5 semanas

---

### MÓDULO 8 — OX MANAGEMENT DASHBOARD (65% restante)

**O que falta:**
- Dashboard financeiro completo (faturamento, margens, custos, lucro por projeto)
- Visão integrada de compras de materiais e fornecedores
- Controle e rastreio de todas as entregas em curso
- KPIs por equipa e por técnico (horas, projetos, avaliações)
- Exportação para Excel e contabilidade
- Integração futura com software de contabilidade belga (Exactonline, etc.)

**Estimativa:** 4–6 semanas

---

### IA — Funcionalidades Inteligentes (Fase 4)

**O que criar:**
- OpenAI Vision: análise automática de fotos para identificar tipo e extensão do trabalho
- Sugestão de materiais e quantidades estimadas a partir de fotos
- Deteção de erros de medição (comparação entre medição e fotos)
- Checklist de obra gerado automaticamente por IA por tipo de serviço
- Previsão de atrasos baseada em histórico de projetos similares
- Comunicação automatizada com o cliente (emails e mensagens WhatsApp gerados por IA)
- Comparação inteligente de preços de fornecedores

**Estimativa:** 8–12 semanas

---

## 4. Roadmap por Fases

### FASE 1 — MVP de Cotação (≈ 10–11 semanas)
**Objetivo:** Cliente solicita serviço → técnico mede no local → sistema gera orçamento → cliente aprova → obra inicia automaticamente

| Tarefa | Estimativa |
|---|---|
| Módulo `quotations` + `measurements` no backend | 4 semanas |
| Geração de PDF profissional (OFFERTE/DEVIS) | 1 semana |
| Bridge orçamento aprovado → criação de Projeto | 1 semana |
| ox-app-client: fluxo de solicitação de serviço | 3 semanas |
| ox-admin: gestão de orçamentos e medições | 2 semanas |
| **Total Fase 1** | **~11 semanas** |

---

### FASE 2 — Materials Hub (≈ 8–9 semanas)
**Objetivo:** Orçamento aprovado gera lista de materiais → cliente e gestor compram pela plataforma → entrega rastreada até à obra

| Tarefa | Estimativa |
|---|---|
| Módulo `materials` + `suppliers` no backend | 3 semanas |
| Módulo `delivery` no backend | 2 semanas |
| ox-materials-hub frontend (Next.js) | 4 semanas |
| ox-admin: gestão de materiais, fornecedores, entregas | 2 semanas |
| **Total Fase 2** | **~9 semanas** |

---

### FASE 3 — Apps Avançados (≈ 10 semanas)
**Objetivo:** App de medição completo + sistema de comissão + dashboard financeiro

| Tarefa | Estimativa |
|---|---|
| ox-app-measurement (novo Flutter app) | 5 semanas |
| Sistema de comissão WORKHUB PARTNERS | 2 semanas |
| Integração delivery → FSM (notificar equipa) | 1 semana |
| Dashboard financeiro completo no ox-admin | 2 semanas |
| **Total Fase 3** | **~10 semanas** |

---

### FASE 4 — IA + Integrações Externas (≈ 16–20 semanas)
**Objetivo:** Automatizar e escalar o ecossistema com IA e integrações com fornecedores e sistemas externos

| Tarefa | Estimativa |
|---|---|
| OpenAI Vision para análise de fotos | 3 semanas |
| APIs de fornecedores (Leroy Merlin, Gamma, Hubo) | 5–6 semanas |
| Faturação eletrónica (Peppol — Bélgica) | 4 semanas |
| LiDAR/AR no app de medição | 5–6 semanas |
| WhatsApp Business API | 2 semanas |
| Integração software de contabilidade belga | 3 semanas |
| **Total Fase 4** | **~18–20 semanas** |

---

## 5. Resumo de Estimativas

| Módulo | Status Atual | Esforço Restante | Fase |
|---|---|---|---|
| WORKHUB CLIENT | 40% | 5–6 semanas | Fase 1 |
| OX MEASUREMENT APP | 0% | 8–10 semanas | Fases 1 + 3 |
| OX QUOTATION SYSTEM | 0% | 6–8 semanas | Fase 1 |
| OX MATERIALS HUB | 0% | 8–10 semanas | Fase 2 |
| DELIVERY & LOGISTICS | 0% | 4–5 semanas | Fase 2 |
| FIELD SERVICE MGMT | 75% | 3–4 semanas | Fases 1 + 2 |
| WORKHUB PARTNERS | 50% | 4–5 semanas | Fase 3 |
| OX MANAGEMENT DASHBOARD | 35% | 4–6 semanas | Fases 1 + 3 |
| IA & Integrações Externas | 10% | 8–12 semanas | Fase 4 |

### Estimativa Total
| Cenário | Tempo Total |
|---|---|
| Desenvolvimento solo (vibe-coding) | 14–17 meses |
| Equipa de 2 developers | 8–10 meses |
| Equipa de 3–4 developers | 5–7 meses |

---

## 6. Arquitetura do Ecossistema

```
OXHUB MONOREPO
│
├── ox-backend/              ← NestJS API (já existe — ESTENDER)
│   └── src/modules/
│       ├── [27 módulos existentes: projects, phases, payments, workers...]
│       ├── quotations/      ← NOVO: OX Quotation System
│       ├── measurements/    ← NOVO: OX Measurement App backend
│       ├── materials/       ← NOVO: OX Materials Hub
│       ├── suppliers/       ← NOVO: Fornecedores
│       ├── delivery/        ← NOVO: Logistics & Delivery
│       └── billing/         ← FASE 4: Faturação Eletrónica / Peppol
│
├── ox-admin/                ← Next.js (já existe — ESTENDER)
│   └── [+ páginas: quotations, materials, delivery, financials, KPIs]
│
├── ox-app-client/           ← Flutter: WORKHUB CLIENT (evoluir)
├── ox-app-worker/           ← Flutter: Field Teams (já existe)
├── ox-app-inspector/        ← Flutter: Inspectors (já existe)
├── ox-app-measurement/      ← Flutter: NOVO — App de Medição
└── ox-materials-hub/        ← Next.js: NOVO — Marketplace de Materiais
```

---

## 7. Tipos de Utilizadores do Ecossistema

| Perfil | Apps que Utiliza | Status |
|---|---|---|
| Cliente Final | WORKHUB CLIENT (mobile) | App existe — fluxo de cotação em falta |
| Cliente Empresarial | WORKHUB CLIENT + ox-materials-hub | Parcialmente |
| Técnico de Medição | ox-app-measurement | App por criar |
| Orçamentista | ox-admin | Páginas de cotação por criar |
| Gestor de Obra | ox-admin + ox-app-worker | Existe — melhorias pendentes |
| Equipa de Campo | ox-app-worker | 75% pronto |
| Inspetor de Qualidade | ox-app-inspector | 80% pronto |
| Entregador | ox-app-worker (adaptado) ou novo | Por definir |
| Fornecedor | ox-materials-hub (portal) | Por criar |
| Parceiro Comercial | Portal parceiros no ox-admin | 50% pronto |
| Administrador | ox-admin | 35% pronto |
| Financeiro | ox-admin | Dashboard financeiro por criar |

---

## 8. Integrações Necessárias

| Integração | Fase | Complexidade |
|---|---|---|
| Stripe Connect (pagamentos + escrow) | Já existe | — |
| Firebase (auth + notificações) | Já existe | — |
| Supabase Storage | Já existe | — |
| OpenAI API | Já parcialmente | Baixa |
| Puppeteer (geração PDF) | Já existe | Baixa |
| HubSpot CRM | Já existe | — |
| Email (transacional) | Já existe básico | Baixa |
| WhatsApp Business API | Fase 4 | Média |
| Leroy Merlin / Gamma / Hubo APIs | Fase 4 | Alta |
| Peppol (faturação eletrónica Bélgica) | Fase 4 | Alta |
| Software contabilidade belga (Exactonline) | Fase 4 | Alta |
| Google Maps (geolocalização) | Já existe | — |
| LiDAR / ARKit / ARCore | Fase 4 | Muito Alta |

---

## 9. Riscos Técnicos

| Risco | Impacto | Mitigação |
|---|---|---|
| APIs de fornecedores (Leroy Merlin, Gamma) podem não ter APIs públicas | Alto | Fase 1: integração manual; pressionar por parcerias comerciais |
| LiDAR só disponível em dispositivos premium (iPhone Pro) | Médio | Medição manual funciona igualmente bem para MVP |
| Peppol é complexo na Bélgica — requer certificação | Alto | Usar intermediário (ex: Billit, Exactonline, Unifiedpost) |
| Escalabilidade com múltiplos apps e utilizadores | Médio | Arquitetura monorepo + Docker + Nginx já suporta |
| GDPR compliance (dados de clientes na Bélgica) | Alto | Dados em servidores EU; implementar desde o início |
| Manutenção de múltiplos apps Flutter em paralelo | Médio | Partilhar core libs entre apps; considerar monorepo Flutter |
| Tempo de desenvolvimento solo para ecossistema completo | Alto | Priorizar MVP de Fase 1; considerar parceiro técnico |

---

## 10. Próximos Passos Imediatos

1. **Validar este plano** com o sócio e ajustar prioridades de negócio
2. **Definir MVP mínimo** para lançamento no mercado belga (Fase 1 é o candidato)
3. **Iniciar Fase 1:**
   - Adicionar schema `QuotationRequest`, `Quotation`, `Measurement` ao Prisma
   - Criar módulo `quotations` no NestJS
   - Criar módulo `measurements` no NestJS
   - Definir o PDF template para OFFERTE/DEVIS
4. **Planear UX/UI** das novas telas do WORKHUB CLIENT com designer
5. **Avaliar equipa** — desenvolvimento solo ou adicionar developers para acelerar

---

*Documento criado em maio de 2026. Este é um documento de planeamento inicial, sujeito a revisão conforme o projeto evolui e as prioridades de negócio se clarificam. As estimativas de tempo assumem desenvolvimento com contexto já estabelecido no projeto base ox-field-services-3.*
