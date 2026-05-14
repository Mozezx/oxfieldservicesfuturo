# Plano de Execucao de Documentacao (LLM-first, Vibecoder-friendly)

## Objetivo final (em linguagem simples)
Em 2 semanas, deixar o monorepo (`backend + admin + apps + infra`) documentado de um jeito que:
- qualquer pessoa nova entenda o sistema em menos de 1 hora;
- voce consiga propor melhorias com base em impacto real;
- um LLM consiga navegar o projeto sem inventar contexto.

## Regra de ouro (qualidade > volume)
Cada pagina deve responder 3 perguntas:
1. **O que eh isso?**
2. **Quando eu mexo nisso?**
3. **Como valido que funcionou no mundo real?**

Se uma secao nao responde isso, ela nao esta pronta.

## Estrutura-alvo de arquivos
- `[README.md](README.md)` (entrada rapida)
- `[docs/INDEX.md](docs/INDEX.md)` (mapa oficial)
- `[docs/getting-started.md](docs/getting-started.md)` (setup de verdade)
- `[docs/architecture/overview.md](docs/architecture/overview.md)` (visao macro)
- `[docs/architecture/flows.md](docs/architecture/flows.md)` (fluxos criticos)
- `[docs/reference/api.md](docs/reference/api.md)` (contratos + links OpenAPI)
- `[docs/reference/data-model.md](docs/reference/data-model.md)` (entidades e relacoes)
- `[docs/reference/env.md](docs/reference/env.md)` (variaveis por app e impacto)
- `[docs/operations/runbook.md](docs/operations/runbook.md)` (deploy, rollback, incidentes)
- `[docs/adr/0001-template.md](docs/adr/0001-template.md)` (template)
- `[docs/adr/0002-initial-decisions.md](docs/adr/0002-initial-decisions.md)` (decisoes iniciais)
- `[docs/CONTRIBUTING_DOCS.md](docs/CONTRIBUTING_DOCS.md)` (governanca em PR)

## Como executar no modo automatico (premium ou normal)
### Ritual por entrega (curto e repetivel)
1. Gerar/atualizar 1-2 arquivos por vez.
2. Conferir aderencia ao codigo (rotas, comandos, paths, envs reais).
3. Revisao humana rapida (10-15 min).
4. Corrigir antes de seguir para proxima fase.

### Regra obrigatoria de explicacao (o "por que" antes do "como")
Antes de iniciar cada fase, o LLM deve escrever um bloco curto com:
- **Por que esta fase existe agora** (qual risco ela reduz).
- **Qual ganho pratico voce vai sentir** (no dia a dia).
- **O que pode dar errado se pular esta fase**.
- **Como medir que a fase funcionou** (criterio observavel).

Sem esse bloco, a fase nao comeca.

### Regras anti-doc-generica
- Proibido texto abstrato sem exemplo real.
- Toda secao tecnica deve ter pelo menos um caminho concreto de arquivo.
- Toda secao operacional deve ter comando executavel.
- Toda decisao arquitetural importante deve virar ADR.

## Fase 1 (Semana 1) — Fundacao para nao se perder
### Por que esta fase vem primeiro
- Porque sem mapa e onboarding, qualquer melhoria vira tentativa e erro.
- Porque corrige links quebrados e cria uma trilha unica de leitura.
- Porque reduz o tempo para entender o sistema e evita decisoes no escuro.

### Entregas
- `README.md`: mapa do monorepo + links corretos (sem links quebrados).
- `docs/INDEX.md`: trilha de leitura para humano e LLM.
- `docs/getting-started.md`: setup que sobe o ambiente local.
- `docs/architecture/overview.md`: desenho de alto nivel.
- `docs/CONTRIBUTING_DOCS.md`: checklist de PR obrigatorio.

### Definition of Done (Fase 1)
- Uma pessoa nova sobe o stack local seguindo o guia sem ajuda.
- O indice (`docs/INDEX.md`) aponta para tudo que importa.
- Existe checklist de PR para garantir atualizacao de docs.

