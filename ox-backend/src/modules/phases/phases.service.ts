import {
  Injectable,
  NotFoundException,
  BadRequestException,
  ForbiddenException,
  Logger,
} from '@nestjs/common';
import { EventEmitter2 } from '@nestjs/event-emitter';
import { PrismaService } from '../../prisma/prisma.service';
import { CacheService } from '../../cache/cache.service';
import { TimeTrackingService } from '../time-tracking/time-tracking.service';
import { UpdatePhaseStatusDto } from './dto/update-phase-status.dto';
import { UpdatePhaseDto } from './dto/update-phase.dto';
import { PhaseStatus } from '@prisma/client';

@Injectable()
export class PhasesService {
  private readonly logger = new Logger(PhasesService.name);

  constructor(
    private prisma: PrismaService,
    private eventEmitter: EventEmitter2,
    private timeTracking: TimeTrackingService,
    private cache: CacheService,
  ) {}

  /**
   * Retorna todas as fases de um projeto.
   * Com `assignedToMe` + worker: se alguma fase tiver `assignedWorkerId`,
   * devolve só fases atribuídas ao worker atual ou sem responsável (legado).
   * Se nenhuma fase tiver responsável, devolve todas (legado).
   */
  async findByProject(
    projectId: string,
    options?: { assignedToMe?: boolean; appUserId?: string },
  ) {
    const project = await this.prisma.project.findUnique({
      where: { id: projectId },
    });

    if (!project) {
      throw new NotFoundException('Projeto não encontrado');
    }

    const phases = await this.prisma.projectPhase.findMany({
      where: { projectId },
      orderBy: { order: 'asc' },
      include: {
        evidences: {
          select: {
            id: true,
            type: true,
            url: true,
            uploadedAt: true,
            uploadedBy: true,
            latitude: true,
            longitude: true,
            gpsAccuracy: true,
            capturedAt: true,
          },
        },
        assignedWorker: {
          select: {
            id: true,
            user: { select: { id: true, name: true, avatarUrl: true } },
          },
        },
      },
    });

    let mapped = phases.map((phase) => ({
      ...phase,
      amount: Number(phase.amount),
    }));

    let worker: { id: string } | null = null;
    if (options?.assignedToMe && options.appUserId) {
      worker = await this.prisma.worker.findUnique({
        where: { userId: options.appUserId },
        select: { id: true },
      });
      if (worker) {
        // Include phases where the worker is an active PhaseAssignment member
        const myPhaseIds = new Set(
          (
            await this.prisma.phaseAssignment.findMany({
              where: { workerId: worker.id, removedAt: null },
              select: { phaseId: true },
            })
          ).map((a) => a.phaseId),
        );

        const anyAssigned = mapped.some((p) => p.assignedWorkerId != null);
        if (anyAssigned || myPhaseIds.size > 0) {
          mapped = mapped.filter(
            (p) =>
              p.assignedWorkerId === worker!.id || myPhaseIds.has(p.id),
          );
        }
      }
    }

    // Enrich each phase with myRole and members from PhaseAssignment
    if (mapped.length > 0) {
      const phaseIds = mapped.map((p) => p.id);
      const assignments = await this.prisma.phaseAssignment.findMany({
        where: { phaseId: { in: phaseIds }, removedAt: null },
        select: {
          phaseId: true,
          workerId: true,
          role: true,
          worker: {
            select: {
              user: { select: { id: true, name: true, avatarUrl: true } },
            },
          },
        },
      });

      const assignmentsByPhase = new Map<string, typeof assignments>();
      for (const a of assignments) {
        if (!assignmentsByPhase.has(a.phaseId)) {
          assignmentsByPhase.set(a.phaseId, []);
        }
        assignmentsByPhase.get(a.phaseId)!.push(a);
      }

      const enriched = mapped.map((p) => {
        const phaseAssignments = assignmentsByPhase.get(p.id) ?? [];
        const myAssignment = worker
          ? phaseAssignments.find((a) => a.workerId === worker!.id)
          : null;
        return {
          ...p,
          myRole: myAssignment?.role ?? null,
          members: phaseAssignments.map((a) => ({
            workerId: a.workerId,
            name: a.worker?.user?.name ?? '',
            avatarUrl: a.worker?.user?.avatarUrl ?? null,
            role: a.role,
          })),
        };
      });

      return enriched;
    }

    return mapped;
  }

