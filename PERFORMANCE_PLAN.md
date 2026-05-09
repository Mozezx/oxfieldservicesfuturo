# Plano de Performance — OX Field Services

**Data:** 2026-05-08  
**Objetivo:** Redução drástica do tempo de resposta em todas as interfaces (admin Next.js, apps Flutter, backend NestJS), envios mais rápidos e atualizações em tempo real.

---

## Diagnóstico Atual

| Camada | Problema Principal |
|--------|--------------------|
| **Admin (Next.js)** | Navegação no sidebar recarrega dados, `staleTime` de 30s faz spinner toda vez que volta à tela, sem prefetch de rotas |
| **Backend (NestJS)** | Zero cache de aplicação — toda requisição bate no banco; `take=100/500` em listas sem paginação real |
| **Flutter Worker** | Mídias carregam da origem (Firebase Storage) sem CDN; cache SQLite tem TTL mas não pre-aquece na abertura |
| **Flutter Client** | Sem cache offline — toda navegação dispara request |
| **Infra** | Sem compressão HTTP explícita, sem CDN, imagens servidas diretamente do Firebase |

---

## Fase 1 — Quick Wins (1–2 dias, impacto imediato)

### 1.1 React Query — staleTime e prefetch no Admin

**Arquivo:** `ox-admin/components/providers/QueryProvider.tsx`

- Aumentar `staleTime` de `30_000` para `5 * 60_000` (5 min).
- Adicionar `gcTime: 30 * 60_000` (30 min) para manter dados na memória ao navegar.
- Ativar `refetchOnWindowFocus: false` globalmente — evita o spinner ao alt+tab.

```ts
// QueryProvider.tsx
defaultOptions: {
  queries: {
    staleTime: 5 * 60_000,
    gcTime: 30 * 60_000,
    refetchOnWindowFocus: false,
    retry: 1,
  },
}
```

**Impacto:** Navegação no sidebar fica instantânea — dados em cache são exibidos imediatamente sem spinner.

---

### 1.2 Compressão HTTP no Backend

**Arquivo:** `ox-backend/src/main.ts`

Adicionar `compression` do Express (já disponível via NestJS):

```ts
import * as compression from 'compression';
app.use(compression());
```

**Impacto:** Payloads JSON ~60–70% menores. Listagens de projetos/workers ficam muito mais rápidas em conexões móveis.

---

### 1.3 Cache de Queries Frequentes com Redis (Backend)

**Arquivos:** `ox-backend/src/modules/projects/projects.service.ts`, demais services

Criar decorator/helper de cache Redis usando a instância Bull já existente:

```ts
// lib/cache.service.ts
async cacheGet<T>(key: string, ttlSec: number, fn: () => Promise<T>): Promise<T> {
  const cached = await this.redis.get(key);
  if (cached) return JSON.parse(cached);
  const data = await fn();
  await this.redis.setex(key, ttlSec, JSON.stringify(data));
  return data;
}
```

Queries a cachear (TTL sugerido):
- `GET /projects?status=...` → 60s
- `GET /workers` (lista para pickers) → 120s
- `GET /invoices?status=pending` → 30s
- `GET /notifications/:userId` → 15s

Invalidar no cache ao executar mutations (create/update/delete) nos respectivos services.

**Impacto:** Listas de projetos e workers voltam em <50ms após o primeiro load.

---

### 1.4 Flutter — Pre-aquecer Cache na Inicialização

**Arquivo:** `ox-app-worker/lib/core/cache/cached_remote.dart`

Na inicialização do app (após auth), disparar em paralelo as queries mais usadas:

```dart
// app_startup.dart
Future<void> prefetchCriticalData() async {
  await Future.wait([
    cachedRemote('assignments/mine', fetchAssignments, ttl: 300),
    cachedRemote('projects/active', fetchActiveProjects, ttl: 300),
    cachedRemote('profile', fetchProfile, ttl: 600),
  ]);
}
```

**Impacto:** Quando o usuário abre a primeira tela, os dados já estão no SQLite local.

