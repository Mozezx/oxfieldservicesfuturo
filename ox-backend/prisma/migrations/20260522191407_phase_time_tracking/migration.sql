-- CreateEnum
CREATE TYPE "PhaseTimeSessionStatus" AS ENUM ('ACTIVE', 'CLOSED', 'ABANDONED');

-- CreateEnum
CREATE TYPE "PhaseTimeSegmentReason" AS ENUM ('MANUAL_START', 'MANUAL_RESUME', 'GEOFENCE_ENTER', 'MANUAL_PAUSE', 'GEOFENCE_EXIT', 'APP_TERMINATED', 'PHASE_CLOSED', 'ASSIGNMENT_REMOVED');

-- CreateEnum
CREATE TYPE "GeofenceEventKind" AS ENUM ('ENTER', 'EXIT', 'DWELL', 'OUTSIDE_SAMPLE');

-- AlterTable
ALTER TABLE "Project" ADD COLUMN     "geofenceRadiusM" INTEGER NOT NULL DEFAULT 200,
ADD COLUMN     "latitude" DOUBLE PRECISION,
ADD COLUMN     "longitude" DOUBLE PRECISION;

-- CreateTable
CREATE TABLE "phase_time_sessions" (
    "id" TEXT NOT NULL,
    "phaseId" TEXT NOT NULL,
    "workerId" TEXT NOT NULL,
    "status" "PhaseTimeSessionStatus" NOT NULL DEFAULT 'ACTIVE',
    "anchorLatitude" DOUBLE PRECISION NOT NULL,
    "anchorLongitude" DOUBLE PRECISION NOT NULL,
    "anchorRadiusM" INTEGER NOT NULL,
    "totalActiveMs" BIGINT NOT NULL DEFAULT 0,
    "openedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "closedAt" TIMESTAMP(3),

    CONSTRAINT "phase_time_sessions_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "phase_time_segments" (
    "id" TEXT NOT NULL,
    "sessionId" TEXT NOT NULL,
    "startedAt" TIMESTAMP(3) NOT NULL,
    "startReason" "PhaseTimeSegmentReason" NOT NULL,
    "endedAt" TIMESTAMP(3),
    "endReason" "PhaseTimeSegmentReason",
    "durationMs" BIGINT,
    "startLatitude" DOUBLE PRECISION,
    "startLongitude" DOUBLE PRECISION,
    "startAccuracyM" DOUBLE PRECISION,
    "endLatitude" DOUBLE PRECISION,
    "endLongitude" DOUBLE PRECISION,
    "endAccuracyM" DOUBLE PRECISION,
    "clientStartEventId" TEXT NOT NULL,
    "clientEndEventId" TEXT,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "phase_time_segments_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "geofence_events" (
    "id" TEXT NOT NULL,
    "sessionId" TEXT NOT NULL,
    "kind" "GeofenceEventKind" NOT NULL,
    "latitude" DOUBLE PRECISION NOT NULL,
    "longitude" DOUBLE PRECISION NOT NULL,
    "accuracyM" DOUBLE PRECISION,
    "distanceToAnchorM" DOUBLE PRECISION NOT NULL,
    "occurredAt" TIMESTAMP(3) NOT NULL,
    "receivedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "clientEventId" TEXT NOT NULL,

    CONSTRAINT "geofence_events_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "location_pings" (
    "id" TEXT NOT NULL,
    "sessionId" TEXT NOT NULL,
    "capturedAt" TIMESTAMP(3) NOT NULL,
    "latitude" DOUBLE PRECISION NOT NULL,
    "longitude" DOUBLE PRECISION NOT NULL,
    "accuracyM" DOUBLE PRECISION,
    "altitudeM" DOUBLE PRECISION,
    "headingDeg" DOUBLE PRECISION,
    "speedMps" DOUBLE PRECISION,
    "batteryPct" INTEGER,
    "activity" TEXT,
    "isForeground" BOOLEAN NOT NULL DEFAULT true,
    "clientEventId" TEXT NOT NULL,

    CONSTRAINT "location_pings_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "phase_time_stats" (
    "phaseId" TEXT NOT NULL,
    "totalActiveMs" BIGINT NOT NULL DEFAULT 0,
    "geofencePauseCount" INTEGER NOT NULL DEFAULT 0,
    "maxDistanceFromAnchorM" DOUBLE PRECISION,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "phase_time_stats_pkey" PRIMARY KEY ("phaseId")
);

-- CreateIndex
CREATE INDEX "phase_time_sessions_phaseId_status_idx" ON "phase_time_sessions"("phaseId", "status");

-- CreateIndex
CREATE INDEX "phase_time_sessions_workerId_status_idx" ON "phase_time_sessions"("workerId", "status");

-- CreateIndex
CREATE UNIQUE INDEX "phase_time_segments_clientStartEventId_key" ON "phase_time_segments"("clientStartEventId");

-- CreateIndex
CREATE UNIQUE INDEX "phase_time_segments_clientEndEventId_key" ON "phase_time_segments"("clientEndEventId");

-- CreateIndex
CREATE INDEX "phase_time_segments_sessionId_startedAt_idx" ON "phase_time_segments"("sessionId", "startedAt");

-- CreateIndex
CREATE UNIQUE INDEX "geofence_events_clientEventId_key" ON "geofence_events"("clientEventId");

-- CreateIndex
CREATE INDEX "geofence_events_sessionId_occurredAt_idx" ON "geofence_events"("sessionId", "occurredAt");

-- CreateIndex
CREATE UNIQUE INDEX "location_pings_clientEventId_key" ON "location_pings"("clientEventId");

-- CreateIndex
CREATE INDEX "location_pings_sessionId_capturedAt_idx" ON "location_pings"("sessionId", "capturedAt");

-- AddForeignKey
ALTER TABLE "phase_time_sessions" ADD CONSTRAINT "phase_time_sessions_phaseId_fkey" FOREIGN KEY ("phaseId") REFERENCES "ProjectPhase"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "phase_time_sessions" ADD CONSTRAINT "phase_time_sessions_workerId_fkey" FOREIGN KEY ("workerId") REFERENCES "Worker"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "phase_time_segments" ADD CONSTRAINT "phase_time_segments_sessionId_fkey" FOREIGN KEY ("sessionId") REFERENCES "phase_time_sessions"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "geofence_events" ADD CONSTRAINT "geofence_events_sessionId_fkey" FOREIGN KEY ("sessionId") REFERENCES "phase_time_sessions"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "location_pings" ADD CONSTRAINT "location_pings_sessionId_fkey" FOREIGN KEY ("sessionId") REFERENCES "phase_time_sessions"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "phase_time_stats" ADD CONSTRAINT "phase_time_stats_phaseId_fkey" FOREIGN KEY ("phaseId") REFERENCES "ProjectPhase"("id") ON DELETE CASCADE ON UPDATE CASCADE;