  /**
   * Retorna uma fase específica.
   */
  async findOne(id: string) {
    const phase = await this.prisma.projectPhase.findUnique({
      where: { id },
      include: {
        project: {
          select: { id: true, title: true, clientId: true, status: true },
        },
        evidences: {
          select: {
            id: true,
            type: true,
            url: true,
            uploadedAt: true,
            uploadedBy: true,
            latitude: true,
            longitude: true,
            gpsAccuracy: true,
            capturedAt: true,
          },
        },
        assignedWorker: {
          select: {
            id: true,
            user: { select: { id: true, name: true, avatarUrl: true } },
          },
        },
        checklists: {
          orderBy: { updatedAt: 'desc' },
          select: { source: true, items: true, updatedAt: true },
        },
      },
    });

    if (!phase) {
      throw new NotFoundException('Fase não encontrada');
    }

    const templateChecklist = phase.checklists.find((c) => c.source === 'template');
    const latestChecklist = phase.checklists[0];
    const checklistRaw = templateChecklist?.items ?? latestChecklist?.items ?? [];

    return {
      ...phase,
      amount: Number(phase.amount),
      checklistItems: this.normalizeChecklistItems(checklistRaw),
    };
  }

  private normalizeChecklistItems(
    raw: unknown,
  ): Array<{ label: string; requiresPhoto: boolean; order: number }> {
    if (!Array.isArray(raw)) return [];

    return raw
      .map((item, index) => {
        if (!item || typeof item !== 'object') return null;
        const entry = item as Record<string, unknown>;
        const label = String(entry.label ?? '').trim();
        if (!label) return null;
        const requiresPhoto = entry.requiresPhoto === true;
        const orderNum = Number(entry.order);
        const order = Number.isFinite(orderNum) ? orderNum : index + 1;
        return { label, requiresPhoto, order };
      })
      .filter((item): item is { label: string; requiresPhoto: boolean; order: number } => item !== null)
      .sort((a, b) => a.order - b.order);
  }