### O que acontece se pular a Fase 1
- Time perde tempo procurando informacao espalhada.
- Mais risco de mexer no lugar errado.
- LLM tende a gerar respostas inconsistentes por falta de contexto-base.

### Entrega diaria sugerida (vibecoder mode)
- **Dia 1:** arrumar `README.md` e remover links quebrados.
- **Dia 2:** criar `docs/INDEX.md` + trilha de leitura.
- **Dia 3:** criar `docs/getting-started.md` com passos testados.
- **Dia 4:** criar `architecture/overview.md`.
- **Dia 5:** criar `CONTRIBUTING_DOCS.md` e fechar lacunas da semana.

## Fase 2 (Semana 2) — Decisao, contrato e operacao
### Por que esta fase vem depois
- Porque depois da navegacao pronta, agora o foco vira confiabilidade tecnica.
- Porque API, dados, env e operacao sao o minimo para mudar o sistema com seguranca.
- Porque ADR transforma decisoes grandes em conhecimento reutilizavel.

### Entregas
- `docs/reference/api.md`: rotas principais, payloads, erros e link para `docs/openapi.yaml`.
- `docs/reference/data-model.md`: entidades centrais e relacoes (fonte viva: Prisma).
- `docs/reference/env.md`: variaveis por app + impacto de erro.
- `docs/operations/runbook.md`: deploy, rollback, troubleshooting.
- `docs/architecture/flows.md`: fluxos ponta a ponta (negocio e tecnico).
- `docs/adr/*`: template + pelo menos 3 ADRs aceitas.

### Definition of Done (Fase 2)
- API, dados e env estao claros e navegaveis.
- Existe runbook para cenarios de falha mais comuns.
- Pelo menos 3 ADRs de decisoes consolidadas foram registradas.

### O que acontece se pular a Fase 2
- Mudancas em producao ficam mais arriscadas por falta de contrato e runbook.
- Rollback e troubleshooting ficam lentos em incidente.
- Decisoes de arquitetura voltam a virar discussao repetida sem historico.

### Entrega diaria sugerida (vibecoder mode)
- **Dia 6:** `reference/api.md`.
- **Dia 7:** `reference/data-model.md`.
- **Dia 8:** `reference/env.md`.
- **Dia 9:** `operations/runbook.md`.
- **Dia 10:** `architecture/flows.md` + ADRs + revisao final.

## Framework para propor melhorias reais (o seu modo)
Sempre use este formato:
1. **Problema real:** o que esta doendo hoje?
2. **Hipotese:** o que pode melhorar?
3. **Mudanca proposta:** onde mexer e por que.
4. **Risco:** o que pode quebrar.
5. **Metrica:** como medir se melhorou de verdade.
6. **Plano de rollback:** como desfazer com seguranca.

## Template de ADR (versao curta)
Para cada ADR:
- **Contexto:** qual problema recorrente existia?
- **Decisao:** o que foi escolhido?
- **Trade-offs:** o que ganha e o que perde?
- **Consequencias:** impacto tecnico e operacional.
- **Quando revisar:** gatilhos para reavaliar.

## Fluxo de leitura recomendado (LLM e humanos)
```mermaid
flowchart TD
  start[Start] --> index[docs_INDEX]
  index --> readme[README]
  index --> gettingStarted[getting_started]
  index --> architecture[architecture_overview]
  architecture --> flows[architecture_flows]
  flows --> api[reference_api]
  flows --> dataModel[reference_data_model]
  api --> runbook[operations_runbook]
  dataModel --> adr[adr_records]
```

## Governanca obrigatoria (minima e eficaz)
- PR que altera comportamento/API/schema **deve** atualizar docs relacionadas.
- PR sem docs (quando aplicavel) nao esta pronta para merge.
- Cada area tem dono de revisao documental (backend, admin, mobile, infra).
- Checklist de revisao em `docs/CONTRIBUTING_DOCS.md`.

