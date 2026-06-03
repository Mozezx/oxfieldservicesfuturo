SELECT column_name FROM information_schema.columns
WHERE table_schema = 'public' AND table_name = 'ProjectPhase'
  AND column_name IN ('scheduledStartAt', 'scheduledEndAt');