  /**
   * Atualiza o status de uma fase.
   * Transições: pending → in_progress → under_review → completed (ou under_review → in_progress em rejeição)
   */
  async updateStatus(id: string, userId: string, dto: UpdatePhaseStatusDto) {
    const phase = await this.prisma.projectPhase.findUnique({
      where: { id },
      include: {
        project: {
          select: {
            clientId: true,
            status: true,
            contract: { select: { workerId: true } },
          },
        },
      },
    });

    if (!phase) {
      throw new NotFoundException('Fase não encontrada');
    }

    const { status: newStatus } = dto;
    const currentStatus = phase.status;

    if (currentStatus === newStatus) {
      return {
        ...phase,
        amount: Number(phase.amount),
      };
    }

    if (!this.isValidPhaseTransition(currentStatus, newStatus)) {
      throw new BadRequestException(
        `Transição inválida: ${currentStatus} → ${newStatus}`,
      );
    }

    const user = await this.prisma.user.findUnique({
      where: { id: userId },
    });

    if (!user) {
      throw new ForbiddenException('Usuário não encontrado');
    }

    if (newStatus === 'in_progress' || newStatus === 'under_review') {
      if (user.role !== 'admin' && user.role !== 'inspector') {
        const worker = await this.prisma.worker.findUnique({ where: { userId } });
        if (!worker) throw new ForbiddenException('Worker não encontrado.');

        const isActiveMember = await this.prisma.phaseAssignment.findFirst({
          where: { phaseId: id, workerId: worker.id, removedAt: null },
        });

        // Fallback legado: contrato ou ProjectAssignment (fases sem PhaseAssignment ainda)
        const isContractWorker = phase.project.contract?.workerId === worker.id;
        const isProjectAssigned = await this.prisma.projectAssignment.findFirst({
          where: { projectId: phase.projectId, workerId: worker.id, removedAt: null },
        });

        if (!isActiveMember && !isContractWorker && !isProjectAssigned) {
          throw new ForbiddenException('Apenas membros da fase ou admin podem alterar o status.');
        }

        // Para under_review: apenas o líder (ou admin/inspector já tratado acima)
        if (newStatus === 'under_review') {
          const isLead = await this.prisma.phaseAssignment.findFirst({
            where: { phaseId: id, workerId: worker.id, role: 'lead', removedAt: null },
          });
          // Fallback legado: assignedWorkerId == worker.id
          const isAssignedWorker = phase.assignedWorkerId === worker.id;
          if (!isLead && !isAssignedWorker) {
            throw new ForbiddenException('Apenas o líder da fase pode submeter para revisão.');
          }
        }
      }
    }

    // Apenas inspector ou admin pode aprovar (under_review → completed)
    if (newStatus === 'completed') {
      if (user.role !== 'admin' && user.role !== 'inspector') {
        throw new ForbiddenException(
          'Apenas inspetor ou admin pode aprovar uma fase',
        );
      }
    }

    const updated = await this.prisma.projectPhase.update({
      where: { id },
      data: {
        status: newStatus,
        // Limpa o comentário de rejeição ao resubmeter
        ...(newStatus === 'under_review' ? { rejectionComment: null } : {}),
      },
    });

    if (currentStatus === 'pending' && newStatus === 'in_progress') {
      this.eventEmitter.emit('phase.started', { phaseId: id });
    }

    if (newStatus === 'under_review') {
      this.eventEmitter.emit('phase.under_review', {
        phaseId: id,
        projectId: phase.projectId,
      });
    }

    if (newStatus === 'completed') {
      this.eventEmitter.emit('phase.validated', {
        phaseId: id,
        projectId: phase.projectId,
      });
      await this.maybeAdvanceProjectToClosing(phase.projectId);
    }

    if (newStatus === 'under_review' || newStatus === 'completed') {
      await this.timeTracking.closeActiveSessions(id, 'PHASE_CLOSED').catch((err) => {
        this.logger.warn(`Falha ao fechar sessões de tempo da fase ${id}: ${err?.message}`);
      });
    }

    return {
      ...updated,
      amount: Number(updated.amount),
    };
  }

  /** Quando todas as fases estão `completed`, avança o projeto para `closing`. */
  private async maybeAdvanceProjectToClosing(projectId: string) {
    const phases = await this.prisma.projectPhase.findMany({
      where: { projectId },
      select: { status: true },
    });
    if (phases.length === 0) return;
    if (!phases.every((p) => p.status === 'completed')) return;

    const project = await this.prisma.project.findUnique({
      where: { id: projectId },
      select: { status: true },
    });
    if (!project) return;
    if (project.status === 'closing' || project.status === 'closed') return;

    const fromStatus = project.status;
    await this.prisma.project.update({
      where: { id: projectId },
      data: { status: 'closing' },
    });

    this.eventEmitter.emit('project.status_changed', {
      projectId,
      from: fromStatus,
      to: 'closing',
    });

    this.logger.log(`Projeto ${projectId} avançado para closing (todas as fases concluídas)`);
  }

  private isValidPhaseTransition(
    current: PhaseStatus,
    next: PhaseStatus,
  ): boolean {
    const transitions: Record<PhaseStatus, PhaseStatus[]> = {
      pending: ['in_progress'],
      in_progress: ['under_review'],
      under_review: ['completed', 'in_progress'],
      completed: [],
    };

    return transitions[current]?.includes(next) ?? false;
  }