## Riscos de executar mal (e como evitar)
- **Risco:** texto bonito, mas desconectado do codigo.
  - **Mitigacao:** exigir evidencias reais (arquivo, simbolo, comando).
- **Risco:** docs desatualizadas em 1 mes.
  - **Mitigacao:** checklist em PR + donos por area + ADR para mudancas grandes.
- **Risco:** excesso de pagina sem utilidade.
  - **Mitigacao:** pagina curta, foco em decisao e operacao.

## Entregavel final esperado
- Base de docs navegavel e confiavel para humano e LLM.
- Governanca simples para manter as docs vivas.
- Processo claro para voce propor melhorias com impacto no mundo real.

## Prompt padrao para o LLM (explicar antes de executar)
Use este mini-script no inicio de cada fase:

1. "Vou executar a Fase X."
2. "Por que ela vem agora: <3 bullets objetivas>."
3. "Ganho pratico esperado: <2 bullets>."
4. "Risco de pular: <2 bullets>."
5. "Criterio de sucesso: <2 bullets observaveis>."
6. "Agora vou implementar os arquivos da fase."

## Ordem de execucao recomendada (anti "executar tudo")
Objetivo: quando clicar em build, o LLM deve executar em **blocos sequenciais** com checkpoint humano entre eles.

### Regra geral
- Executar **1 bloco por vez**.
- Parar ao fim de cada bloco e pedir confirmacao: **"posso seguir para o proximo bloco?"**
- Nao iniciar bloco seguinte sem essa confirmacao.

### Bloco 1 — Fundacao minima
**Arquivos:**
- `README.md`
- `docs/INDEX.md`
- `docs/getting-started.md`
- `docs/architecture/overview.md`

**Checkpoint obrigatorio (Gate 1):**
- Links principais sem quebra.
- Setup local documentado e reproduzivel.
- Trilha de leitura clara no indice.

### Bloco 2 — Governanca
**Arquivos:**
- `docs/CONTRIBUTING_DOCS.md`

**Checkpoint obrigatorio (Gate 2):**
- Checklist de PR criado.
- Regra de atualizacao de docs em mudancas de API/schema/comportamento.
- Donos por area definidos (backend/admin/mobile/infra).

### Bloco 3 — Referencia tecnica
**Arquivos:**
- `docs/reference/api.md`
- `docs/reference/data-model.md`
- `docs/reference/env.md`

**Checkpoint obrigatorio (Gate 3):**
- API referencia `docs/openapi.yaml`.
- Modelo de dados referencia Prisma como fonte viva.
- Env por app com impacto de configuracao incorreta.

### Bloco 4 — Operacao
**Arquivos:**
- `docs/operations/runbook.md`

**Checkpoint obrigatorio (Gate 4):**
- Deploy passo a passo.
- Rollback claro.
- Troubleshooting dos 3 incidentes mais provaveis.

### Bloco 5 — Arquitetura e decisoes
**Arquivos:**
- `docs/architecture/flows.md`
- `docs/adr/0001-template.md`
- `docs/adr/0002-initial-decisions.md` (ou 3 ADRs separados)

**Checkpoint obrigatorio (Gate 5):**
- Fluxos ponta a ponta explicados.
- Minimo de 3 ADRs aceitas com trade-offs.
- Cada ADR com contexto, decisao, consequencias e gatilho de revisao.

### Comportamento esperado do LLM ao clicar em build
1. Ler este plano.
2. Executar apenas o **Bloco 1**.
3. Mostrar resumo curto + arquivos alterados.
4. Perguntar confirmacao para seguir.
5. Repetir ciclo para os blocos 2, 3, 4 e 5.

Se tentar executar tudo de uma vez, considerar como erro de processo e reiniciar pelo Bloco 1.
