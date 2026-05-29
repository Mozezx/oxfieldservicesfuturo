import { Injectable } from '@nestjs/common';
import { PrismaService } from '../../prisma/prisma.service';
import { DispatchQueryDto } from './dto/dispatch-query.dto';
import { PhaseStatus, ProjectStatus } from '@prisma/client';

const ACTIVE_PROJECT_STATUSES: ProjectStatus[] = [
  'matched',
  'contract_signed',
  'active_escrow',
  'in_execution',
  'closing',
];

const ACTIVE_PHASE_STATUSES: PhaseStatus[] = ['pending', 'in_progress', 'under_review'];
const ALL_PHASE_STATUSES: PhaseStatus[] = ['pending', 'in_progress', 'under_review', 'completed'];

@Injectable()
export class DispatchService {
  constructor(private readonly prisma: PrismaService) {}

  private buildDateRange(dateStr: string, view: 'day' | 'week' | 'month') {
    const base = new Date(dateStr + 'T00:00:00.000Z');

    switch (view) {
      case 'week': {
        // Week starts Monday
        const day = base.getUTCDay(); // 0=Sun, 1=Mon, ...
        const diffToMon = (day === 0 ? -6 : 1 - day);
        const mon = new Date(base);
        mon.setUTCDate(base.getUTCDate() + diffToMon);
        const sun = new Date(mon);
        sun.setUTCDate(mon.getUTCDate() + 6);
        sun.setUTCHours(23, 59, 59, 999);
        return { rangeStart: mon, rangeEnd: sun };
      }
      case 'month': {
        const start = new Date(Date.UTC(base.getUTCFullYear(), base.getUTCMonth(), 1));
        const end = new Date(Date.UTC(base.getUTCFullYear(), base.getUTCMonth() + 1, 0, 23, 59, 59, 999));
        return { rangeStart: start, rangeEnd: end };
      }
      default: {
        const start = new Date(base);
        start.setUTCHours(0, 0, 0, 0);
        const end = new Date(base);
        end.setUTCHours(23, 59, 59, 999);
        return { rangeStart: start, rangeEnd: end };
      }
    }
  }

  async getBoard(query: DispatchQueryDto) {
    const date = query.date ?? new Date().toISOString().split('T')[0];
    const view = query.view ?? 'day';
    const includeCompleted = query.includeCompleted ?? false;
    const skillFilter = query.skills
      ? query.skills.split(',').map((s) => s.trim()).filter(Boolean)
      : undefined;

    const { rangeStart, rangeEnd } = this.buildDateRange(date, view);
    const phaseStatuses = includeCompleted ? ALL_PHASE_STATUSES : ACTIVE_PHASE_STATUSES;

    const [workers, phases, submittedCount, projectsWithoutPhases] = await Promise.all([
      this.prisma.worker.findMany({
        where: {
          available: true,
          ...(skillFilter?.length ? { skills: { hasSome: skillFilter } } : {}),
        },
        select: {
          id: true,
          skills: true,
          available: true,
          user: { select: { id: true, name: true, avatarUrl: true } },
        },
        orderBy: { user: { name: 'asc' } },
      }),

      this.prisma.projectPhase.findMany({
        where: {
          project: { status: { in: ACTIVE_PROJECT_STATUSES } },
          status: { in: phaseStatuses },
          OR: [
            // Unscheduled phases always appear
            { scheduledStartAt: null },
            // Phases that start within range
            { scheduledStartAt: { gte: rangeStart, lte: rangeEnd } },
            // Phases that overlap with range
            { scheduledStartAt: { lte: rangeEnd }, scheduledEndAt: { gte: rangeStart } },
          ],
        },
        include: {
          project: {
            select: {
              id: true,
              title: true,
              location: true,
              status: true,
              deadline: true,
              client: { select: { id: true, name: true } },
            },
          },
          assignedWorker: {
            select: {
              id: true,
              user: { select: { id: true, name: true, avatarUrl: true } },
            },
          },
        },
        orderBy: [{ scheduledStartAt: 'asc' }, { order: 'asc' }],
      }),

      this.prisma.project.count({ where: { status: 'draft' } }),

      this.prisma.project.findMany({
        where: {
          status: { in: ACTIVE_PROJECT_STATUSES },
          phases: { none: {} },
        },
        select: {
          id: true,
          title: true,
          location: true,
          status: true,
          deadline: true,
          client: { select: { id: true, name: true } },
        },
        orderBy: { title: 'asc' },
      }),
    ]);

    const phasesByWorker: Record<string, typeof phases> = {};
    const unassignedPhases: typeof phases = [];

    for (const phase of phases) {
      if (phase.assignedWorkerId) {
        if (!phasesByWorker[phase.assignedWorkerId]) {
          phasesByWorker[phase.assignedWorkerId] = [];
        }
        phasesByWorker[phase.assignedWorkerId].push(phase);
      } else {
        unassignedPhases.push(phase);
      }
    }

    return {
      workers,
      phasesByWorker,
      unassignedPhases,
      submittedCount,
      projectsWithoutPhases,
      meta: {
        date,
        view,
        rangeStart: rangeStart.toISOString(),
        rangeEnd: rangeEnd.toISOString(),
      },
    };
  }
}
