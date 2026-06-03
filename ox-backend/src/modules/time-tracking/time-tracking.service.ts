import {
  Injectable,
  NotFoundException,
  BadRequestException,
  ForbiddenException,
} from '@nestjs/common';
import { PrismaService } from '../../prisma/prisma.service';
import { GeofenceService } from './geofence.service';
import { StatsService } from './stats.service';
import { StartSessionDto } from './dto/start-session.dto';
import { AppendSegmentDto } from './dto/append-segment.dto';
import { GeofenceEventBatchDto } from './dto/geofence-event.dto';
import { LocationPingBatchDto } from './dto/location-ping-batch.dto';
import { PhaseTimeSegmentReason } from '@prisma/client';

const CLOCK_SKEW_TOLERANCE_MS = 5 * 60 * 1000;

@Injectable()
export class TimeTrackingService {
  constructor(
    private prisma: PrismaService,
    private geofence: GeofenceService,
    private stats: StatsService,
  ) {}

  async startSession(phaseId: string, workerUserId: string, dto: StartSessionDto) {
    const occurredAt = new Date(dto.occurredAt);
    this.assertNotFuture(occurredAt);

    return this.prisma.$transaction(async (tx) => {
      const phase = await tx.projectPhase.findUniqueOrThrow({
        where: { id: phaseId },
        include: { project: true },
      });

      // Resolver workerId a partir do userId do token
      const workerRecord = await tx.worker.findFirst({
        where: { user: { OR: [{ id: workerUserId }, { authId: workerUserId }] } },
        select: { id: true },
      });
      if (!workerRecord) {
        throw new ForbiddenException('Worker não encontrado');
      }

      await this.assertActivePhaseMember(phaseId, workerRecord.id);

      if (!['pending', 'in_progress'].includes(phase.status)) {
        throw new BadRequestException(`Não é possível iniciar tempo na fase com status ${phase.status}`);
      }

      if (phase.project.latitude == null || phase.project.longitude == null) {
        throw new BadRequestException('Projeto sem coordenadas — configure no admin antes de iniciar');
      }

      // Geofence enforcement: only block when GPS is reliable (accuracy ≤ 100 m).
      // Poor-signal samples (indoors, tunnels) are skipped to avoid false rejections.
      const geofenceRadiusM = phase.project.geofenceRadiusM ?? 200;
      if (
        dto.currentAccuracyM != null &&
        dto.currentAccuracyM <= 100 &&
        this.geofence.haversineMeters(
          dto.currentLatitude,
          dto.currentLongitude,
          phase.project.latitude,
          phase.project.longitude,
        ) > geofenceRadiusM
      ) {
        const dist = Math.round(
          this.geofence.haversineMeters(
            dto.currentLatitude,
            dto.currentLongitude,
            phase.project.latitude,
            phase.project.longitude,
          ),
        );
        throw new BadRequestException(
          `Fora do raio da obra (${dist} m do local, máx ${geofenceRadiusM} m)`,
        );
      }

      // Idempotência
      const existing = await tx.phaseTimeSegment.findUnique({
        where: { clientStartEventId: dto.clientEventId },
      });
      if (existing) {
        return tx.phaseTimeSession.findUniqueOrThrow({
          where: { id: existing.sessionId },
          include: { segments: { orderBy: { startedAt: 'asc' } } },
        });
      }

      // Reusar sessão ACTIVE ou criar nova
      let session = await tx.phaseTimeSession.findFirst({
        where: { phaseId, workerId: workerRecord.id, status: 'ACTIVE' },
      });

      if (!session) {
        session = await tx.phaseTimeSession.create({
          data: {
            phaseId,
            workerId: workerRecord.id,
            anchorLatitude: phase.project.latitude,
            anchorLongitude: phase.project.longitude,
            anchorRadiusM: phase.project.geofenceRadiusM,
          },
        });

        if (phase.status === 'pending') {
          await tx.projectPhase.update({
            where: { id: phaseId },
            data: { status: 'in_progress' },
          });
        }
      }

      await tx.phaseTimeSegment.create({
        data: {
          sessionId: session.id,
          startedAt: occurredAt,
          startReason: 'MANUAL_START',
          startLatitude: dto.currentLatitude,
          startLongitude: dto.currentLongitude,
          startAccuracyM: dto.currentAccuracyM,
          clientStartEventId: dto.clientEventId,
        },
      });

      return tx.phaseTimeSession.findUniqueOrThrow({
        where: { id: session.id },
        include: { segments: { orderBy: { startedAt: 'asc' } } },
      });
    });
  }

