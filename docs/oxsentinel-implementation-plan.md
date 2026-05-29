# OxSentinel — Plano de Implementação Completo
**Sistema de IA Interna para Monitoramento, Auto-Diagnóstico e Evolução do OxFieldServices**

> Versão: 1.1 | Data: 2026-05-18 | Status: Planejamento

---

## Visão Geral

OxSentinel é uma camada de inteligência artificial que vive **ao lado** da infraestrutura do OxFieldServices como um serviço independente. Ela observa, aprende, sugere e — com autorização do desenvolvedor — age. Se o Sentinel cair, os usuários do sistema não percebem. Se o sistema principal tiver problemas, o Sentinel detecta e propõe soluções.

### Capacidades Alvo

| Capacidade | Descrição |
|---|---|
| **Observabilidade** | Coleta estruturada de logs, métricas e eventos |
| **Diagnóstico** | Detecta erros, gargalos e anomalias automaticamente |
| **Sugestões** | Propõe melhorias de código, queries, arquitetura |
| **Detecção de Microserviços** | Identifica módulos que devem ser extraídos |
| **Auto-Cura** | Propõe fixes com diff — você aprova, ele aplica |
| **Memória** | Aprende com histórico de erros, decisões e padrões |

---

## Separação de Serviços

Esta é a decisão arquitetural central do OxSentinel: ele **não vive dentro do ox-backend**. Vive ao lado, como um serviço separado que se comunica via Supabase.

### O que fica em cada serviço

| Componente | Serviço | Motivo |
|---|---|---|
| Interceptor de erros (fire-and-forget) | `ox-backend` | Precisa interceptar requests em tempo real |
| Coletor de métricas (fire-and-forget) | `ox-backend` | Precisa medir latência por request |
| Motor de análise IA | `ox-sentinel` | Calls lentas à Claude API não afetam usuários |
| Memória RAG + embeddings | `ox-sentinel` | Processamento pesado isolado |
| Executor de ações | `ox-sentinel` | Acesso ao filesystem e git isolado |
| API do Authorization Gate | `ox-sentinel` | Endpoints próprios, porta própria |
| Interface Flutter | `ox-app-admin` | Tela dedicada que chama a API do Sentinel |

### Princípio de Comunicação

```
ox-backend                          Supabase                    ox-sentinel
    │                                   │                            │
    │  INSERT ox_sentinel_events         │                            │
    │  (fire-and-forget, não bloqueia)   │                            │
    ├──────────────────────────────────►│                            │
    │                                   │  Realtime subscription     │
    │                                   │◄───────────────────────────┤
    │                                   │  (ox-sentinel lê e processa)│
    │                                   │                            │
    │                                   │  INSERT ox_sentinel_actions │
    │                                   │◄───────────────────────────┤
    │                                   │                            │
                                        │  ox-app-admin lê actions   │
                          ox-app-admin ─┤  e chama ox-sentinel API   │
                                        │  para aprovar/rejeitar     │
```

**Regra de ouro:** `ox-backend` só **escreve** na tabela `ox_sentinel_events`. Nunca lê, nunca processa, nunca espera resposta.

---

## Stack de Tecnologias

```
┌─────────────────────────────────────────────────────────────┐
│  ox-backend (produção — sem IA)                              │
│    SentinelProbeModule   NestJS interceptor ultraleve        │
│    Dependência adicionada: apenas @supabase/supabase-js      │
└─────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────┐
│  ox-sentinel (serviço separado)                              │
│    Runtime         NestJS                                    │
│    IA Principal    Claude Sonnet 4.6 (análise, fixes)        │
│    IA Simples      Claude Haiku 4.5 (triagem, classificação) │
│    IA Crítica      Claude Opus 4.7 (arquitetura, on-demand)  │
│    Embeddings      Voyage-3 (via Anthropic)                  │
│    Memória         Supabase pgvector                         │
│    Agendamento     @nestjs/schedule                          │
│    Porta           3001 (separada do backend: 3000)          │
└─────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────┐
│  ox-app-admin (Flutter — interface de autorização)           │
│    Tela Sentinel   chama API do ox-sentinel (porta 3001)     │
│    Push Notifications  recebe alertas do Sentinel            │
└─────────────────────────────────────────────────────────────┘
```

---

