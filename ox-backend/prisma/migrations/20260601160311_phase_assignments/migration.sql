-- CreateEnum
CREATE TYPE "PhaseAssignmentRole" AS ENUM ('lead', 'member');

-- CreateTable
CREATE TABLE "phase_assignments" (
    "id" TEXT NOT NULL,
    "phaseId" TEXT NOT NULL,
    "workerId" TEXT NOT NULL,
    "role" "PhaseAssignmentRole" NOT NULL DEFAULT 'member',
    "crewId" TEXT,
    "assignedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "assignedBy" TEXT NOT NULL,
    "removedAt" TIMESTAMP(3),
    "removedBy" TEXT,

    CONSTRAINT "phase_assignments_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "phase_assignments_phaseId_workerId_key" ON "phase_assignments"("phaseId", "workerId");

-- CreateIndex
CREATE INDEX "phase_assignments_phaseId_removedAt_idx" ON "phase_assignments"("phaseId", "removedAt");

-- CreateIndex
CREATE INDEX "phase_assignments_workerId_removedAt_idx" ON "phase_assignments"("workerId", "removedAt");

-- AddForeignKey
ALTER TABLE "phase_assignments" ADD CONSTRAINT "phase_assignments_phaseId_fkey" FOREIGN KEY ("phaseId") REFERENCES "ProjectPhase"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "phase_assignments" ADD CONSTRAINT "phase_assignments_workerId_fkey" FOREIGN KEY ("workerId") REFERENCES "Worker"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "phase_assignments" ADD CONSTRAINT "phase_assignments_crewId_fkey" FOREIGN KEY ("crewId") REFERENCES "crews"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AlterTable: add laborSumMs and activeWorkerCount to phase_time_stats
ALTER TABLE "phase_time_stats" ADD COLUMN "laborSumMs" BIGINT NOT NULL DEFAULT 0;
ALTER TABLE "phase_time_stats" ADD COLUMN "activeWorkerCount" INTEGER NOT NULL DEFAULT 0;

-- Backfill: each phase with assignedWorkerId becomes PhaseAssignment(lead)
INSERT INTO phase_assignments (id, "phaseId", "workerId", role, "assignedAt", "assignedBy")
SELECT
  gen_random_uuid(),
  p.id,
  p."assignedWorkerId",
  'lead',
  now(),
  COALESCE(
    (SELECT u.id FROM "User" u WHERE u.role = 'admin' ORDER BY u."createdAt" ASC LIMIT 1),
    p."assignedWorkerId"
  )
FROM "ProjectPhase" p
WHERE p."assignedWorkerId" IS NOT NULL
ON CONFLICT ("phaseId","workerId") DO NOTHING;
