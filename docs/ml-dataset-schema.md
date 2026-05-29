# ML Dataset — `phase_completion_features`

Data card do dataset materializado a partir do tracking de tempo de fases
(M10 do [PHASE_TIME_TRACKING_PLAN.md](../PHASE_TIME_TRACKING_PLAN.md)).

Objetivo: alimentar modelos de estimativa de duração de fases. **Não inclui
treino — apenas o pipeline de extração.**

---

## Pipeline

1. Migration `20260525120000_ml_dataset_view` cria a materialized view
   `phase_completion_features` em PostgreSQL com unique index em `phase_id`.
2. Cron diário (3h UTC) refresca:
   ```sql
   SELECT cron.schedule(
     'refresh-phase-completion-features',
     '0 3 * * *',
     'REFRESH MATERIALIZED VIEW CONCURRENTLY phase_completion_features'
   );
   ```
   `CONCURRENTLY` exige o unique index e evita lock global. Staleness aceitável: 24h.
3. Export via `scripts/export-ml-dataset.ts` (CSV ou JSONL), com hash SHA-256 de
   `worker_id` aplicado no momento do export.

### Refresh manual

```bash
# Dentro do ox-backend
npx ts-node -r tsconfig-paths/register scripts/export-ml-dataset.ts \
  --org=<organizationId> \
  --out=./dataset.csv \
  --refresh \
  --only-completed
```

### Salt para hash de worker

`worker_id` nunca é exportado em claro. O export aplica
`SHA256("<salt>:<worker_id>")` para permitir join entre exports incrementais
sem expor PII.

- **Use sempre o mesmo salt** entre exports de uma org se quiser combinar datasets.
- Salt configurável via flag `--salt` ou env `ML_EXPORT_SALT`.
- Recomendado: salt por org armazenado em vault, rotacionado anualmente.

---

## Schema

Unidades: horas para tempo agregado, ms só onde explicitamente indicado,
metros para distâncias, m/s para velocidade.

### Identificadores

| Coluna             | Tipo    | Descrição                                                             |
|--------------------|---------|-----------------------------------------------------------------------|
| `phase_id`         | UUID    | Chave primária (única) — habilita refresh CONCURRENTLY                |
| `project_id`       | UUID    | Projeto pai                                                           |
| `organization_id`  | UUID    | Tenant — **toda query de export filtra por aqui** (multi-tenancy)     |
| `worker_id_hash`   | TEXT    | SHA-256(salt:workerId) — substitui `worker_id` no export              |

> A coluna interna `worker_id` existe na view (para joins server-side) mas
> **nunca é incluída no ficheiro exportado** — o script remove antes de gravar.

### Atributos da fase

| Coluna             | Tipo      | Unidade  | Notas                                          |
|--------------------|-----------|----------|------------------------------------------------|
| `phase_name`       | TEXT      | —        | Texto livre, pode precisar embedding p/ ML     |
| `phase_status`     | TEXT      | enum     | pending / in_progress / under_review / completed |
| `phase_order`      | INT       | —        | Ordem dentro do projeto (1-indexed)            |
| `phase_amount`     | FLOAT     | EUR      | Valor monetário da fase                        |
| `elapsed_hours`    | FLOAT     | horas    | `updatedAt - createdAt` (proxy de wall-clock)  |
| `phase_created_at` | TIMESTAMP | UTC      |                                                |
| `phase_updated_at` | TIMESTAMP | UTC      |                                                |

### Atributos do projeto

| Coluna             | Tipo      | Unidade  | Notas                                          |
|--------------------|-----------|----------|------------------------------------------------|
| `project_title`    | TEXT      | —        |                                                |
| `project_budget`   | FLOAT     | EUR      |                                                |
| `project_status`   | TEXT      | enum     | ver `ProjectStatus` no schema Prisma           |
| `site_lat`         | FLOAT     | graus    | Pode ser `NULL` (projeto sem coords)           |
| `site_lng`         | FLOAT     | graus    | idem                                           |
| `site_radius_m`    | INT       | metros   | Raio do geofence (default 200)                 |

### Features de tempo (derivadas do tracking)

| Coluna                       | Tipo   | Unidade  | Origem                                              |
|------------------------------|--------|----------|-----------------------------------------------------|
| `total_active_hours`         | FLOAT  | horas    | `phase_time_stats.totalActiveMs / 3.6e6`            |
| `geofence_pause_count`       | INT    | —        | Nº de segmentos fechados por GEOFENCE_EXIT          |
| `max_distance_from_anchor_m` | FLOAT  | metros   | Pico de distância à âncora (stats ou geofence_events) |
| `first_session_opened_at`    | TIMESTAMP | UTC   | `MIN(opened_at)` entre sessões da fase              |
| `last_session_closed_at`     | TIMESTAMP | UTC   | `MAX(closed_at)`                                    |
| `session_count`              | INT    | —        | Nº de sessões abertas (proxy de fragmentação)       |