---

## Fase 2 — Tempo Real e UI Otimista (3–5 dias)

### 2.1 Optimistic Updates no Admin

**Arquivos:** `ox-admin/lib/queries/*.ts` (mutations)

Para ações comuns (mudar status, atribuir worker, criar nota), aplicar update otimista antes da resposta do servidor:

```ts
// Exemplo: mutation de status de projeto
useMutation({
  mutationFn: (data) => api.patch(`/projects/${id}/status`, data),
  onMutate: async (newStatus) => {
    await queryClient.cancelQueries({ queryKey: ['project', id] });
    const previous = queryClient.getQueryData(['project', id]);
    queryClient.setQueryData(['project', id], (old) => ({
      ...old,
      status: newStatus,
    }));
    return { previous };
  },
  onError: (_, __, ctx) => {
    queryClient.setQueryData(['project', id], ctx.previous);
  },
  onSettled: () => {
    queryClient.invalidateQueries({ queryKey: ['project', id] });
  },
})
```

**Impacto:** Clique em botão de ação — UI muda instantaneamente sem esperar resposta HTTP.

---

### 2.2 Prefetch de Rotas no Sidebar

**Arquivo:** `ox-admin/components/layout/Sidebar.tsx` (ou equivalente)

Usar `queryClient.prefetchQuery` no `onMouseEnter` dos links do sidebar:

```ts
<Link
  href="/dashboard/projects"
  onMouseEnter={() =>
    queryClient.prefetchQuery({
      queryKey: ['projects'],
      queryFn: () => api.get('/projects'),
      staleTime: 60_000,
    })
  }
>
```

**Impacto:** Quando o usuário clica no sidebar, os dados já chegaram durante o hover (200–300ms antes).

---

### 2.3 Realtime Granular — Invalidação por Recurso

**Arquivo:** `ox-app-worker/lib/core/realtime/realtime_sync_listener.dart`  
**Arquivo:** `ox-backend/src/modules/notifications/notifications.service.ts`

Atualmente o broadcast invalida por "scope" genérico. Adicionar campo `resourceId` ao payload:

```ts
// Backend — ao salvar evidence/comment/status change
supabase.channel(`app-sync-${userId}`).send({
  type: 'broadcast',
  event: 'invalidate',
  payload: { scope: 'project', resourceId: projectId },
});
```

No Flutter/Admin, invalidar apenas a query do recurso específico em vez de recarregar tudo:

```dart
// Flutter
if (event.scope == 'project') {
  ref.invalidate(projectProvider(event.resourceId));
}
```

**Impacto:** Update em um projeto não força reload de toda a lista — apenas aquele card atualiza.

---

### 2.4 Supabase Realtime Direto no Admin (sem polling)

**Arquivo:** `ox-admin/lib/queries/*.ts`

Para dados críticos (status de projeto, comentários), usar Supabase Realtime subscriptions direto no cliente admin além do broadcast do backend:

```ts
// useProject.ts
useEffect(() => {
  const channel = supabase
    .channel(`project-${id}`)
    .on('postgres_changes', {
      event: 'UPDATE',
      schema: 'public',
      table: 'projects',
      filter: `id=eq.${id}`,
    }, (payload) => {
      queryClient.setQueryData(['project', id], (old) => ({
        ...old,
        ...payload.new,
      }));
    })
    .subscribe();
  return () => supabase.removeChannel(channel);
}, [id]);
```

**Impacto:** Mudanças feitas por um usuário aparecem instantaneamente para todos os outros sem refresh.

**Implementação:** `useAdminProjectPostgresRealtime` + subscrição em `useProject` (`ox-admin/lib/realtime/`). No Supabase, publicar Realtime para as tabelas `Project` e `ProjectPhase` (schema `public`), caso contrário o canal não emite eventos.

---

## Fase 3 — Mídia e Storage (3–4 dias)

### 3.1 CDN para Firebase Storage

**Arquivo:** `ox-backend/src/modules/projects/project-evidence.service.ts`