  async appendSegment(sessionId: string, workerUserId: string, dto: AppendSegmentDto) {
    const occurredAt = new Date(dto.occurredAt);
    this.assertNotFuture(occurredAt);

    const session = await this.assertSessionWorker(sessionId, workerUserId);

    return this.prisma.$transaction(async (tx) => {
      if (dto.segmentId) {
        // Close existing segment.
        const existing = await tx.phaseTimeSegment.findUnique({
          where: { clientEndEventId: dto.clientEventId },
        });
        if (existing) return existing;

        const segment = await tx.phaseTimeSegment.findUniqueOrThrow({
          where: { id: dto.segmentId, sessionId },
        });

        // The segment may have been closed already by the admin reassignment
        // hook (`pauseWorkerSessionsForPhase`) or by `closeSession`. Without
        // this guard we'd overwrite `endedAt` with the worker's later close
        // event AND increment `totalActiveMs` a second time — that's the
        // root cause of the inflating "manos" total the admin sees after a
        // reassignment. Treat the late close as a no-op and surface the
        // already-closed segment so the worker app can reconcile.
        if (segment.endedAt != null) {
          return segment;
        }

        const durationMs = BigInt(occurredAt.getTime() - segment.startedAt.getTime());

        const closed = await tx.phaseTimeSegment.update({
          where: { id: dto.segmentId },
          data: {
            endedAt: occurredAt,
            endReason: dto.reason,
            durationMs,
            endLatitude: dto.latitude,
            endLongitude: dto.longitude,
            endAccuracyM: dto.accuracyM,
            clientEndEventId: dto.clientEventId,
          },
        });

        await tx.phaseTimeSession.update({
          where: { id: sessionId },
          data: { totalActiveMs: { increment: durationMs } },
        });

        await this.stats.refresh(session.phaseId);
        return closed;
      } else {
        // Open a new segment.
        const existing = await tx.phaseTimeSegment.findUnique({
          where: { clientStartEventId: dto.clientEventId },
        });
        if (existing) return existing;

        // Verifica se o worker ainda é membro ativo da fase (suporta equipes de N workers)
        const activeMember = await tx.phaseAssignment.findFirst({
          where: { phaseId: session.phaseId, workerId: session.workerId, removedAt: null },
          select: { id: true },
        });
        if (!activeMember) {
          throw new ForbiddenException('Worker não está mais atribuído a esta fase');
        }

        // Defensive: a CLOSED session should never accept new segments.
        if (session.status !== 'ACTIVE') {
          throw new BadRequestException('Sessão não está ativa');
        }

        return tx.phaseTimeSegment.create({
          data: {
            sessionId,
            startedAt: occurredAt,
            startReason: dto.reason,
            startLatitude: dto.latitude,
            startLongitude: dto.longitude,
            startAccuracyM: dto.accuracyM,
            clientStartEventId: dto.clientEventId,
          },
        });
      }
    });
  }

