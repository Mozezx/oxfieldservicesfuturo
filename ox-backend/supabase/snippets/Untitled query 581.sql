SELECT 
  p.id          AS phase_id,
  p.name        AS phase_name,
  p."assignedWorkerId",
  uw.name       AS worker_name
FROM "ProjectPhase" p
LEFT JOIN "Worker" w ON w.id = p."assignedWorkerId"
LEFT JOIN "User" uw  ON uw.id = w."userId"
WHERE p.id = '<';