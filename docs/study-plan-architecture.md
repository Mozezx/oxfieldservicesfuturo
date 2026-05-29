# Plano de Estudo — Arquitetura & Decisão Técnica
**Perfil:** Founder técnico, vibecoder, solo dev construindo SaaS complexo
**Objetivo:** Tomar decisões arquiteturais cada vez mais fundamentadas
**Horizonte:** 12 meses | ~1h/dia em dias úteis

> Este plano não é sobre aprender frameworks. É sobre desenvolver julgamento.
> A IA vai escrever código cada vez melhor. O que ela não substitui é saber *o que* pedir e *por quê*.

---

## Estrutura do plano

```
Fase 1 (Meses 1–3)   Fundações — entender por que sistemas falham
Fase 2 (Meses 4–6)   Padrões — repertório de soluções com tradeoffs
Fase 3 (Meses 7–9)   Aplicado — conectar teoria ao seu próprio sistema
Fase 4 (Meses 10–12) Consolidação — julgar, documentar, ensinar
```

Hábitos que rodam o ano inteiro (paralelos às fases):
- **ADR semanal** — documentar cada decisão arquitetural grande
- **Post-mortem bisemanal** — 15 min, 2x por semana
- **Pergunta de arquitetura** — a cada código gerado pela IA que você não entende completamente

---

## FASE 1 — Fundações (Meses 1–3)

**Meta:** Entender por que dados, consistência e escala são os problemas reais de todo sistema.

---

### Livro principal: Designing Data-Intensive Applications (DDIA)
**Martin Kleppmann** | 1 capítulo por semana | ~13 semanas

Este é o livro. Não pule. Não leia no modo tutorial — leia pensando no seu sistema.

#### Roteiro de leitura com perguntas para o seu contexto

**Semana 1 — Cap. 1: Reliable, Scalable, Maintainable**
- O que significa "confiável" para o ox-backend em produção?
- Qual parte do OXHUB tem mais risco de se tornar não-escalável primeiro?
- *Conectar:* o OxSentinel que você projetou resolve qual dos três pilares?

**Semana 2 — Cap. 2: Data Models and Query Languages**
- Por que Supabase (PostgreSQL relacional) e não MongoDB para o marketplace?
- O schema do `Order` com `OrderItem` que você modelou — como se comporta com 100k pedidos?
- *Conectar:* quando o `ox_sentinel_memory` com pgvector é a escolha certa vs. um banco dedicado de vetores?

**Semana 3 — Cap. 3: Storage and Retrieval**
- O que é um índice, de verdade? Por que o MASTER_PLAN exige `@@index` em todo campo filtrado?
- Por que `ivfflat` no pgvector é uma escolha com tradeoff, não uma solução perfeita?
- *Conectar:* o `ox_sentinel_events` vai crescer muito — quando ele vira um problema?

**Semana 4 — Cap. 4: Encoding and Evolution**
- O que acontece com pedidos antigos quando você muda o schema do `Order`?
- Por que `specs Json?` no `Material` é uma decisão com consequências?
- *Conectar:* como o OxSentinel lida com eventos antigos quando você mudar o formato do `payload`?

**Semana 5 — Cap. 5: Replication**
- O Supabase tem replicação. O que isso garante e o que não garante?
- O que é "eventual consistency" e onde ela pode machucar o seu marketplace?
- *Conectar:* quando o ox-sentinel lê `ox_sentinel_events` via Realtime, ele pode perder eventos?

**Semana 6 — Cap. 6: Partitioning**
- Quando o catálogo de materiais crescer para 1M de produtos, como você filtraria?
- O que é sharding e quando ele passa a ser necessário?
- *Conectar:* qual módulo do OXHUB tem mais chance de precisar de particionamento primeiro?

**Semana 7 — Cap. 7: Transactions**
- No checkout do marketplace: cliente paga → estoque diminui → pedido criado. O que acontece se uma dessas etapas falha no meio?
- O que é ACID e o Supabase garante isso para você?
- *Conectar:* o `commissionAmt` calculado no `Order` — como garantir que o valor nunca fica inconsistente?

**Semana 8 — Cap. 8: Trouble in Distributed Systems**
- O ox-backend e o ox-sentinel se comunicam via Supabase. Quais falhas são possíveis?
- O que é "network partition" e como seu sistema se comporta se o Supabase ficar fora por 5 minutos?
- *Conectar:* o fire-and-forget do SentinelProbeService — o que você perde se o Supabase estiver lento?

**Semana 9 — Cap. 9: Consistency and Consensus**
- Quando dois usuários adicionam o último item em estoque ao carrinho ao mesmo tempo, o que acontece?
- O que é "linearizability" e quando você realmente precisa dela?
- *Conectar:* o `stock` do `Material` precisa de lock otimista ou pessimista?

**Semana 10 — Cap. 10: Batch Processing**
- O relatório semanal do OxSentinel é batch processing. Quais são os riscos?
- Quando batch se torna stream? Quando stream se torna batch?
- *Conectar:* a indexação do codebase para RAG (Fase 3 do OxSentinel) é batch — como torná-la incremental?