## Arquitetura do Sistema

```
┌──────────────────────────────┐     ┌──────────────────────────────────┐
│        ox-backend            │     │          ox-sentinel              │
│        (porta 3000)          │     │          (porta 3001)             │
│                              │     │                                   │
│  ┌─────────────────────┐     │     │  ┌─────────────────────────────┐ │
│  │  SentinelProbeModule │     │     │  │  EventListenerService        │ │
│  │  ─────────────────  │     │     │  │  (Supabase Realtime)         │ │
│  │  ErrorInterceptor    │     │     │  └────────────┬────────────────┘ │
│  │  MetricsInterceptor  │     │     │               ↓                  │
│  │  (fire-and-forget)   │     │     │  ┌─────────────────────────────┐ │
│  └──────────┬──────────┘     │     │  │  ModelRouterService          │ │
│             │                │     │  │  Haiku / Sonnet / Opus       │ │
└─────────────┼────────────────┘     │  └────────────┬────────────────┘ │
              │ INSERT event          │               ↓                  │
              ▼                       │  ┌─────────────────────────────┐ │
┌─────────────────────────┐          │  │  RAGMemoryService            │ │
│        Supabase          │          │  │  pgvector + Voyage-3         │ │
│                          │          │  └────────────┬────────────────┘ │
│  ox_sentinel_events      │◄─────────┤               ↓                  │
│  ox_sentinel_actions     │          │  ┌─────────────────────────────┐ │
│  ox_sentinel_memory      ├─────────►│  │  ActionExecutorService       │ │
│  (pgvector)              │          │  │  (aplica fixes aprovados)    │ │
└─────────────────────────┘          │  └─────────────────────────────┘ │
              ▲                       └──────────────────┬───────────────┘
              │                                          │ API REST
              │                              ┌───────────▼──────────────┐
              └──────────────────────────────│      ox-app-admin         │
                    lê actions/events         │  Tela OxSentinel (Flutter)│
                    chama /approve /reject    │  Push Notifications       │
                                             └──────────────────────────┘
```

---

## Estrutura de Pastas

```
ox-field-services-3/
│
├── ox-backend/                          (produção — alteração mínima)
│   └── src/
│       └── sentinel-probe/              ← NOVO: módulo ultraleve
│           ├── sentinel-probe.module.ts
│           ├── sentinel-probe.service.ts
│           └── interceptors/
│               ├── error.interceptor.ts
│               └── metrics.interceptor.ts
│
├── ox-sentinel/                         ← NOVO: serviço completo
│   ├── src/
│   │   ├── main.ts
│   │   ├── app.module.ts
│   │   ├── event-listener/             ← lê ox_sentinel_events via Realtime
│   │   ├── ai-engine/                  ← Claude API + model router
│   │   ├── rag/                        ← pgvector + embeddings
│   │   ├── executor/                   ← aplica fixes aprovados
│   │   ├── scheduler/                  ← relatórios e análises periódicas
│   │   └── api/                        ← endpoints para ox-app-admin
│   ├── Dockerfile
│   └── package.json
│
├── ox-app-admin/
│   └── lib/features/sentinel/          ← NOVO: tela de autorização
│
└── docker-compose.yml                   ← adicionar ox-sentinel como serviço
```

---

## Fases de Implementação

---

### FASE 0 — Pré-requisitos e Infraestrutura Base
**Duração:** 1 semana | **Complexidade:** Baixa

#### Objetivos
- Criar as tabelas no Supabase
- Criar o projeto `ox-sentinel/` com NestJS
- Adicionar o `SentinelProbeModule` no `ox-backend` (só o esqueleto, sem lógica ainda)
- Configurar o Docker Compose

#### 0.1 — Tabelas no Supabase

