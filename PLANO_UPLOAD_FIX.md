# Plano: Investigação e Correção de Uploads no App Worker

**Data:** 2026-05-15 | **Executado:** 2026-05-16  
**Status:** ✅ Todas as correções aplicadas e em produção

---

## Resultado da Execução

| Etapa | Status | Observação |
|-------|--------|------------|
| Fix AppSyncService (connToClose) | ✅ | Sem mais TypeError após deploy |
| HEIC/HEIF nos MIME types | ✅ | Aplicado em evidence.service.ts e project-evidence.service.ts |
| Nginx timeouts 300s | ✅ | client_body_timeout, proxy_read/send/connect_timeout |
| Deploy backend | ✅ | Build + restart, container healthy em <10s |
| Serving de vídeos | ✅ | GET 200 no arquivo de 49MB |
| Healthcheck | ✅ | `/health` → `{status:"ok"}` |

---

**Status do servidor no momento do diagnóstico:**
- Backend `ox-backend-1` UP mas recém-reiniciado (8 min de uptime)
- Nginx UP, sem `proxy_read_timeout` configurado (usa default de 60 s)
- PM2 sem processos (backend roda via Docker)

---

## Problemas Identificados

### P1 — HTTP 400 (corpo vazio) em `POST /phases/{id}/evidence`
**Evidência:**
```
POST /phases/eda07df1-.../evidence HTTP/1.1" 400 0
```
- Resposta com 0 bytes indica que ou o nginx gerou o 400 ou o backend caiu antes de enviar corpo.
- Nenhum erro correspondente nos logs do backend NestJS — sugere que o container estava reiniciando no momento da requisição.

**Causas prováveis (em ordem de probabilidade):**
1. Backend em crash/restart quando a requisição chegou.
2. MIME type não suportado — iOS envia `image/heic` ou `image/heif` por padrão, que **não estão** na `ALLOWED_MIME_TYPES` do `evidence.service.ts`.
3. Fase no status `completed` — backend lança `BadRequestException` (mas isso teria corpo na resposta).

### P2 — HTTP 408 Timeout em `POST /phases/{id}/evidence`
**Evidência:**
```
POST /phases/eda07df1-.../evidence HTTP/1.1" 408 0
```
- Nginx sem `proxy_read_timeout` → usa default de **60 s**.
- Para arquivos grandes (fotos/vídeos) em conexão móvel 4G lenta, 60 s é insuficiente.
- `client_body_timeout` também está no default (60 s) — se o cliente demora para enviar o corpo, nginx rejeita.

### P3 — AppSyncService TIMED_OUT (job travado no Bull/Redis)
**Evidência:**
```
WARN [AppSyncService] app-sync falhou (app-sync-b7529950-e98a-450f-8d7f-93c99a3b3a3b): TIMED_OUT
TypeError: connToClose.close is not a function
```
- O mesmo job ID `app-sync-b7529950` aparece em TODOS os ciclos de warning desde o início dos logs.
- Job está travado na fila Bull e sendo reprocessado continuamente.
- O erro `connToClose.close is not a function` acontece no cleanup de conexão Prisma/Bull, potencialmente travando recursos do processo.

### P4 — Crash periódico do backend (causa raiz dos P1/P2)
**Evidência:**
- Container com apenas 8 min de uptime no momento do diagnóstico.
- Combinação do job travado (P3) com o `TypeError` de Prisma pode causar memory leak ou deadlock, forçando restart.

---

## Etapas de Correção

### ETAPA 1 — Resolver o job travado (P3) — *Imediato, no VPS*

Objetivo: parar a causa mais provável de crashes.

```bash
# 1. Entrar no container
docker exec -it ox-backend-1 sh

# 2. Via Redis CLI — listar jobs ativos da fila app-sync
# (no host, porque Redis container está acessível)
docker exec -it ox-redis-1 redis-cli

# 3. Inspecionar fila Bull (app-sync)
# Bull usa chaves do tipo bull:{queue}:active, bull:{queue}:failed, etc.
KEYS bull:app-sync:*
LRANGE bull:app-sync:active 0 -1
LRANGE bull:app-sync:failed 0 -1

# 4. Limpar jobs travados
DEL bull:app-sync:active
# ou usar bull board / arena para visualizar
```

Alternativa via NestJS/Bull API — adicionar ao backend um endpoint admin temporário:
```ts
// GET /admin/debug/queues
await this.appSyncQueue.clean(0, 'active');
await this.appSyncQueue.clean(0, 'failed');
```

**Verificação:** Após limpar, confirmar que warnings de TIMED_OUT pararam nos logs.

---

### ETAPA 2 — Aumentar timeouts no nginx (P2) — *Imediato, no VPS*

Editar `/etc/nginx/sites-enabled/oxfieldservices.conf`, bloco `api.oxfieldservices.org`:

```nginx
location / {
    proxy_pass http://127.0.0.1:3000;
    proxy_http_version 1.1;
    proxy_set_header Host $host;
    proxy_set_header X-Real-IP $remote_addr;
    proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    proxy_set_header X-Forwarded-Proto $scheme;
    proxy_set_header Upgrade $http_upgrade;
    proxy_set_header Connection "upgrade";

    # Timeouts para uploads de arquivos grandes via móvel
    client_body_timeout     300s;
    proxy_read_timeout      300s;
    proxy_send_timeout      300s;
    proxy_connect_timeout   10s;
}
```

```bash
nginx -t && systemctl reload nginx
```

---

### ETAPA 3 — Suporte a HEIC/HEIF do iOS (P1) — *Backend + Worker*