**Semana 11 — Cap. 11: Stream Processing**
- O Supabase Realtime é stream. O que ele garante e o que ele não garante?
- O que é "at-least-once delivery" vs "exactly-once" e por que importa para o OxSentinel?
- *Conectar:* se o ox-sentinel reiniciar no meio de um evento, o que acontece?

**Semana 12 — Cap. 12: The Future of Data Systems**
- Quais partes do OXHUB você acha que vão se tornar microserviços primeiro?
- O que é "unbundling the database" e como o Supabase faz exatamente isso?
- *Conectar:* em qual fase do MASTER_PLAN você acha que vai sentir os limites do Supabase?

**Semana 13 — Revisão**
- Voltar nas 3 perguntas que você não soube responder
- Escrever um ADR baseado em algo que o livro mudou na sua cabeça

---

### Hábito 1: Post-mortems (começa na semana 1, para sempre)

**Frequência:** 2x por semana, 15 minutos cada
**Fonte principal:** [github.com/danluu/post-mortems](https://github.com/danluu/post-mortems)
**Fontes extras:** Stripe Blog, Shopify Engineering, HackerNews ("postmortem" ou "what went wrong")

**Como ler um post-mortem:**
Não leia como história. Leia como diagnóstico:
1. O que falhou? (o sintoma)
2. Por que falhou? (a causa raiz)
3. Como descobriram? (observabilidade — ou falta dela)
4. O que mudaram? (a decisão arquitetural)
5. **Isso poderia acontecer no OXHUB?** (a pergunta que importa)

**Registro:** uma linha no seu diário de aprendizado por post-mortem lido.

---

### Hábito 2: ADR por decisão grande (começa agora)

Criar pasta `docs/adr/` no projeto. Template:

```markdown
# ADR-XXX: [título da decisão]
**Data:** YYYY-MM-DD | **Status:** Aceita / Substituída por ADR-YYY

## Contexto
O que estava acontecendo que forçou esta decisão?

## Decisão
O que foi decidido.

## Tradeoffs aceitos
(+) benefícios
(-) custos e riscos

## Alternativas descartadas e por quê

## Consequências esperadas
```

**Próximos ADRs a escrever (baseado no que já foi decidido):**
- ADR-001: ox-sentinel como serviço separado
- ADR-002: Supabase pgvector para memória RAG em vez de Pinecone/Weaviate
- ADR-003: Stripe Connect Express para split de pagamento
- ADR-004: NestJS + Prisma para o backend (vs. outras opções)

---

## FASE 2 — Padrões (Meses 4–6)

**Meta:** Construir repertório de soluções conhecidas para problemas recorrentes.

---

### Livro: System Design Interview — Vol. 1 e 2
**Alex Xu** | Leitura casual, 2 capítulos por semana

Não é sobre entrevista. É um catálogo de problemas arquiteturais reais com tradeoffs explicados. Cada capítulo é um tipo de sistema que você provavelmente vai construir algum dia.

**Capítulos mais relevantes para o seu stack:**

| Capítulo | Relevância para OXHUB |
|---|---|
| Rate Limiter | ox-sentinel + APIs públicas do marketplace |
| Consistent Hashing | quando o marketplace escalar e precisar de cache distribuído |
| Key-Value Store | sessões, carrinho, cache de catálogo |
| URL Shortener | tracking de links em notificações/email |
| Notification System | você já tem — entender os tradeoffs do que construiu |
| News Feed System | feed de pedidos/atualizações para o cliente |
| Search System | busca de produtos no marketplace |
| Design YouTube | upload de vídeos (você já tem isso!) — entender o que fez |
| Design Google Drive | documentos, fotos, storage — relevante para Supabase Storage |
| Design a Payment System | checkout + Stripe Connect — exatamente sua Fase 1 |

**Forma de ler:** antes de ler o capítulo, tente responder "como eu faria isso?" por 10 minutos. Depois leia e compare.

---

### Leitura técnica: Engineering Blogs (mensal)
1 artigo por semana de uma dessas fontes:

- **stripe.com/blog/engineering** — especialmente sobre pagamentos, idempotência, webhooks
- **shopify.engineering** — especialmente sobre escala de marketplace e multi-tenant
- **netflixtechblog.com** — especialmente sobre resiliência e microserviços
- **martinfowler.com** — especialmente sobre padrões de integração e arquitetura

**Como selecionar:** procure artigos sobre problemas que você está enfrentando *agora* no OXHUB. Não leia aleatoriamente — leia com propósito.

---

### Exercício mensal: "Por que meu stack faz isso?"

Uma vez por mês, escolher uma ferramenta do seu stack e ir fundo no "por quê":

**Mês 4:** Por que o PostgreSQL usa MVCC para controle de concorrência?
→ Leia: documentação interna do PostgreSQL sobre MVCC (1h)
→ Impacto: entender por que `SELECT FOR UPDATE` existe e quando usar

**Mês 5:** Por que o Stripe usa idempotency keys?
→ Leia: artigo "Idempotency" no Stripe Docs + o post-mortem da AWS SQS
→ Impacto: proteger o checkout do marketplace contra double-charge

**Mês 6:** Por que o NestJS usa Dependency Injection?
→ Leia: Martin Fowler — "Inversion of Control Containers and the DI pattern"
→ Impacto: entender quando o DI ajuda vs. quando vira burocracia

---

## FASE 3 — Aplicado (Meses 7–9)

**Meta:** Conectar teoria ao OXHUB e OxSentinel ativamente. Sair do "aprendi" para o "aplico".

---

### Projeto prático: Auditoria arquitetural do OXHUB

Ao entrar na Fase 2 do MASTER_PLAN (WORKHUB Core), fazer uma auditoria com as seguintes perguntas:

**Consistência**
- Quais operações precisam ser atômicas e estão sendo?
- Onde há risco de inconsistência de dados no marketplace atual?

**Escalabilidade**
- Qual endpoint vai ser o primeiro a sofrer com volume?
- Quais queries do Prisma ainda não têm índice adequado?

**Operabilidade**
- Se o sistema cair às 3h, o OxSentinel consegue me acordar com contexto suficiente para agir?
- Quais partes do sistema são uma "caixa preta" mesmo para mim?

**Resultado:** um documento `docs/architectural-audit-phase2.md` com os achados e as decisões tomadas.

---

### Livro opcional (se quiser ir fundo em microserviços):
**Building Microservices** — Sam Newman
Ler apenas quando o OxSentinel começar a sugerir extrações reais. Não antes — o livro faz mais sentido quando você sente o problema na pele.

---

### Hábito 3: Pergunta de arquitetura (começa agora, para sempre)

Toda vez que a IA gerar código que você não entende completamente, antes de aceitar, perguntar:

```
Por que você escolheu [padrão X] e não [alternativa Y]?
Quais são os tradeoffs desta abordagem?
Em que condições esta solução vai começar a ser um problema?
```

Isso transforma cada sessão de vibecoding em uma aula particular de arquitetura contextualizada no seu projeto.

---

## FASE 4 — Consolidação (Meses 10–12)

**Meta:** Solidificar o julgamento. Saber quando *não* usar uma tecnologia é o sinal de maturidade.

---

### Exercício: Revisitar os ADRs

Voltar em cada ADR escrito ao longo do ano e responder:
- A decisão se mostrou correta?
- O que eu não sabia quando decidi que sei agora?
- O que mudaria?

Este exercício fecha o loop de aprendizado. A diferença entre um desenvolvedor que cresce e um que estagma é a capacidade de revisar as próprias decisões sem ego.

---

### Exercício: Escrever sobre uma decisão difícil

Escolher uma decisão arquitetural que você tomou no OXHUB e escrever um artigo (mesmo que só para você) explicando:
- O contexto
- As alternativas consideradas
- A decisão e os tradeoffs
- O resultado real

Escrever para ensinar é o teste mais honesto de entendimento.

---

### Reflexão anual

Ao fim dos 12 meses, responder:
1. Qual foi a decisão arquitetural mais difícil que tomei?
2. Qual decisão eu tomaria diferente sabendo o que sei agora?
3. Onde o OXHUB está mais frágil hoje?
4. O OxSentinel já me salvou de algum problema? O que ele não conseguiu detectar?

---

## Resumo executivo — o que fazer a cada semana

```
Segunda      Ler 1 capítulo do DDIA ou System Design Interview (45 min)
             Escrever as perguntas de conexão com o seu sistema (15 min)

Quarta       Ler 1 post-mortem (15 min)
             Anotar: "isso poderia acontecer no OXHUB?" (5 min)

Sexta        Ler 1 artigo técnico de engineering blog (20 min)
             Se tomou uma decisão grande na semana → escrever ADR (20 min)

Mensal       Exercício "por que meu stack faz isso?" (1h)
             Revisar ADRs do mês (30 min)
```

**Total:** ~3h/semana. Não é muito. É o suficiente se for consistente.

---

## O que NÃO fazer

- Não seguir trilha da Alura como caminho principal — use taticamente
- Não colecionar certificados — nenhum deles prova julgamento arquitetural
- Não aprender um framework novo por mês — você já tem stack suficiente
- Não pular o DDIA porque "parece teórico demais" — é o mais prático que existe
- Não esperar terminar o plano para aplicar — cada capítulo do DDIA gera uma decisão melhor esta semana

---

## Recursos centrais

| Recurso | Tipo | Onde |
|---|---|---|
| Designing Data-Intensive Applications | Livro | Comprar físico ou O'Reilly online |
| System Design Interview Vol. 1 e 2 | Livro | Amazon |
| github.com/danluu/post-mortems | Lista | GitHub (gratuito) |
| stripe.com/blog/engineering | Blog | Gratuito |
| shopify.engineering | Blog | Gratuito |
| martinfowler.com | Blog | Gratuito |
| highscalability.com | Blog | Gratuito |

---

*Plano criado em: 2026-05-18*
*Revisitar em: 2026-08-18 (3 meses) para ajustar conforme progresso*