  async recordGeofenceEvents(sessionId: string, workerUserId: string, dto: GeofenceEventBatchDto) {
    const session = await this.assertSessionWorker(sessionId, workerUserId);

    const inserts = dto.events.map((ev) => ({
      sessionId,
      kind: ev.kind,
      latitude: ev.latitude,
      longitude: ev.longitude,
      accuracyM: ev.accuracyM,
      distanceToAnchorM: this.geofence.haversineMeters(
        session.anchorLatitude,
        session.anchorLongitude,
        ev.latitude,
        ev.longitude,
      ),
      occurredAt: new Date(ev.occurredAt),
      clientEventId: ev.clientEventId,
    }));

    await this.prisma.geofenceEvent.createMany({ data: inserts, skipDuplicates: true });

    return { created: inserts.length };
  }

  async recordLocationPings(sessionId: string, workerUserId: string, dto: LocationPingBatchDto) {
    await this.assertSessionWorker(sessionId, workerUserId);

    const inserts = dto.pings.map((p) => ({
      sessionId,
      capturedAt: new Date(p.capturedAt),
      latitude: p.latitude,
      longitude: p.longitude,
      accuracyM: p.accuracyM,
      altitudeM: p.altitudeM,
      headingDeg: p.headingDeg,
      speedMps: p.speedMps,
      batteryPct: p.batteryPct,
      activity: p.activity,
      isForeground: p.isForeground ?? true,
      clientEventId: p.clientEventId,
    }));

    await this.prisma.locationPing.createMany({ data: inserts, skipDuplicates: true });

    return { created: inserts.length };
  }

  private async assertActivePhaseMember(
    phaseId: string,
    workerId: string,
  ): Promise<void> {
    const m = await this.prisma.phaseAssignment.findFirst({
      where: { phaseId, workerId, removedAt: null },
      select: { id: true },
    });
    if (!m) {
      throw new ForbiddenException('Worker não atribuído a esta fase');
    }
  }

  async closeSession(sessionId: string, reason: PhaseTimeSegmentReason = 'PHASE_CLOSED') {
    return this.prisma.$transaction(async (tx) => {
      const session = await tx.phaseTimeSession.findUnique({
        where: { id: sessionId },
        include: { segments: { where: { endedAt: null } } },
      });

      if (!session || session.status !== 'ACTIVE') return null;

      const now = new Date();

      for (const seg of session.segments) {
        const durationMs = BigInt(now.getTime() - seg.startedAt.getTime());
        await tx.phaseTimeSegment.update({
          where: { id: seg.id },
          data: {
            endedAt: now,
            endReason: reason,
            durationMs,
            clientEndEventId: `system-close-${seg.id}`,
          },
        });
        await tx.phaseTimeSession.update({
          where: { id: sessionId },
          data: { totalActiveMs: { increment: durationMs } },
        });
      }

      const closed = await tx.phaseTimeSession.update({
        where: { id: sessionId },
        data: { status: 'CLOSED', closedAt: now },
      });

      await this.stats.refresh(session.phaseId);
      return closed;
    });
  }

  async closeActiveSessions(phaseId: string, reason: PhaseTimeSegmentReason) {
    const active = await this.prisma.phaseTimeSession.findMany({
      where: { phaseId, status: 'ACTIVE' },
      select: { id: true },
    });
    await Promise.all(active.map((s) => this.closeSession(s.id, reason)));
  }