  /** Adiciona uma fase a um projeto existente (admin only). */
  /** Fases de uma obra (com worker responsável e horário agendado) — leitura para o agente/UI. */
  async listForProject(projectId: string) {
    const phases = await this.prisma.projectPhase.findMany({
      where: { projectId },
      orderBy: { order: 'asc' },
      select: {
        id: true,
        name: true,
        order: true,
        amount: true,
        status: true,
        scheduledStartAt: true,
        scheduledEndAt: true,
        assignedWorker: {
          select: { id: true, user: { select: { name: true } } },
        },
      },
    });
    return phases.map((p) => ({
      phaseId: p.id,
      name: p.name,
      order: p.order,
      amount: Number(p.amount),
      status: p.status,
      assignedWorkerId: p.assignedWorker?.id ?? null,
      assignedWorkerName: p.assignedWorker?.user?.name ?? null,
      scheduledStartAt: p.scheduledStartAt,
      scheduledEndAt: p.scheduledEndAt,
    }));
  }

  async addPhaseToProject(
    projectId: string,
    dto: { name: string; order?: number; amount: number; checklist?: { label: string; requiresPhoto?: boolean; order?: number }[] },
  ) {
    const project = await this.prisma.project.findUnique({
      where: { id: projectId },
      include: { phases: { select: { order: true } } },
    });
    if (!project) throw new NotFoundException('Projeto não encontrado');

    const maxOrder = project.phases.reduce((m, p) => Math.max(m, p.order), 0);
    const order = dto.order ?? maxOrder + 1;

    const phase = await this.prisma.projectPhase.create({
      data: {
        projectId,
        name: dto.name,
        order,
        amount: dto.amount,
        ...(dto.checklist && dto.checklist.length > 0
          ? {
              checklists: {
                create: {
                  items: dto.checklist.map((item, idx) => ({
                    label: item.label,
                    requiresPhoto: item.requiresPhoto ?? false,
                    order: item.order ?? idx + 1,
                    done: false,
                  })),
                  source: 'manual',
                },
              },
            }
          : {}),
      },
      include: { checklists: true },
    });

    return { ...phase, amount: Number(phase.amount) };
  }