```sql
CREATE EXTENSION IF NOT EXISTS vector;

CREATE TABLE ox_sentinel_events (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  type TEXT NOT NULL,        -- 'error' | 'metric' | 'anomaly'
  source TEXT NOT NULL,      -- ex: 'POST /jobs', 'JobsService'
  payload JSONB NOT NULL,
  embedding vector(1536),
  severity TEXT DEFAULT 'info', -- 'info' | 'warning' | 'critical'
  resolved BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE ox_sentinel_actions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  event_id UUID REFERENCES ox_sentinel_events(id),
  title TEXT NOT NULL,
  description TEXT NOT NULL,
  diff TEXT,
  status TEXT DEFAULT 'pending', -- 'pending' | 'approved' | 'rejected' | 'applied' | 'failed'
  model_used TEXT,
  confidence FLOAT,
  reject_reason TEXT,
  approved_at TIMESTAMPTZ,
  applied_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE ox_sentinel_memory (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  category TEXT NOT NULL, -- 'error_pattern' | 'architecture' | 'decision' | 'feedback' | 'codebase'
  title TEXT NOT NULL,
  content TEXT NOT NULL,
  embedding vector(1536),
  relevance_score FLOAT DEFAULT 1.0,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX ON ox_sentinel_events USING ivfflat (embedding vector_cosine_ops);
CREATE INDEX ON ox_sentinel_memory USING ivfflat (embedding vector_cosine_ops);
```

#### 0.2 — Variáveis de Ambiente

```env
# .env (raiz do projeto — compartilhado via docker-compose)

# ox-backend usa apenas estas duas do sentinel:
SENTINEL_ENABLED=true
SUPABASE_URL=https://xxx.supabase.co        # já existe
SUPABASE_SERVICE_KEY=eyJ...                  # já existe

# ox-sentinel usa todas:
ANTHROPIC_API_KEY=sk-ant-...
SENTINEL_PORT=3001
SENTINEL_REPORT_SCHEDULE="0 8 * * 1"
SENTINEL_ERROR_THRESHOLD=5
SENTINEL_CODEBASE_PATH=/app/ox-backend/src  # montado via volume no Docker
```

#### 0.3 — Docker Compose

```yaml
# docker-compose.yml — adicionar ao existente

services:
  ox-sentinel:
    build: ./ox-sentinel
    ports:
      - "3001:3001"
    env_file: .env
    volumes:
      - ./ox-backend/src:/app/ox-backend/src:ro   # leitura do código para RAG
    depends_on:
      - ox-backend
    restart: unless-stopped
    profiles:
      - sentinel    # sobe apenas quando explicitamente pedido
                    # docker compose --profile sentinel up
```

> Durante desenvolvimento local, rode `docker compose up ox-backend` normalmente. O Sentinel é opcional com `--profile sentinel`.

#### 0.4 — Estrutura inicial do ox-sentinel

```bash
cd ox-field-services-3
npx @nestjs/cli new ox-sentinel --package-manager npm
```

Módulos iniciais a criar (esqueleto vazio):
```
ox-sentinel/src/
  event-listener/
  ai-engine/
  rag/
  executor/
  scheduler/
  api/
```

#### 0.5 — SentinelProbeModule no ox-backend (esqueleto)

```typescript
// ox-backend/src/sentinel-probe/sentinel-probe.module.ts
@Module({
  providers: [SentinelProbeService],
  exports: [SentinelProbeService],
})
export class SentinelProbeModule {}
```

```typescript
// ox-backend/src/sentinel-probe/sentinel-probe.service.ts
@Injectable()
export class SentinelProbeService {
  constructor(private supabase: SupabaseService) {}

  async emit(event: SentinelEvent): Promise<void> {
    if (!process.env.SENTINEL_ENABLED) return;

    // fire-and-forget: não usa await, não bloqueia o request
    this.supabase.client
      .from('ox_sentinel_events')
      .insert(event)
      .then()
      .catch(() => {}); // falha silenciosa — sentinel nunca pode derrubar produção
  }
}
```

**Critério de conclusão:** tabelas criadas no Supabase, `ox-sentinel/` inicializado com NestJS, `SentinelProbeModule` adicionado ao `ox-backend`, docker-compose atualizado

---

### FASE 1 — Coleta de Dados (ox-backend → Supabase)
**Duração:** 2 semanas | **Complexidade:** Baixa-Média

#### Objetivos
- Interceptar erros e métricas no `ox-backend` e gravar no Supabase
- Todo o código é no `ox-backend` e é ultraleve (fire-and-forget)
- `ox-sentinel` ainda não faz nada nesta fase

#### 1.1 — Interceptor Global de Erros (ox-backend)