#### 3a. Backend — adicionar MIME types aceitos

Arquivo: `ox-backend/src/modules/phases/evidence.service.ts` (linha 22)

```ts
const ALLOWED_MIME_TYPES = [
  'image/jpeg',
  'image/png',
  'image/webp',
  'image/heic',   // ← adicionar
  'image/heif',   // ← adicionar
  'video/mp4',
  'video/quicktime',
  'video/webm',
  'video/3gpp',
  'video/x-msvideo',
  'video/x-matroska',
];
```

O mesmo ajuste precisa ir para `project-evidence.service.ts` se houver lista similar.

#### 3b. Worker Flutter — verificar MIME type enviado

Arquivo: `ox-app-worker/lib/features/execution/native_camera_helpers.dart`

Verificar se ao capturar foto no iOS o `mimeType` enviado ao backend é `image/heic` ou ainda `image/jpeg`. Se for HEIC, ou:
- Converter para JPEG antes do upload (via `flutter_image_compress`)
- Ou garantir que o backend aceite HEIC (opção 3a acima)

---

### ETAPA 4 — Investigar e corrigir `TypeError: connToClose.close` (P4)

**Localizar o AppSyncService no backend:**

```bash
grep -r "AppSyncService\|connToClose\|app-sync" ox-backend/src/ --include="*.ts" -l
```

Arquivo provável: `ox-backend/src/modules/sync/app-sync.service.ts` (ou similar).

O erro `connToClose.close is not a function` é típico de uso incorreto da API do Prisma — chamar `.$disconnect()` num contexto onde o objeto não é uma instância de PrismaClient, ou conflito entre versões de `@prisma/client`.

**Ações:**
1. Localizar onde `connToClose.close()` é chamado.
2. Substituir por `prisma.$disconnect()` se for Prisma, ou remover se desnecessário (PrismaService do NestJS gerencia o ciclo de vida).
3. Atualizar Prisma para remover o warning de `package.json#prisma` deprecated.

---

### ETAPA 5 — Melhorar observabilidade de erros de upload (P1) — *Backend*

Adicionar logging explícito na rota de evidence para facilitar diagnóstico futuro.

No `evidence.service.ts`, método `upload()`, antes do throw de `InternalServerErrorException`:

```ts
if (error) {
  this.logger.error(`[evidence] Falha Supabase storage: ${error.message}`, { phaseId, userId });
  throw new InternalServerErrorException(...);
}
```

E no controller, logar a causa da BadRequestException quando fase está `completed`:

```ts
// phases.controller.ts — no handler de POST /evidence
this.logger.warn(`[evidence] Upload rejeitado: fase ${phaseId} status=${phase.status}`);
```

---

### ETAPA 6 — Verificar se vídeos locais estão sendo servidos (diagnóstico) 

**Problema potencial:** Vídeos são salvos em `/app/uploads/projects/...` (montado em `/opt/ox/backend/uploads`). O nginx precisa servir esses arquivos ou o backend precisa ter uma rota estática.

**Verificar:**
```bash
# Checar se o nginx serve /uploads/ ou se o backend serve via NestJS static
grep -r "ServeStaticModule\|uploads\|static" ox-backend/src/app.module.ts
```

Se o backend serve os vídeos como arquivos estáticos em `APP_PUBLIC_URL/uploads/...`, a URL gerada em `saveVideoLocally()` usa `https://api.oxfieldservices.org/uploads/projects/...`. Verificar se essa rota existe no nginx ou no NestJS.

```bash
curl -I https://api.oxfieldservices.org/uploads/projects/caf953f4-7713-48f6-85b6-0058936ca733/phases/7b4db245-b3d3-4ce3-946a-a3135a62fc57/1778871105639-366382_2.mp4
```

---

## Sequência de Execução Recomendada

| # | Ação | Onde | Risco | Tempo |
|---|------|------|-------|-------|
| 1 | Limpar job travado no Bull (`app-sync-b7529950`) | VPS / Redis | Baixo | 5 min |
| 2 | Adicionar timeouts no nginx + reload | VPS | Baixo | 5 min |
| 3 | Adicionar HEIC/HEIF aos ALLOWED_MIME_TYPES | Código | Baixo | 5 min |
| 4 | Build + deploy do backend com HEIC fix | VPS | Médio | 15 min |
| 5 | Corrigir `connToClose.close` no AppSyncService | Código | Médio | 30 min |
| 6 | Verificar serving de vídeos estáticos | VPS | Nenhum | 10 min |
| 7 | Testar upload de foto e vídeo do app worker | Manual | Nenhum | 10 min |

---

## Comandos Úteis para Monitoramento

```bash
# Logs em tempo real do backend
docker logs ox-backend-1 -f 2>&1 | grep -iE 'error|warn|upload|evidence'

# Logs nginx de acesso filtrados para uploads
tail -f /var/log/nginx/access.log | grep -E 'evidence|document|POST.*phase|POST.*project'

# Espaço em disco (uploads crescem com o tempo)
du -sh /opt/ox/backend/uploads/

# Status dos containers
docker ps

# Reiniciar backend se necessário
cd /opt/ox && docker compose restart backend
```

---

## Hipóteses Descartadas

- **Supabase fora do ar** — bucket `evidences` está acessível (SUPABASE_URL configurado corretamente).
- **Disco cheio** — 38 GB livres de 96 GB (62% usado).
- **PM2 down** — Backend não usa PM2, usa Docker Compose (era confuso mas está OK).
- **Volume de uploads não montado** — Volume `/opt/ox/backend/uploads:/app/uploads` está montado corretamente.