Firebase Storage suporta CDN nativo. Garantir que as URLs geradas usem o domínio CDN do Firebase (`firebasestorage.googleapis.com` com token de acesso) e adicionar cache-control:

```ts
// Ao fazer upload
await bucket.file(path).save(buffer, {
  metadata: {
    contentType: mimetype,
    cacheControl: 'public, max-age=31536000', // 1 ano para mídias imutáveis
  },
});
```

Para thumbnails: implementar geração de thumbnail via Cloud Function ou job Bull no upload.

**Impacto:** Mídias carregam do edge CDN mais próximo do usuário. Sem CDN = latência de São Paulo até servidor Firebase US.

---

### 3.2 Flutter — Upgrade do `cached_network_image`

**Arquivo:** `ox-app-worker/pubspec.yaml`, `ox-app-client/pubspec.yaml`

Garantir uso de `cached_network_image` com `maxHeightDiskCache` e `maxWidthDiskCache`:

```dart
CachedNetworkImage(
  imageUrl: evidence.url,
  maxHeightDiskCache: 800,
  maxWidthDiskCache: 800,
  placeholder: (_, __) => ShimmerBox(),
  fadeInDuration: Duration(milliseconds: 150),
)
```

Para vídeos, fazer download em background logo após o projeto ser carregado (não esperar o usuário clicar no play).

**Impacto:** Fotos de evidências aparecem instantaneamente nas visitas seguintes (cache local).

**Implementação:** Widget `OxCachedNetworkImage` em `ox-app-worker/lib/core/widgets/ox_cached_network_image.dart` e espelho em `ox-app-client` — `maxHeightDiskCache` / `maxWidthDiskCache` 800, `OxShimmerBox` como placeholder, `fadeInDuration` 150ms; avatars e galerias migrados.

---

### 3.3 Upload Multipart com Progress e Retry

**Arquivo:** `ox-app-worker/lib/core/api/api_client.dart`

Usar Dio com `FormData` e progress callback para uploads de mídia; ativar retry automático:

```dart
final options = Options(
  sendTimeout: Duration(seconds: 60),
  receiveTimeout: Duration(seconds: 60),
);

await dio.post(
  '/evidences',
  data: formData,
  options: options,
  onSendProgress: (sent, total) => progress.value = sent / total,
);
```

Adicionar `dio_retry` ou retry manual com backoff exponencial para uploads em conexão ruim.

**Impacto:** Uploads não travam nem perdem progresso em conexão instável de campo.

**Implementação:** `postMultipartWithRetries` em `ox-app-worker/lib/core/api/multipart_upload.dart` — `sendTimeout`/`receiveTimeout` 60s, até 3 tentativas, backoff 2s / 4s / 8s em falhas retriáveis (rede, 5xx, 429). Usado em uploads de evidência (fase e projeto), documentos do projeto e na sincronização offline (`evidence_sync`). `onSendProgress` preservado nos fluxos interativos.

---

## Fase 4 — Backend Profundo (5–7 dias)

### 4.1 Paginação Real (Cursor-Based)

**Arquivo:** `ox-backend/src/modules/projects/projects.controller.ts`

Substituir `take=100` por paginação cursor-based:

```ts
// Controller
@Get()
async findAll(@Query('cursor') cursor?: string, @Query('take') take = 20) {
  return this.service.findAll({ cursor, take: +take });
}

// Service
async findAll({ cursor, take }) {
  return prisma.project.findMany({
    take,
    skip: cursor ? 1 : 0,
    cursor: cursor ? { id: cursor } : undefined,
    orderBy: { createdAt: 'desc' },
  });
}
```

**Impacto:** Primeira carga de listagens cai de 300ms+ para <80ms com conjuntos grandes de dados.

---

### 4.2 Índices no Banco (Prisma)

**Arquivo:** `ox-backend/prisma/schema.prisma`

Adicionar índices nas colunas mais consultadas:

```prisma
model Project {
  @@index([status, organizationId])
  @@index([createdAt])
  @@index([clientId])
}

model Assignment {
  @@index([workerId, status])
  @@index([projectId])
}

model Evidence {
  @@index([projectId, createdAt])
}
```

Rodar `prisma migrate dev` para aplicar.

**Impacto:** Queries de listagem com filtros de status/organização ficam 5–20x mais rápidas.

---

### 4.3 Connection Pooling com PgBouncer

**Arquivo:** `docker-compose.yml` (ou `.env` do backend)

Supabase oferece connection pooling via a URL `?pgbouncer=true`:

```
DATABASE_URL="postgresql://...?pgbouncer=true&connection_limit=10"
DIRECT_URL="postgresql://..." # para migrations Prisma
```

No `schema.prisma`:
```prisma
datasource db {
  url      = env("DATABASE_URL")
  directUrl = env("DIRECT_URL")
}
```

**Impacto:** Elimina timeouts de "too many connections" em picos de uso; queries iniciam mais rápido.

---

### 4.4 Respostas Parciais (Select Fields)

**Arquivo:** `ox-backend/src/modules/projects/projects.service.ts`

Para listas, retornar apenas campos necessários para o card (não o objeto completo):

```ts
// Listagem de projetos — apenas campos do card
select: {
  id: true,
  title: true,
  status: true,
  clientId: true,
  createdAt: true,
  client: { select: { name: true } },
  // NÃO incluir: evidences, comments, phases, etc.
}
```

Objeto completo apenas em `GET /projects/:id`.

**Impacto:** Payload de lista de projetos cai de ~50KB para ~5KB.

**Implementação:** `GET /projects` usa `select` explícito (fases só com campos de resumo); `GET /invoices` (lista admin) sem nested `items` — linhas carregam em `GET /invoices/:id`.

---

## Fase 5 — Infraestrutura (2–3 dias)

### 5.1 HTTP/2 + Gzip no Nginx

**Arquivo:** (criar) `nginx/nginx.conf`

```nginx
server {
  listen 443 ssl http2;

  gzip on;
  gzip_types application/json text/plain application/javascript;
  gzip_min_length 1024;

  # Cache estático
  location ~* \.(js|css|png|jpg|svg|woff2)$ {
    expires 1y;
    add_header Cache-Control "public, immutable";
  }

  # API com compressão
  location /api/ {
    proxy_pass http://ox-backend:3000;
    proxy_http_version 1.1;
  }
}
```

**Impacto:** HTTP/2 multiplexing elimina bottleneck de múltiplas requisições paralelas; gzip reduz transferência.

---

### 5.2 Next.js — Otimização de Bundle

**Arquivo:** `ox-admin/next.config.js`

```js
module.exports = {
  experimental: {
    optimizePackageImports: ['@radix-ui/react-*', 'lucide-react', 'recharts'],
  },
  images: {
    domains: ['firebasestorage.googleapis.com'],
    formats: ['image/avif', 'image/webp'],
  },
}
```

Substituir `<img>` por `<Image>` do Next.js nos componentes admin (especialmente galleries e avatares).

**Impacto:** Bundle JS menor, carregamento inicial do admin mais rápido; imagens em WebP/AVIF.

---

### 5.3 Keep-Alive e Timeout do Axios/Dio

**Arquivo:** `ox-admin/lib/api.ts`

```ts
import http from 'http';
import https from 'https';

const api = axios.create({
  baseURL: process.env.NEXT_PUBLIC_API_URL,
  httpAgent: new http.Agent({ keepAlive: true }),
  httpsAgent: new https.Agent({ keepAlive: true }),
  timeout: 15_000,
});
```

**Impacto:** Elimina overhead de TCP handshake em cada requisição — requisições sequenciais ficam ~30–50ms mais rápidas.

**Implementação:** `ox-admin/lib/api.ts` — agentes `keepAlive` apenas quando `typeof window === 'undefined'` (SSR/server); no browser o stack HTTP do cliente não usa estes agentes.