### Features de telemetria GPS

Calculadas sobre `location_pings` agregadas por fase.

| Coluna             | Tipo   | Unidade   | Notas                                                |
|--------------------|--------|-----------|------------------------------------------------------|
| `ping_count`       | INT    | —         | 0 se nenhum ping coletado                            |
| `speed_avg_mps`    | FLOAT  | m/s       | NULL se ping_count = 0                               |
| `speed_max_mps`    | FLOAT  | m/s       | idem                                                 |
| `accuracy_avg_m`   | FLOAT  | metros    | Indicador da qualidade do GPS                        |
| `battery_avg_pct`  | FLOAT  | %         | Proxy do estado do device                            |
| `foreground_ratio` | FLOAT  | 0..1      | Fração de pings capturados em foreground             |

### Complexidade

| Coluna           | Tipo | Notas                                          |
|------------------|------|------------------------------------------------|
| `checklist_size` | INT  | Soma de items em todos os PhaseChecklist da fase |

### Worker (anonimizado)

| Coluna              | Tipo     | Notas                                          |
|---------------------|----------|------------------------------------------------|
| `worker_id_hash`    | TEXT     | SHA-256(salt:id) — ver seção "Salt"            |
| `worker_skills`     | TEXT[]   | Skills declaradas (texto livre)                |
| `worker_rating`     | FLOAT    | Média de ratings recebidos                     |
| `worker_access_tier`| TEXT     | standard / restricted                          |

### Outcome (label)

| Coluna               | Tipo    | Unidade | Notas                                                              |
|----------------------|---------|---------|--------------------------------------------------------------------|
| `is_completed`       | BOOLEAN | —       | True se fase chegou a `completed`                                  |
| `actual_lead_hours`  | FLOAT   | horas   | `updatedAt - first_session_opened_at` — só preenchido se completed |

### Metadados

| Coluna        | Tipo      | Notas                              |
|---------------|-----------|------------------------------------|
| `snapshot_at` | TIMESTAMP | `NOW()` no momento da view — útil para versionar exports |

---

## Decisões de design

- **Materialized view vs aplicação:** view evita custo no caminho quente
  (start/close session) e permite refresh assíncrono. Trade-off: dataset com
  atraso de até 24h.
- **`actual_lead_hours` vs `total_active_hours`:** lead = wall-clock entre
  primeira sessão aberta e fase fechada; active = soma de segmentos ativos.
  A diferença é tempo de pausa (geofence + manual + noites). Modelos podem
  preferir uma ou outra dependendo do objetivo.
- **Sem `worker_id` em claro:** GDPR/LGPD — direito ao esquecimento. Para
  cumprir, basta nunca persistir o salt em backups long-term ou rotacioná-lo.
- **Org isolation:** todas as queries do export filtram por `organization_id`.
  O índice em `organization_id` na view garante filtro rápido.
- **Sem agregação cross-org:** datasets nunca misturam orgs no mesmo ficheiro.
  Treino multi-org requer concatenação explícita downstream.

---

## Limitações conhecidas

1. **`phase_name` é texto livre** — fases podem ter nomes inconsistentes
   ("Pintura", "pintar paredes", "PT001"). Considere normalização ou
   embedding antes do treino.
2. **Telemetria desbalanceada:** fases curtas têm poucos pings. Considere
   filtrar por `ping_count > N` para features GPS confiáveis.
3. **Bias de seleção:** fases nunca concluídas não têm `actual_lead_hours`.
   Se treinar regressão, exclua `is_completed = false`.
4. **Worker churn:** workers que saíram da plataforma ainda aparecem no
   dataset; o hash garante anonimização mas não remove o histórico.

---

## Versionamento do schema

Mudanças nesta view devem:
1. Adicionar nova migration Prisma com `DROP MATERIALIZED VIEW` + `CREATE`.
2. Bumpar versão neste documento (seção abaixo).
3. Notificar consumidores do dataset.

| Versão | Data       | Migration                             | Mudança                  |
|--------|------------|---------------------------------------|--------------------------|
| 1.0    | 2026-05-25 | `20260525120000_ml_dataset_view`      | Versão inicial (M10)     |
