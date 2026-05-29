-- Dispatch Console: add scheduled time fields to ProjectPhase
ALTER TABLE "ProjectPhase" ADD COLUMN "scheduledStartAt" TIMESTAMP(3);
ALTER TABLE "ProjectPhase" ADD COLUMN "scheduledEndAt" TIMESTAMP(3);

-- Performance indexes for dispatch board queries
CREATE INDEX "ProjectPhase_scheduledStartAt_idx" ON "ProjectPhase"("scheduledStartAt");
CREATE INDEX "ProjectPhase_assignedWorkerId_scheduledStartAt_idx" ON "ProjectPhase"("assignedWorkerId", "scheduledStartAt");