```typescript
// ox-backend/src/sentinel-probe/interceptors/error.interceptor.ts
@Injectable()
export class SentinelErrorInterceptor implements NestInterceptor {
  constructor(private probe: SentinelProbeService) {}

  intercept(context: ExecutionContext, next: CallHandler): Observable<any> {
    const req = context.switchToHttp().getRequest();

    return next.handle().pipe(
      catchError((err) => {
        // fire-and-forget — não bloqueia o response de erro
        this.probe.emit({
          type: 'error',
          source: `${req.method} ${req.route?.path}`,
          severity: 'critical',
          payload: {
            message: err.message,
            stack: err.stack,
            statusCode: err.status ?? 500,
          },
        });
        throw err; // re-lança o erro normalmente
      }),
    );
  }
}
```

#### 1.2 — Interceptor de Métricas (ox-backend)

```typescript
// ox-backend/src/sentinel-probe/interceptors/metrics.interceptor.ts
@Injectable()
export class SentinelMetricsInterceptor implements NestInterceptor {
  constructor(private probe: SentinelProbeService) {}

  intercept(context: ExecutionContext, next: CallHandler): Observable<any> {
    const req = context.switchToHttp().getRequest();
    const start = Date.now();

    return next.handle().pipe(
      tap((response) => {
        const duration = Date.now() - start;

        // só grava se demorou mais de 500ms — reduz volume de dados
        if (duration > 500) {
          this.probe.emit({
            type: 'metric',
            source: `${req.method} ${req.route?.path}`,
            severity: duration > 2000 ? 'warning' : 'info',
            payload: { duration, statusCode: 200 },
          });
        }
      }),
    );
  }
}
```

#### 1.3 — Registrar no AppModule (ox-backend)

```typescript
// ox-backend/src/app.module.ts
@Module({
  imports: [SentinelProbeModule, ...],
  providers: [
    { provide: APP_INTERCEPTOR, useClass: SentinelErrorInterceptor },
    { provide: APP_INTERCEPTOR, useClass: SentinelMetricsInterceptor },
  ],
})
export class AppModule {}
```

#### 1.4 — EventListenerService (ox-sentinel) — só escuta, ainda não processa

```typescript
// ox-sentinel/src/event-listener/event-listener.service.ts
@Injectable()
export class EventListenerService implements OnModuleInit {
  constructor(private supabase: SupabaseService) {}

  onModuleInit() {
    this.supabase.client
      .channel('sentinel-events')
      .on('postgres_changes', {
        event: 'INSERT',
        schema: 'public',
        table: 'ox_sentinel_events',
      }, (payload) => {
        console.log('[OxSentinel] Evento recebido:', payload.new.type, payload.new.source);
        // Fase 2: aqui vai chamar o AIEngine
      })
      .subscribe();
  }
}
```

**Critério de conclusão:** erros e métricas lentas aparecendo na tabela `ox_sentinel_events` no Supabase sem nenhum impacto de performance no backend

---

### FASE 2 — Motor de Análise com IA (ox-sentinel)
**Duração:** 3 semanas | **Complexidade:** Alta

#### Objetivos
- `ox-sentinel` começa a processar eventos reais
- Roteador de modelos Haiku/Sonnet/Opus
- Análise de erros com proposta de fix
- Relatório semanal automático

#### 2.1 — ModelRouterService (ox-sentinel)

```typescript
// ox-sentinel/src/ai-engine/model-router.service.ts
@Injectable()
export class ModelRouterService {
  route(task: SentinelTaskType): ModelConfig {
    const configs: Record<SentinelTaskType, ModelConfig> = {
      log_triage:             { model: 'claude-haiku-4-5-20251001', maxTokens: 512 },
      metric_classification:  { model: 'claude-haiku-4-5-20251001', maxTokens: 512 },
      error_analysis:         { model: 'claude-sonnet-4-6',         maxTokens: 4096 },
      fix_proposal:           { model: 'claude-sonnet-4-6',         maxTokens: 4096 },
      weekly_report:          { model: 'claude-sonnet-4-6',         maxTokens: 8192 },
      architecture_decision:  { model: 'claude-opus-4-7',           maxTokens: 8192 },
      microservice_extraction:{ model: 'claude-opus-4-7',           maxTokens: 8192 },
    };
    return configs[task];
  }
}
```

#### 2.2 — Fluxo de Análise de Erros (ox-sentinel)

