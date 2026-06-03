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

/**
 * Um card "registro" (worker removido da equipe) só aparece se o cronômetro foi
 * iniciado e acumulou mais que isto. Evita registros fantasma de atribuições que
 * foram criadas e desfeitas sem ninguém ter trabalhado de verdade.
 */
const RECORD_MIN_TRACKED_MS = 5 * 60 * 1000;

@Injectable()
export class DispatchService {
  constructor(private readonly prisma: PrismaService) {}

  /**
   * Constrói a janela [rangeStart, rangeEnd] em UTC, mas alinhada ao **dia local
   * do operador**. O front agenda as fases em hora local (o ISO salvo já é o
   * instante UTC equivalente) e as renderiza de volta com `getHours()` local; se
   * a janela fosse construída em UTC puro, fases perto da borda do dia (ou em
   * qualquer fuso ≠ UTC) cairiam fora do range no refetch e "voltariam para a
   * bandeja sozinhas". `tzOffsetMin` segue a convenção de `Date.getTimezoneOffset()`
   * (minutos que, somados à hora local, dão UTC; ex.: UTC+2 → -120).
   */
  private buildDateRange(
    dateStr: string,
    view: 'day' | 'week' | 'month',
    tzOffsetMin = 0,
  ) {
    const offsetMs = tzOffsetMin * 60_000;
    const [y, m, d] = dateStr.split('-').map(Number);

    // Instante UTC a partir de componentes de parede locais.
    const localInstant = (
      yy: number,
      mm: number,
      dd: number,
      hh = 0,
      mi = 0,
      ss = 0,
      ms = 0,
    ) => new Date(Date.UTC(yy, mm, dd, hh, mi, ss, ms) + offsetMs);

    switch (view) {
      case 'week': {
        // Semana começa na segunda-feira (dia local).
        const dow = new Date(Date.UTC(y, m - 1, d)).getUTCDay(); // 0=Dom, 1=Seg, ...
        const diffToMon = dow === 0 ? -6 : 1 - dow;
        const rangeStart = localInstant(y, m - 1, d + diffToMon, 0, 0, 0, 0);
        const rangeEnd = localInstant(y, m - 1, d + diffToMon + 6, 23, 59, 59, 999);
        return { rangeStart, rangeEnd };
      }
      case 'month': {
        const rangeStart = localInstant(y, m - 1, 1, 0, 0, 0, 0);
        // dia 0 do mês seguinte = último dia do mês corrente.
        const rangeEnd = localInstant(y, m, 0, 23, 59, 59, 999);
        return { rangeStart, rangeEnd };
      }
      default: {
        const rangeStart = localInstant(y, m - 1, d, 0, 0, 0, 0);
        const rangeEnd = localInstant(y, m - 1, d, 23, 59, 59, 999);
        return { rangeStart, rangeEnd };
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

    const { rangeStart, rangeEnd } = this.buildDateRange(date, view, query.tzOffset ?? 0);
    const phaseStatuses = includeCompleted ? ALL_PHASE_STATUSES : ACTIVE_PHASE_STATUSES;

    const [workers, phases, submittedCount, projectsWithoutPhases, crews, removedAssignments] = await Promise.all([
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
            // Fases sem worker formam o pool global da bandeja "Fases sem
            // worker" — sempre visíveis, independentemente da data selecionada.
            { assignedWorkerId: null },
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
          phaseAssignments: {
            where: { removedAt: null },
            select: {
              workerId: true,
              role: true,
              crewId: true,
              worker: { select: { user: { select: { id: true, name: true, avatarUrl: true } } } },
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

      // Buscar crews (para faixas do dispatch)
      this.prisma.crew.findMany({
        select: {
          id: true,
          name: true,
          members: {
            select: {
              workerId: true,
              worker: { select: { user: { select: { id: true, name: true, avatarUrl: true } } } },
            },
          },
        },
        orderBy: { name: 'asc' },
      }),

      // Removed assignments (para chips "registro" na faixa individual)
      this.prisma.phaseAssignment.findMany({
        where: {
          removedAt: { not: null },
          phase: { project: { status: { in: ACTIVE_PROJECT_STATUSES } } },
        },
        select: {
          phaseId: true,
          workerId: true,
          worker: { select: { user: { select: { id: true, name: true, avatarUrl: true } } } },
          phase: {
            select: {
              id: true,
              name: true,
              status: true,
              order: true,
              amount: true,
              scheduledStartAt: true,
              scheduledEndAt: true,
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
          },
        },
      }),
    ]);

    const phasesByWorker: Record<string, any[]> = {};
    const phasesByCrew: Record<string, any[]> = {};
    const unassignedPhases: any[] = [];

    for (const phase of phases) {
      const activeAssignments = (phase as any).phaseAssignments ?? [];
      const isTeam = activeAssignments.length > 1;
      const crewIds = [...new Set(activeAssignments.map((a: any) => a.crewId).filter(Boolean))] as string[];
      const crewId = crewIds[0] ?? null;

      // Enriquecer fase com campos de equipe
      const enrichedPhase = {
        ...phase,
        amount: Number(phase.amount),
        members: activeAssignments.map((a: any) => ({
          workerId: a.workerId,
          name: a.worker?.user?.name,
          avatarUrl: a.worker?.user?.avatarUrl,
          role: a.role,
        })),
        crewId,
        isTeam,
        record: false,
      };

      if (crewId) {
        // Phase belongs to a crew lane regardless of how many members are currently active
        if (!phasesByCrew[crewId]) phasesByCrew[crewId] = [];
        phasesByCrew[crewId].push(enrichedPhase);
      } else if (phase.assignedWorkerId) {
        if (!phasesByWorker[phase.assignedWorkerId]) phasesByWorker[phase.assignedWorkerId] = [];
        phasesByWorker[phase.assignedWorkerId].push(enrichedPhase);
      } else {
        unassignedPhases.push(enrichedPhase);
      }
    }

    // "Registro" só vale para quem REALMENTE rastreou tempo na fase. Sem este filtro,
    // toda atribuição removida (ex.: atribuir uma equipe e devolver a fase à bandeja
    // sem ninguém ter trabalhado) deixava um card fantasma "REG." que ia acumulando.
    const trackedTime = new Set<string>();
    if (removedAssignments.length > 0) {
      const sessions = await this.prisma.phaseTimeSession.findMany({
        where: {
          OR: removedAssignments.map((ra) => ({ phaseId: ra.phaseId, workerId: ra.workerId })),
          totalActiveMs: { gt: RECORD_MIN_TRACKED_MS },
        },
        select: { phaseId: true, workerId: true },
      });
      for (const s of sessions) trackedTime.add(`${s.phaseId}:${s.workerId}`);
    }

    // Adicionar fases "registro" (worker removido da equipe mas com tempo registrado)
    for (const ra of removedAssignments) {
      if (!ra.phase) continue;
      if (!trackedTime.has(`${ra.phaseId}:${ra.workerId}`)) continue;
      const recordPhase = {
        ...ra.phase,
        amount: Number((ra.phase as any).amount),
        members: [],
        crewId: null,
        isTeam: false,
        record: true,
        assignedWorkerId: ra.phase.assignedWorker?.id ?? null,
        assignedWorker: ra.phase.assignedWorker,
        phaseAssignments: [],
      };
      if (!phasesByWorker[ra.workerId]) phasesByWorker[ra.workerId] = [];
      // Evitar duplicata
      const alreadyIn = phasesByWorker[ra.workerId].some((p) => p.id === ra.phase!.id);
      if (!alreadyIn) phasesByWorker[ra.workerId].push(recordPhase);
    }

    return {
      workers,
      phasesByWorker,
      phasesByCrew,
      crews,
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