---

## Resumo por Prioridade

| # | Ação | Esforço | Impacto | Interface |
|---|------|---------|---------|-----------|
| 1 | `staleTime` + `gcTime` no QueryProvider | 15min | Alta | Admin |
| 2 | `compression` no NestJS | 5min | Alta | Admin + Apps |
| 3 | Cache Redis nos services | 1 dia | Muito Alta | Todas |
| 4 | Optimistic updates nas mutations | 1 dia | Muito Alta | Admin |
| 5 | Prefetch no hover do sidebar | 2h | Alta | Admin |
| 6 | Pre-aquecer cache Flutter na init | 2h | Alta | Apps |
| 7 | CDN cache-control no Firebase Storage | 3h | Muito Alta | Apps |
| 8 | Realtime granular por resourceId | 1 dia | Alta | Todas |
| 9 | Paginação cursor-based | 1 dia | Alta | Admin + Backend |
| 10 | Índices Prisma | 3h | Muito Alta | Backend |
| 11 | PgBouncer / connection pooling | 2h | Alta | Backend |
| 12 | Supabase Realtime direto no Admin | 1 dia | Alta | Admin |
| 13 | Upload multipart + retry Flutter | 1 dia | Média | Apps |
| 14 | HTTP/2 + gzip Nginx | 3h | Alta | Todas |
| 15 | Next.js Image + bundle otimization | 1 dia | Média | Admin |

---

## Resultado Esperado

| Métrica | Antes | Depois |
|---------|-------|--------|
| Navegação no sidebar (dados em cache) | 800ms–2s | <50ms (instantâneo) |
| Clique em ação (mudar status, etc.) | 600ms–1.5s | <100ms (otimista) |
| Listagem de projetos (1ª carga) | 500ms–1.2s | <150ms |
| Listagem de projetos (navegação) | 500ms–1.2s | <30ms (cache) |
| Carregamento de mídia no Flutter | 2–8s | <400ms (CDN + local cache) |
| Update em tempo real | 5–30s (polling) | <500ms (realtime) |
| Upload de evidência (foto) | timeout em campo | retry automático, progress bar |

---

## Ordem de Execução Recomendada

```
Semana 1:
  [x] 1.1 QueryProvider staleTime/gcTime
  [x] 1.2 compression no NestJS
  [x] 1.3 Cache Redis services
  [x] 1.4 Prefetch Flutter na init

Semana 2:
  [x] 2.1 Optimistic updates mutations
  [x] 2.2 Prefetch hover sidebar
  [x] 2.3 Realtime granular resourceId
  [x] 3.1 CDN cache-control Firebase

Semana 3 (Flutter — mídia):
  [x] 3.2 OxCachedNetworkImage + shimmer (worker + client)
  [x] 3.3 Multipart upload retry + timeouts 60s (worker)

Semana 3:
  [x] 4.1 Paginação cursor-based
  [x] 4.2 Índices Prisma
  [x] 4.3 PgBouncer
  [x] 4.4 Select parcial em listagens (projects + invoices admin)
  [x] 5.1 HTTP/2 Nginx
  [x] 5.2 Next.js Image optimization
  [x] 5.3 Axios keep-alive (Node/SSR)

Extras:
  [x] 2.4 Supabase postgres_changes no admin (detalhe de projeto)
```

---

## Guia de deploy (produção)

Este guia resume o necessário para colocar **ox-backend**, **ox-admin** e variáveis partilhadas em produção **depois** das otimizações deste plano. Detalhe de keys: `ox-backend/.env.example`, `ox-admin/.env.example`.

### 1. Pré-requisitos

- **PostgreSQL** acessível (ex.: Supabase).
- **Redis** ativo e estável — o backend usa **Bull (filas)** e **cache de aplicação**; sem `REDIS_URL` válido o arranque pode falhar ou filas não funcionam.
- **Node.js** alinhado ao `package.json` de cada pacote para build CI/CD.

### 2. Base de dados (Prisma)