  /**
   * Atualiza metadados da fase (ex.: worker responsável).
   * Auto-cria ProjectAssignment se o worker ainda não estiver no projeto.
   * Auto-remove ProjectAssignment se o worker não tiver mais fases no projeto após desatribuição.
   */
  async updatePhaseForProject(
    projectId: string,
    phaseId: string,
    dto: UpdatePhaseDto,
    adminUserId: string,
  ) {
    const hasAssigned = Object.prototype.hasOwnProperty.call(dto, 'assignedWorkerId');
    const hasStart = Object.prototype.hasOwnProperty.call(dto, 'scheduledStartAt');
    const hasEnd = Object.prototype.hasOwnProperty.call(dto, 'scheduledEndAt');

    if (!hasAssigned && !hasStart && !hasEnd) {
      throw new BadRequestException('Nenhum campo para atualizar.');
    }

    const phase = await this.prisma.projectPhase.findFirst({
      where: { id: phaseId, projectId },
      select: { id: true, assignedWorkerId: true },
    });

    if (!phase) {
      throw new NotFoundException('Fase não encontrada neste projeto.');
    }

    const workerId = dto.assignedWorkerId;

    if (hasAssigned && workerId) {
      const worker = await this.prisma.worker.findUnique({
        where: { id: workerId },
        select: { id: true },
      });
      if (!worker) throw new NotFoundException('Worker não encontrado.');

      const existing = await this.prisma.projectAssignment.findFirst({
        where: { projectId, workerId, removedAt: null },
      });
      if (!existing) {
        await this.prisma.projectAssignment.create({
          data: { projectId, workerId, role: 'field_worker', assignedBy: adminUserId },
        });
      }
    }

    const updateData: Record<string, unknown> = {};
    if (hasAssigned) updateData.assignedWorkerId = workerId === null ? null : workerId;
    if (hasStart) updateData.scheduledStartAt = dto.scheduledStartAt ? new Date(dto.scheduledStartAt) : null;
    if (hasEnd) updateData.scheduledEndAt = dto.scheduledEndAt ? new Date(dto.scheduledEndAt) : null;

    const updated = await this.prisma.projectPhase.update({
      where: { id: phaseId },
      data: updateData,
      include: {
        evidences: {
          select: {
            id: true,
            type: true,
            url: true,
            uploadedAt: true,
            uploadedBy: true,
            latitude: true,
            longitude: true,
            gpsAccuracy: true,
            capturedAt: true,
          },
        },
        assignedWorker: {
          select: {
            id: true,
            user: { select: { id: true, name: true, avatarUrl: true } },
          },
        },
      },
    });

    // Sincronizar PhaseAssignment quando assignedWorkerId é setado via PATCH (caminho 1:1 legado)
    const oldWorkerId = phase.assignedWorkerId;
    // Membros (além do líder legado) que perderam a atribuição nesta operação —
    // usado para limpar o ProjectAssignment de quem ficou sem fases no projeto.
    const clearedMemberIds: string[] = [];
    if (hasAssigned) {
      if (workerId) {
        // Upsert do lead (soft-restore se existia removido)
        await this.prisma.phaseAssignment.upsert({
          where: { phaseId_workerId: { phaseId, workerId } },
          create: {
            phaseId,
            workerId,
            role: 'lead',
            assignedBy: adminUserId,
          },
          update: { role: 'lead', removedAt: null, removedBy: null },
        });
        // Rebaixar outros leads ativos
        await this.prisma.phaseAssignment.updateMany({
          where: { phaseId, role: 'lead', removedAt: null, workerId: { not: workerId } },
          data: { role: 'member' },
        });
      } else if (workerId === null) {
        // Desatribuir = tirar TODOS os membros ativos (não só o líder). Caso contrário
        // uma fase de equipe "volta" para a faixa da equipe porque ainda tem membros
        // ativos — virando um card fantasma que não sai da lane. Quem registrou tempo
        // real (> 5 min) vira "registro" (soft-remove, preserva o tempo); quem não
        // trabalhou é apagado de vez, sem deixar fantasma nem lixo acumulado.
        const RECORD_MIN_TRACKED_MS = 5 * 60 * 1000;
        const active = await this.prisma.phaseAssignment.findMany({
          where: { phaseId, removedAt: null },
          select: { workerId: true },
        });
        if (active.length > 0) {
          const workerIds = active.map((a) => a.workerId);
          clearedMemberIds.push(...workerIds);
          const tracked = await this.prisma.phaseTimeSession.findMany({
            where: { phaseId, workerId: { in: workerIds }, totalActiveMs: { gt: RECORD_MIN_TRACKED_MS } },
            select: { workerId: true },
          });
          const worked = new Set(tracked.map((s) => s.workerId));
          const toRecord = workerIds.filter((id) => worked.has(id));
          const toDelete = workerIds.filter((id) => !worked.has(id));
          if (toRecord.length > 0) {
            await this.prisma.phaseAssignment.updateMany({
              where: { phaseId, workerId: { in: toRecord }, removedAt: null },
              data: { removedAt: new Date(), removedBy: adminUserId },
            });
          }
          if (toDelete.length > 0) {
            await this.prisma.phaseAssignment.deleteMany({
              where: { phaseId, workerId: { in: toDelete }, removedAt: null },
            });
          }
        }
      }
    }

    // Converter fase de equipe → atribuição individual quando solicitado pelo
    // arrasto "faixa da equipe → worker" (BUG2): remover os demais membros e
    // limpar o vínculo de crew, para a fase sair da faixa da equipe e virar uma
    // atribuição individual do worker que recebeu o drop. Quem registrou tempo
    // real (> 5 min) vira "registro" (soft-remove); quem não trabalhou é apagado.
    if (hasAssigned && workerId && dto.clearCrew) {
      const RECORD_MIN_TRACKED_MS = 5 * 60 * 1000;
      const others = await this.prisma.phaseAssignment.findMany({
        where: { phaseId, removedAt: null, workerId: { not: workerId } },
        select: { workerId: true },
      });
      if (others.length > 0) {
        const otherIds = others.map((o) => o.workerId);
        await Promise.all(
          otherIds.map((id) =>
            this.timeTracking.pauseWorkerSessionsForPhase(phaseId, id).catch(() => undefined),
          ),
        );
        const tracked = await this.prisma.phaseTimeSession.findMany({
          where: { phaseId, workerId: { in: otherIds }, totalActiveMs: { gt: RECORD_MIN_TRACKED_MS } },
          select: { workerId: true },
        });
        const worked = new Set(tracked.map((s) => s.workerId));
        const toRecord = otherIds.filter((id) => worked.has(id));
        const toDelete = otherIds.filter((id) => !worked.has(id));
        if (toRecord.length > 0) {
          await this.prisma.phaseAssignment.updateMany({
            where: { phaseId, workerId: { in: toRecord }, removedAt: null },
            data: { removedAt: new Date(), removedBy: adminUserId },
          });
        }
        if (toDelete.length > 0) {
          await this.prisma.phaseAssignment.deleteMany({
            where: { phaseId, workerId: { in: toDelete }, removedAt: null },
          });
        }
      }
      // O worker que fica deixa de pertencer à equipe nesta fase.
      await this.prisma.phaseAssignment.updateMany({
        where: { phaseId, workerId, removedAt: null },
        data: { crewId: null, role: 'lead' },
      });
    }

    // Quando o admin troca (ou remove) o worker da fase, qualquer segmento de
    // tempo que o worker anterior ainda tenha aberto precisa ser fechado —
    // caso contrário o app dele continuaria acumulando tempo numa fase que já
    // não é responsabilidade dele, e o painel admin ficaria a alternar
    // `isRunning` entre as duas sessões ACTIVE. Mantemos a sessão ACTIVE (sem
    // segmento aberto) para o caso de reatribuição inversa: o tempo
    // acumulado dele fica preservado e ele retoma de onde parou.
    if (hasAssigned && oldWorkerId && oldWorkerId !== workerId) {
      await this.timeTracking
        .pauseWorkerSessionsForPhase(phaseId, oldWorkerId)
        .catch((err) => {
          this.logger.warn(
            `Falha ao pausar sessões de tempo do worker ${oldWorkerId} na fase ${phaseId}: ${err?.message}`,
          );
        });
    }

    // Auto-remove ProjectAssignment de quem ficou sem fases neste projeto.
    // Cobre o líder legado (oldWorkerId) E os demais membros da equipe que
    // foram limpos ao devolver a fase à bandeja — caso contrário esses membros
    // mantinham o ProjectAssignment, o projeto continuava na lista deles e a
    // fase (agora sem responsável) reaparecia via fallback "mostrar todas".
    if (hasAssigned && workerId === null) {
      const candidates = new Set<string>(clearedMemberIds);
      if (oldWorkerId) candidates.add(oldWorkerId);
      for (const candidateId of candidates) {
        // Tem fase como responsável legado (assignedWorkerId) ou como membro ativo?
        const [legacyPhases, activeMember] = await Promise.all([
          this.prisma.projectPhase.count({
            where: { projectId, assignedWorkerId: candidateId, id: { not: phaseId } },
          }),
          this.prisma.phaseAssignment.count({
            where: {
              workerId: candidateId,
              removedAt: null,
              phase: { projectId, id: { not: phaseId } },
            },
          }),
        ]);
        if (legacyPhases === 0 && activeMember === 0) {
          await this.prisma.projectAssignment.updateMany({
            where: { projectId, workerId: candidateId, removedAt: null },
            data: { removedAt: new Date(), removedBy: adminUserId },
          });
          this.eventEmitter.emit('worker.removed_from_project', { projectId, workerId: candidateId });
        }
      }
    }

    if (hasAssigned && workerId && workerId !== oldWorkerId) {
      // Notify old worker if being replaced
      if (oldWorkerId) {
        this.eventEmitter.emit('worker.removed_from_project', { projectId, workerId: oldWorkerId });
      }
      this.eventEmitter.emit('worker.assigned_to_project', { projectId, workerId });
      await this.cache.invalidateByPrefix('projects:list:');
    } else if (hasAssigned && workerId === null && oldWorkerId) {
      await this.cache.invalidateByPrefix('projects:list:');
    }

    return {
      ...updated,
      amount: Number(updated.amount),
    };
  }
}