Quando chega evento `type = 'error'` e `severity = 'critical'`:

```
EventListenerService recebe evento
  ↓
AIEngineService.analyzeError(event)
  ↓
1. RAGMemoryService.getContext(event.payload.message)  ← Fase 3
2. Lê arquivo relacionado ao stack trace via volume montado
3. Monta prompt com: stack trace + código + contexto RAG
4. Chama Claude Sonnet via ModelRouter
5. Parseia resposta JSON: { cause, fix_description, diff, confidence, files_affected }
6. INSERT em ox_sentinel_actions (status = 'pending')
7. Envia push notification para o admin
```

Prompt base:
```typescript
const prompt = `
Você é o OxSentinel, analista sênior do sistema OxFieldServices (NestJS + Supabase).

ERRO CAPTURADO EM PRODUÇÃO:
Endpoint: ${event.source}
Mensagem: ${event.payload.message}
Stack trace:
${event.payload.stack}

CÓDIGO DO ARQUIVO RELEVANTE:
${fileContent}

ERROS SIMILARES RESOLVIDOS ANTERIORMENTE (contexto):
${ragContext}

Analise a causa raiz e proponha um fix preciso. Responda APENAS com JSON válido:
{
  "cause": "explicação objetiva da causa raiz",
  "fix_description": "o que mudar e por quê",
  "diff": "diff unificado exato (--- a/path\\n+++ b/path\\n...)",
  "confidence": 0.85,
  "files_affected": ["ox-backend/src/jobs/jobs.service.ts"]
}
`;
```

#### 2.3 — Relatório Semanal (ox-sentinel)

```typescript
// ox-sentinel/src/scheduler/weekly-report.scheduler.ts
@Cron('0 8 * * 1') // toda segunda às 8h
async generateWeeklyReport() {
  const summary = await this.supabase
    .from('ox_sentinel_events')
    .select('*')
    .gte('created_at', subDays(new Date(), 7).toISOString());

  const report = await this.aiEngine.analyze({
    type: 'weekly_report',
    payload: {
      totalErrors: summary.data.filter(e => e.type === 'error').length,
      slowEndpoints: this.extractSlowEndpoints(summary.data),
      topErrors: this.extractTopErrors(summary.data),
      actionsApplied: await this.getAppliedActionsCount(),
    },
  });

  await this.notifyAdmin(report);
}
```

#### 2.4 — Detector de Candidatos a Microserviço (ox-sentinel)

Análise mensal pelo Claude Opus sobre os últimos 30 dias de métricas:

Critérios avaliados:
- Módulo com >30% das queries totais
- Crescimento >50% nas últimas 4 semanas
- Latência própria acima da média do sistema
- Schema com poucas foreign keys externas (isolável)

Saída: relatório com justificativa técnica + estimativa de esforço de extração

**Critério de conclusão:** 3 erros reais analisados com fix proposto, 1 relatório semanal gerado

---

### FASE 3 — Memória RAG (ox-sentinel)
**Duração:** 2 semanas | **Complexidade:** Média-Alta

#### Objetivos
- `ox-sentinel` acumula contexto sobre o sistema ao longo do tempo
- Cada análise nova aproveita o conhecimento de erros passados

#### 3.1 — Indexação do Codebase (ox-sentinel)

Usa o volume montado `/app/ox-backend/src` (read-only):

```typescript
// ox-sentinel/src/rag/codebase-indexer.service.ts
@Injectable()
export class CodebaseIndexerService {
  async indexAll() {
    const files = await glob('/app/ox-backend/src/**/*.ts');

    for (const file of files) {
      const content = await fs.readFile(file, 'utf-8');
      const chunks = this.chunkCode(content, { size: 500, overlap: 50 });

      for (const chunk of chunks) {
        const embedding = await this.embeddings.embed(chunk);
        await this.supabase.from('ox_sentinel_memory').upsert({
          category: 'codebase',
          title: file.replace('/app/ox-backend/src/', ''),
          content: chunk,
          embedding,
        }, { onConflict: 'title,content' });
      }
    }
  }
}
```

Roda na inicialização do `ox-sentinel` e incrementalmente a cada deploy.

#### 3.2 — Indexação de Erros Resolvidos

Quando uma ação vai para `status = 'applied'`:

```typescript
await this.memory.store({
  category: 'error_pattern',
  title: `Fix: ${action.title}`,
  content: `
    Endpoint: ${event.source}
    Erro: ${event.payload.message}
    Causa raiz: ${action.cause}
    Solução aplicada: ${action.fix_description}
    Confiança: ${action.confidence}
    Resultado: sucesso
  `,
});
```

#### 3.3 — Retrieval Contextual

```typescript
// ox-sentinel/src/rag/rag-memory.service.ts
async getContext(query: string, limit = 5): Promise<string> {
  const queryEmbedding = await this.embeddings.embed(query);

  const { data } = await this.supabase.rpc('match_sentinel_memory', {
    query_embedding: queryEmbedding,
    match_threshold: 0.75,
    match_count: limit,
  });

  return data?.map(m => m.content).join('\n\n---\n\n') ?? 'Sem contexto anterior relevante.';
}
```

```sql
CREATE OR REPLACE FUNCTION match_sentinel_memory(
  query_embedding vector(1536),
  match_threshold float,
  match_count int
)
RETURNS TABLE (id uuid, content text, similarity float)
AS $$
  SELECT id, content, 1 - (embedding <=> query_embedding) AS similarity
  FROM ox_sentinel_memory
  WHERE 1 - (embedding <=> query_embedding) > match_threshold
  ORDER BY similarity DESC
  LIMIT match_count;
$$ LANGUAGE sql;
```

#### 3.4 — Alimentação Manual via API

```
POST /sentinel/memory
{
  "category": "decision",
  "title": "Migração de uploads para Supabase Storage",
  "content": "Decidido em Mai/2026: uploads migrados de filesystem local para Supabase Storage para eliminar dependência de volume Docker em produção."
}
```

**Critério de conclusão:** codebase indexado, 10+ memórias de erros armazenadas, RAG retornando contexto relevante em >70% dos casos

---

### FASE 4 — Authorization Gate (ox-app-admin + ox-sentinel API)
**Duração:** 3 semanas | **Complexidade:** Média

#### Objetivos
- `ox-app-admin` ganha tela dedicada para ver e autorizar ações do Sentinel
- `ox-sentinel` expõe API REST própria para o app admin consumir
- Push notification avisa quando há ações pendentes

#### 4.1 — API REST do ox-sentinel

```typescript
// ox-sentinel/src/api/sentinel.controller.ts
@Controller('sentinel')
export class SentinelController {
  @Get('health')
  getHealth() { ... }

  @Get('events')
  getEvents(@Query() query: EventsQueryDto) { ... }

  @Get('actions')
  getActions(@Query('status') status: string) { ... }

  @Get('actions/:id')
  getAction(@Param('id') id: string) { ... }

  @Post('actions/:id/approve')
  approveAction(@Param('id') id: string) { ... }

  @Post('actions/:id/reject')
  rejectAction(@Param('id') id: string, @Body() body: RejectDto) { ... }

  @Get('report/weekly')
  getWeeklyReport() { ... }

  @Post('memory')
  addMemory(@Body() body: AddMemoryDto) { ... }
}
```

> `ox-app-admin` chama `http://ox-sentinel:3001/sentinel/...` em produção (mesma rede Docker).

#### 4.2 — Tela OxSentinel no ox-app-admin (Flutter)

Nova aba "Sentinel" no AdminShell:

```
SentinelDashboardScreen
  ├── Cards: erros hoje | ações pendentes | saúde geral
  ├── Lista: últimos 10 eventos críticos
  └── Botão: "Ver relatório semanal"

SentinelActionsScreen
  ├── Tabs: Pendentes | Aprovadas | Rejeitadas | Aplicadas
  ├── ActionCard:
  │     ├── Título + severidade + confiança (%)
  │     ├── Descrição da causa raiz
  │     ├── Botão "Ver diff" → DiffViewerScreen
  │     ├── Botão "Aprovar" (verde)
  │     └── Botão "Rejeitar" → dialog com campo de motivo
  └── Pull-to-refresh

DiffViewerScreen
  ├── Lista de arquivos afetados
  ├── Visualização do diff (fonte monoespaçada, colorida)
  └── Botões Aprovar / Rejeitar na bottom bar
```

#### 4.3 — Sistema de Notificações Push

Prioridades:

```typescript
// ox-sentinel/src/api/notifications.service.ts

// Erro crítico com fix proposto → push imediato
await this.push.send({
  title: 'OxSentinel: Erro Crítico',
  body: `Fix proposto para ${event.source} — confiança ${confidence}%`,
  data: { screen: 'sentinel_actions', actionId: action.id },
});

// Anomalia detectada → push em até 30min (batched)
// Relatório semanal → push às 8h toda segunda
```

**Critério de conclusão:** conseguir ver, aprovar e rejeitar ações pelo app admin, notificação push chegando corretamente

---

### FASE 5 — Executor de Ações (ox-sentinel)
**Duração:** 3 semanas | **Complexidade:** Alta

#### Objetivos
- Quando aprovada uma ação, `ox-sentinel` a executa de forma segura
- Rollback automático se testes falharem após aplicação
- Monitoramento pós-aplicação por 30 minutos

#### 5.1 — Executor Seguro (ox-sentinel)

```typescript
// ox-sentinel/src/executor/action-executor.service.ts
async executeAction(actionId: string): Promise<void> {
  const action = await this.getAction(actionId);

  // 1. Validação: diff válido? arquivos existem no volume?
  await this.validator.validate(action);

  // 2. Snapshot git antes de aplicar
  const snapshotCommit = await this.git.getCurrentCommit();

  try {
    // 3. Aplicar diff no volume montado (ox-backend/src)
    await this.patcher.apply(action.diff, '/app/ox-backend/src');

    // 4. Rodar testes no ox-backend via exec
    const testResult = await this.testRunner.run(action.files_affected);

    if (!testResult.passed) {
      await this.patcher.revert(snapshotCommit);
      await this.updateAction(actionId, {
        status: 'failed',
        reject_reason: `Testes falharam: ${testResult.summary}`,
      });
      await this.notifyAdmin(`Fix revertido: testes falharam após aplicação`);
      return;
    }

    // 5. Marcar como aplicado + indexar no RAG
    await this.updateAction(actionId, { status: 'applied', applied_at: new Date() });
    await this.memory.storeSuccessfulFix(action);
    await this.startPostApplicationMonitoring(action);

  } catch (err) {
    await this.patcher.revert(snapshotCommit);
    throw err;
  }
}
```

#### 5.2 — Tipos de Ação Suportados

| Tipo | Executor | Requer Aprovação | Rollback |
|---|---|---|---|
| `code_fix` | Aplica diff no volume | Sim | Automático (git revert) |
| `migration_suggestion` | Gera arquivo `.sql` para revisão | Sim | Você descarta o arquivo |
| `config_update` | Atualiza `.env` via API | Sim | Manual |
| `index_suggestion` | Gera script SQL para revisão | Sim | Você descarta o arquivo |
| `dependency_update` | Atualiza `package.json` (patch only) | Sim | `git revert` |

> Migrações e deploys **nunca executam automaticamente** — geram arquivo para revisão manual.

#### 5.3 — Monitoramento Pós-Aplicação

```typescript
async startPostApplicationMonitoring(action: SentinelAction) {
  const monitorUntil = addMinutes(new Date(), 30);

  const interval = setInterval(async () => {
    if (new Date() > monitorUntil) {
      clearInterval(interval);
      await this.notifyAdmin(`Fix confirmado estável: ${action.title}`);
      return;
    }

    const reoccurred = await this.checkErrorReoccurrence(action.event_id);
    if (reoccurred) {
      clearInterval(interval);
      await this.notifyAdmin(`ALERTA: Erro recorreu após fix. Considere reverter.`, 'critical');
    }
  }, 60_000); // checa a cada 1 minuto
}
```

**Critério de conclusão:** primeiro fix aplicado automaticamente, monitorado e confirmado estável

---

### FASE 6 — Loop de Aprendizado Contínuo
**Duração:** Contínua (começa na Fase 5)

#### Objetivos
- OxSentinel fica progressivamente mais preciso ao longo do tempo
- Cada aprovação e rejeição melhora as análises futuras

#### 6.1 — Feedback Loop

Toda rejeição alimenta a memória RAG:

```typescript
async onActionRejected(actionId: string, reason: string) {
  const action = await this.getAction(actionId);
  await this.memory.store({
    category: 'feedback',
    title: `Abordagem rejeitada: ${action.title}`,
    content: `
      Problema: ${action.description}
      Abordagem proposta: ${action.fix_description}
      Motivo da rejeição: ${reason}
      Aprendizado: evitar esta abordagem para casos similares em ${action.source}
    `,
  });
}
```

#### 6.2 — Score de Confiança Evolutivo

```
confidence_final = confidence_modelo × (aprovações_históricas / total_avaliadas)
```

Ações com `confidence_final < 0.6` são exibidas com aviso "baixa confiança" na interface Flutter.

#### 6.3 — Análise de Efetividade (a cada 30 ações)

Claude Sonnet analisa o histórico e sugere ajustes nos prompts:
- Taxa de aprovação por tipo de tarefa
- Motivos de rejeição mais frequentes
- Padrões de erro que a IA não está detectando bem

#### 6.4 — Relatório Mensal de Evolução

Gerado pelo Claude Opus, contendo:
- Erros detectados vs. resolvidos automaticamente
- Tendências de crescimento por módulo
- Recomendação arquitetural do mês
- Custo total de tokens do mês

---

## Cronograma Resumido

```
Semana 1        Fase 0: Supabase + ox-sentinel criado + SentinelProbeModule no backend
Semanas 2-3     Fase 1: Interceptores no backend + EventListener no sentinel (só escuta)
Semanas 4-6     Fase 2: Motor de análise IA no sentinel (análise de erros + relatório)
Semanas 7-8     Fase 3: Memória RAG (indexação + retrieval)
Semanas 9-11    Fase 4: API do sentinel + tela Flutter + notificações push
Semanas 12-14   Fase 5: Executor de ações seguro com rollback
Semana 15+      Fase 6: Loop de aprendizado (contínuo)
```

---

## Estimativa de Custos Mensais (Estado Final)

| Componente | Uso Estimado | Custo/mês |
|---|---|---|
| Claude Haiku 4.5 (triagem contínua) | ~5M tokens | ~$4 |
| Claude Sonnet 4.6 (análises, fixes, relatórios) | ~1M tokens | ~$15 |
| Claude Opus 4.7 (decisões arquiteturais) | ~100K tokens | ~$1.50 |
| Voyage-3 embeddings | ~2M tokens | ~$0.12 |
| Supabase pgvector | Incluído no plano existente | $0 |
| **Total** | | **~$20–25/mês** |

---

## Riscos e Mitigações

| Risco | Probabilidade | Mitigação |
|---|---|---|
| IA propor fix incorreto | Média | Authorization gate obrigatório + testes antes de aplicar |
| Sentinel afetar performance do backend | Baixa | Fire-and-forget garante zero bloqueio |
| Custo de tokens fora de controle | Baixa | Budget diário no painel Anthropic + alertas |
| Falso positivo em anomalia | Alta no início | Ajuste de limiares nas primeiras 4 semanas |
| Contexto RAG desatualizado | Média | Re-indexação incremental a cada deploy |
| Executor aplicar mudança errada | Baixa | Snapshot git + rollback automático + testes obrigatórios |
| Volume Docker dessincronizado | Baixa | Volume read-only montado — sentinel nunca escreve no código direto |

---

## Critérios de Sucesso por Fase

- [ ] **Fase 0**: Tabelas criadas, `ox-sentinel` inicializado, docker-compose com profile `sentinel`
- [ ] **Fase 1**: 7 dias de eventos gravados no Supabase sem impacto no backend
- [ ] **Fase 2**: 3 erros reais analisados com fix proposto, 1 relatório semanal gerado
- [ ] **Fase 3**: RAG retornando contexto relevante em >70% dos casos
- [ ] **Fase 4**: Aprovação/rejeição funcionando no app admin via API do sentinel
- [ ] **Fase 5**: Primeiro fix aplicado + monitorado + estável por 30 minutos
- [ ] **Fase 6**: Taxa de aprovação das sugestões >60% após 30 dias

---

## Próximo Passo Imediato

**Fase 0 — Tarefa 0.1**: Rodar a migration SQL no Supabase Dashboard.
**Fase 0 — Tarefa 0.4**: `npx @nestjs/cli new ox-sentinel` na raiz do projeto.

Tempo estimado: 2-3 horas de desenvolvimento.