1. Em CI/CD ou passo de release, usar **`prisma migrate deploy`** (nunca `migrate dev` em produção).
2. **`DATABASE_URL`**: conexão via **pooler** quando aplicável, com `?pgbouncer=true` e limite de ligações (ex.: `connection_limit=10`). Ver `ox-backend/.env.example`.
3. **`DIRECT_URL`**: URL **direta** ao Postgres (porta típica 5432), **sem** pooler — obrigatória para `migrate deploy` e `db:generate` locais de release.
4. Garantir que **todas** as migrações do repositório (incl. índices de performance) foram aplicadas **antes** de servir tráfego novo.

### 3. Backend (`ox-backend`)

- Build: `npm run build` → artefacto `dist/`.
- Start: `npm run start:prod` (ou `node dist/main` conforme o teu process manager).
- Variáveis críticas (não exaustivo): `DATABASE_URL`, `DIRECT_URL`, `REDIS_URL`, `JWT_SECRET`, `SUPABASE_URL`, `SUPABASE_SERVICE_KEY` (ou alias suportado), segredos Stripe/Firebase conforme features em uso.
- **CORS**: definir `CORS_ALLOWED_ORIGINS` se o admin/app não couber nos defaults do código (localhost, LAN, ngrok, domínios OX).
- Após deploy: verificar logs de arranque (API a escutar, sem erro de Redis/Prisma).

### 4. Admin (`ox-admin`)

- Build: `npm run build` (Next.js; `output: 'standalone'` no `next.config.mjs` permite imagem Docker mínima).
- **`NEXT_PUBLIC_API_URL`**: URL pública da API (HTTPS em produção).
- **`NEXT_PUBLIC_SUPABASE_URL`** / chaves Supabase usadas no cliente, conforme `.env.example`.
- Garantir que o browser consegue chamar a API (CORS + mesma política de cookies/sessão Supabase que em staging).

### 5. Reverse proxy e Nginx

- Ficheiro de referência no repo: **`nginx/nginx.conf`** (HTTP/2, gzip, upstream da API). **Adaptar** `server_name`, certificados SSL, portas e `proxy_pass` ao teu ambiente (Docker Compose, VPS, PaaS com proxy próprio).
- Se usares **apenas** o proxy do PaaS (Railway, Render, etc.), traduz os mesmos princípios (HTTPS, compressão, timeouts) na configuração desse serviço.

### 6. Apps Flutter (`ox-app-worker` / `ox-app-client`)

- **Não** fazem parte do deploy Node; geram **APK/IPA** ou builds web.
- Apontar para a **mesma** `NEXT_PUBLIC_API_URL` / base URL da API em produção e revisar deep links / schemes conforme o teu domínio.

### 7. Ordem sugerida no primeiro deploy

1. Aplicar migrações (`migrate deploy`).
2. Subir **Redis** e validar conectividade a partir do host da API.
3. Subir **ox-backend** e health check (ex.: `GET` docs ou rota pública acordada).
4. Subir **ox-admin** (ou estático/CDN) apontando para a API.
5. Configurar **Nginx** (ou equivalente) na frente, TLS e redirects HTTP→HTTPS.

### 8. Verificações pós-deploy (ligadas a este plano)

- Respostas JSON **comprimidas** (header `Content-Encoding: gzip` atrás do Nginx ou do Node com `compression`).
- **Redis**: filas e cache — monitorizar latência e erros; cache mal configurado degrada performance, não necessariamente disponibilidade.
- Listagens paginadas / cursor em **`GET /projects`** se clientes usarem `cursor` + `take` ≤ 50.

### 9. Rollback

- **Código:** voltar ao artefacto/imagem anterior (Git tag / pipeline).
- **Base de dados:** evitar `migrate dev` em prod; rollback de schema só com migração nova reversível ou restore de backup — planear **backup** antes de migrações grandes.

### 10. Staging

Recomenda-se **um ambiente de staging** com as mesmas variáveis (URLs diferentes) para validar migrações e builds antes de produção.

---
