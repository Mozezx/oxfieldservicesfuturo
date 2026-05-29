-- M10: Materialized view com features para modelos ML de estimativa de duração de fases.
--
-- Combina:
--   - Metadados da fase (nome, ordem, valor, status)
--   - Snapshot do projeto (orçamento, coordenadas)
--   - Stats de tempo derivadas (totalActiveMs, geofencePauseCount, maxDistance)
--   - Stats de telemetria GPS (n_pings, avg/max speed, distância percorrida)
--   - Atributos do worker que executou a fase
--   - Outcome (is_completed + actual_lead_hours desde primeira sessão)
--
-- Refresh: cron diário (ver docs/ml-dataset-schema.md).
-- O índice unique em phase_id habilita REFRESH MATERIALIZED VIEW CONCURRENTLY.

CREATE MATERIALIZED VIEW phase_completion_features AS
WITH ping_stats AS (
    SELECT
        s."phaseId" AS phase_id,
        COUNT(lp.id)::INT                     AS ping_count,
        AVG(lp."speedMps")::FLOAT             AS speed_avg_mps,
        MAX(lp."speedMps")::FLOAT             AS speed_max_mps,
        AVG(lp."accuracyM")::FLOAT            AS accuracy_avg_m,
        AVG(lp."batteryPct")::FLOAT           AS battery_avg_pct,
        (SUM(CASE WHEN lp."isForeground" THEN 1 ELSE 0 END)::FLOAT
            / NULLIF(COUNT(lp.id), 0))::FLOAT AS foreground_ratio
    FROM phase_time_sessions s
    LEFT JOIN location_pings lp ON lp."sessionId" = s.id
    GROUP BY s."phaseId"
),
session_window AS (
    SELECT
        s."phaseId"           AS phase_id,
        MIN(s."openedAt")     AS opened_first,
        MAX(s."closedAt")     AS closed_last,
        COUNT(s.id)::INT      AS session_count
    FROM phase_time_sessions s
    GROUP BY s."phaseId"
),
checklist_size AS (
    SELECT
        c."phaseId"                                  AS phase_id,
        SUM(jsonb_array_length(c.items::jsonb))::INT AS checklist_items
    FROM "PhaseChecklist" c
    GROUP BY c."phaseId"
),
geofence_distance AS (
    SELECT
        s."phaseId"                       AS phase_id,
        MAX(ge."distanceToAnchorM")::FLOAT AS max_distance_geofence_m
    FROM phase_time_sessions s
    LEFT JOIN geofence_events ge ON ge."sessionId" = s.id
    GROUP BY s."phaseId"
)
SELECT
    p.id                                    AS phase_id,
    p.name                                  AS phase_name,
    p.status::TEXT                          AS phase_status,
    p."order"                               AS phase_order,
    p.amount::FLOAT                         AS phase_amount,
    (EXTRACT(EPOCH FROM (p."updatedAt" - p."createdAt")) / 3600.0)::FLOAT
                                            AS elapsed_hours,
    p."createdAt"                           AS phase_created_at,
    p."updatedAt"                           AS phase_updated_at,

    -- Project / org
    p."projectId"                           AS project_id,
    pr."organizationId"                     AS organization_id,
    pr.title                                AS project_title,
    pr.budget::FLOAT                        AS project_budget,
    pr.status::TEXT                         AS project_status,
    pr.latitude                             AS site_lat,
    pr.longitude                            AS site_lng,
    pr."geofenceRadiusM"                    AS site_radius_m,

    -- Features de tempo (PhaseTimeStats)
    (COALESCE(pts."totalActiveMs", 0)::FLOAT / 1000.0 / 3600.0)::FLOAT
                                            AS total_active_hours,
    COALESCE(pts."geofencePauseCount", 0)   AS geofence_pause_count,
    COALESCE(pts."maxDistanceFromAnchorM", gd.max_distance_geofence_m)::FLOAT
                                            AS max_distance_from_anchor_m,

    -- Janela da sessão
    sw.opened_first                         AS first_session_opened_at,
    sw.closed_last                          AS last_session_closed_at,
    COALESCE(sw.session_count, 0)           AS session_count,

    -- Telemetria GPS agregada
    COALESCE(ps.ping_count, 0)              AS ping_count,
    ps.speed_avg_mps                        AS speed_avg_mps,
    ps.speed_max_mps                        AS speed_max_mps,
    ps.accuracy_avg_m                       AS accuracy_avg_m,
    ps.battery_avg_pct                      AS battery_avg_pct,
    ps.foreground_ratio                     AS foreground_ratio,

    -- Checklist (proxy de complexidade)
    COALESCE(cs.checklist_items, 0)         AS checklist_size,

    -- Worker (PII-sensitive — exportador deve hashear)
    p."assignedWorkerId"                    AS worker_id,
    w.skills                                AS worker_skills,
    w.rating::FLOAT                         AS worker_rating,
    w."accessTier"::TEXT                    AS worker_access_tier,

    -- Outcome
    (p.status = 'completed')                AS is_completed,
    CASE
        WHEN p.status = 'completed' AND sw.opened_first IS NOT NULL
        THEN (EXTRACT(EPOCH FROM (p."updatedAt" - sw.opened_first)) / 3600.0)::FLOAT
    END                                     AS actual_lead_hours,

    -- Carimbo do snapshot
    NOW()                                   AS snapshot_at
FROM "ProjectPhase" p
JOIN "Project" pr               ON pr.id = p."projectId"
LEFT JOIN phase_time_stats pts  ON pts."phaseId" = p.id
LEFT JOIN ping_stats ps         ON ps.phase_id  = p.id
LEFT JOIN session_window sw     ON sw.phase_id  = p.id
LEFT JOIN checklist_size cs     ON cs.phase_id  = p.id
LEFT JOIN geofence_distance gd  ON gd.phase_id  = p.id
LEFT JOIN "Worker" w            ON w.id = p."assignedWorkerId";

-- Unique index obrigatório para REFRESH MATERIALIZED VIEW CONCURRENTLY
CREATE UNIQUE INDEX phase_completion_features_phase_id_idx
    ON phase_completion_features (phase_id);

CREATE INDEX phase_completion_features_organization_id_idx
    ON phase_completion_features (organization_id);

CREATE INDEX phase_completion_features_is_completed_idx
    ON phase_completion_features (is_completed);

CREATE INDEX phase_completion_features_status_idx
    ON phase_completion_features (phase_status);