  /**
   * Closes any open segment of the given worker's ACTIVE session(s) for this
   * phase with reason `ASSIGNMENT_REMOVED`. The session itself stays ACTIVE so
   * the worker can resume from their accumulated total if the admin
   * reassigns the phase back to them. Used by `phases.service.patchPhase`
   * whenever `assignedWorkerId` changes — without this hook the previous
   * worker's app would keep accumulating segments on a phase they no longer
   * own (and the admin's `isRunning` flag could flip-flop between sessions).
   *
   * Idempotent: if there are no open segments (worker had already paused),
   * this is a no-op.
   */
  async pauseWorkerSessionsForPhase(phaseId: string, workerId: string) {
    const sessions = await this.prisma.phaseTimeSession.findMany({
      where: {
        phaseId,
        workerId,
        status: 'ACTIVE',
        segments: { some: { endedAt: null } },
      },
      select: { id: true },
    });

    if (sessions.length === 0) return;

    const now = new Date();

    for (const { id: sessionId } of sessions) {
      await this.prisma.$transaction(async (tx) => {
        const openSegments = await tx.phaseTimeSegment.findMany({
          where: { sessionId, endedAt: null },
        });

        for (const seg of openSegments) {
          const durationMs = BigInt(now.getTime() - seg.startedAt.getTime());
          await tx.phaseTimeSegment.update({
            where: { id: seg.id },
            data: {
              endedAt: now,
              endReason: 'ASSIGNMENT_REMOVED',
              durationMs,
              clientEndEventId: `system-reassign-${seg.id}`,
            },
          });
          await tx.phaseTimeSession.update({
            where: { id: sessionId },
            data: { totalActiveMs: { increment: durationMs } },
          });
        }
      });
    }

    await this.stats.refresh(phaseId);
  }

  async getTimeSummary(phaseId: string) {
    // After a worker reassignment we leave the previous worker's session
    // ACTIVE (with no open segment) so they can resume from their accumulated
    // time if reassigned back. That means a phase can have *multiple* ACTIVE
    // sessions — only one of which can have an open segment ("running"). The
    // running flag must reflect that one specific session, so we explicitly
    // filter for sessions that own an open segment instead of relying on
    // findFirst's non-deterministic order.
    const [stats, runningSession] = await Promise.all([
      this.prisma.phaseTimeStats.findUnique({ where: { phaseId } }),
      this.prisma.phaseTimeSession.findFirst({
        where: {
          phaseId,
          status: 'ACTIVE',
          segments: { some: { endedAt: null } },
        },
        include: { segments: { where: { endedAt: null }, orderBy: { startedAt: 'desc' }, take: 1 } },
      }),
    ]);

    const isRunning = runningSession?.segments.length === 1;
    const currentSegmentStartedAt = isRunning
      ? runningSession!.segments[0].startedAt.toISOString()
      : null;

    return {
      totalActiveMs: stats ? Number(stats.totalActiveMs) : 0,
      isRunning,
      currentSegmentStartedAt,
      geofencePauseCount: stats?.geofencePauseCount ?? 0,
    };
  }

  async listSessions(phaseId: string) {
    return this.prisma.phaseTimeSession.findMany({
      where: { phaseId },
      orderBy: { openedAt: 'desc' },
      include: {
        segments: { orderBy: { startedAt: 'asc' } },
        // Admin UI shows the worker name in the per-phase time breakdown.
        // Without this include the frontend falls back to a slice of workerId.
        worker: {
          select: {
            id: true,
            user: { select: { id: true, name: true, avatarUrl: true } },
          },
        },
        _count: { select: { geofenceEvents: true, locationPings: true } },
      },
    });
  }

  async getSessionTimeline(sessionId: string) {
    const [segments, geofenceEvents] = await Promise.all([
      this.prisma.phaseTimeSegment.findMany({
        where: { sessionId },
        orderBy: { startedAt: 'asc' },
      }),
      this.prisma.geofenceEvent.findMany({
        where: { sessionId },
        orderBy: { occurredAt: 'asc' },
      }),
    ]);

    return { segments, geofenceEvents };
  }

  private async assertSessionWorker(sessionId: string, workerUserId: string) {
    const session = await this.prisma.phaseTimeSession.findUnique({
      where: { id: sessionId },
      include: { worker: { include: { user: { select: { id: true } } } } },
    });
    if (!session) throw new NotFoundException('Sessão não encontrada');
    if (session.worker.user.id !== workerUserId) throw new ForbiddenException('Sem permissão');
    return session;
  }

  private assertNotFuture(date: Date) {
    if (date.getTime() > Date.now() + CLOCK_SKEW_TOLERANCE_MS) {
      throw new BadRequestException('occurredAt não pode ser no futuro');
    }
  }
}
