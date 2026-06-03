import {
  BadRequestException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { EventEmitter2 } from '@nestjs/event-emitter';
import { PrismaService } from '../../prisma/prisma.service';
import { CacheService } from '../../cache/cache.service';
import { TimeTrackingService } from '../time-tracking/time-tracking.service';
import { PhaseAssignmentRole, ProjectStatus } from '@prisma/client';

const ASSIGNABLE_STATUSES: ProjectStatus[] = [
  'matched', 'contract_signed', 'active_escrow', 'in_execution', 'closing',
];

@Injectable()
export class PhaseAssignmentsService {
  constructor(
    private prisma: PrismaService,
    private timeTracking: TimeTrackingService,
    private eventEmitter: EventEmitter2,
    private cache: CacheService,
  ) {}

  /** Resolve userId → id interno */
  private async resolveUserId(userKey: string): Promise<string> {
    const u = await this.prisma.user.findFirst({
      where: { OR: [{ id: userKey }, { authId: userKey }] },
      select: { id: true },
    });
    if (!u) throw new ForbiddenException('Utilizador não encontrado.');
    return u.id;
  }

  private async assertProjectAssignable(projectId: string) {
    const p = await this.prisma.project.findUnique({ where: { id: projectId }, select: { status: true } });
    if (!p) throw new NotFoundException('Projeto não encontrado.');
    if (!ASSIGNABLE_STATUSES.includes(p.status)) {
      throw new BadRequestException(`Atribuições não permitidas no status ${p.status}.`);
    }
  }

  private async ensureProjectAssignment(projectId: string, workerId: string, adminUserId: string) {
    const existing = await this.prisma.projectAssignment.findFirst({
      where: { projectId, workerId, removedAt: null },
    });
    if (!existing) {
      await this.prisma.projectAssignment.create({
        data: { projectId, workerId, role: 'field_worker', assignedBy: adminUserId },
      });
    }
  }

  /** Atribui uma equipe inteira a uma fase. */
  async assignCrew(
    projectId: string,
    phaseId: string,
    dto: { crewId: string; leadWorkerId?: string; scheduledStartAt?: string | null; scheduledEndAt?: string | null },
    adminUserKey: string,
  ) {
    const adminUserId = await this.resolveUserId(adminUserKey);
    await this.assertProjectAssignable(projectId);

    const phase = await this.prisma.projectPhase.findFirst({
      where: { id: phaseId, projectId },
      select: { id: true, assignedWorkerId: true },
    });
    if (!phase) throw new NotFoundException('Fase não encontrada neste projeto.');

    const crew = await this.prisma.crew.findUnique({
      where: { id: dto.crewId },
      include: { members: { select: { workerId: true } } },
    });
    if (!crew) throw new NotFoundException('Equipe não encontrada.');

    const members = crew.members.map((m) => m.workerId);
    if (members.length === 0) throw new BadRequestException('Equipe sem membros.');

    const leadWorkerId = dto.leadWorkerId ?? members[0];
    if (!members.includes(leadWorkerId)) {
      throw new BadRequestException('leadWorkerId não pertence à equipe.');
    }

    return this.prisma.$transaction(async (tx) => {
      for (const workerId of members) {
        const isLead = workerId === leadWorkerId;
        const worker = await tx.worker.findUnique({ where: { id: workerId }, select: { available: true } });
        // Always assign the lead so the phaseAssignment row with crewId is guaranteed to exist;
        // skip other unavailable members (they can be added later when they become available).
        if (!worker?.available && !isLead) continue;

        await tx.phaseAssignment.upsert({
          where: { phaseId_workerId: { phaseId, workerId } },
          create: {
            phaseId,
            workerId,
            crewId: dto.crewId,
            role: isLead ? PhaseAssignmentRole.lead : PhaseAssignmentRole.member,
            assignedBy: adminUserId,
          },
          update: {
            removedAt: null,
            removedBy: null,
            crewId: dto.crewId,
            role: isLead ? PhaseAssignmentRole.lead : PhaseAssignmentRole.member,
          },
        });

        await this.ensureProjectAssignment(projectId, workerId, adminUserId);
        this.eventEmitter.emit('worker.assigned_to_project', { projectId, workerId });
      }

      const scheduleData: { scheduledStartAt?: Date; scheduledEndAt?: Date | null } = {};
      if (dto.scheduledStartAt) scheduleData.scheduledStartAt = new Date(dto.scheduledStartAt);
      if (dto.scheduledEndAt) scheduleData.scheduledEndAt = new Date(dto.scheduledEndAt);

      await tx.projectPhase.update({
        where: { id: phaseId },
        data: { assignedWorkerId: leadWorkerId, ...scheduleData },
      });

      return { assigned: members, leadWorkerId };
    }).then(async (result) => {
      await this.cache.invalidateByPrefix('projects:list:');
      return result;
    });
  }

  /** Adiciona um worker individual à fase. */
  async addMember(
    projectId: string,
    phaseId: string,
    dto: { workerId: string; role?: PhaseAssignmentRole },
    adminUserKey: string,
  ) {
    const adminUserId = await this.resolveUserId(adminUserKey);
    await this.assertProjectAssignable(projectId);

    const phase = await this.prisma.projectPhase.findFirst({
      where: { id: phaseId, projectId },
      select: { id: true, assignedWorkerId: true },
    });
    if (!phase) throw new NotFoundException('Fase não encontrada neste projeto.');

    const worker = await this.prisma.worker.findUnique({ where: { id: dto.workerId }, select: { id: true } });
    if (!worker) throw new NotFoundException('Worker não encontrado.');

    const role = dto.role ?? PhaseAssignmentRole.member;

    return this.prisma.$transaction(async (tx) => {
      await tx.phaseAssignment.upsert({
        where: { phaseId_workerId: { phaseId, workerId: dto.workerId } },
        create: { phaseId, workerId: dto.workerId, role, assignedBy: adminUserId },
        update: { removedAt: null, removedBy: null, role },
      });

      await this.ensureProjectAssignment(projectId, dto.workerId, adminUserId);

      // Se não há líder ainda, o primeiro membro vira líder
      const hasLead = await tx.phaseAssignment.findFirst({
        where: { phaseId, role: PhaseAssignmentRole.lead, removedAt: null },
      });
      if (!hasLead) {
        await tx.phaseAssignment.update({
          where: { phaseId_workerId: { phaseId, workerId: dto.workerId } },
          data: { role: PhaseAssignmentRole.lead },
        });
        await tx.projectPhase.update({ where: { id: phaseId }, data: { assignedWorkerId: dto.workerId } });
      }

      this.eventEmitter.emit('worker.assigned_to_project', { projectId, workerId: dto.workerId });
      await this.cache.invalidateByPrefix('projects:list:');

      return tx.phaseAssignment.findMany({
        where: { phaseId, removedAt: null },
        include: { worker: { include: { user: { select: { id: true, name: true, avatarUrl: true } } } } },
      });
    });
  }

  /** Soft-remove de um membro da fase. */
  async removeMember(
    projectId: string,
    phaseId: string,
    workerId: string,
    dto: { leadWorkerId?: string },
    adminUserKey: string,
  ) {
    const adminUserId = await this.resolveUserId(adminUserKey);

    const assignment = await this.prisma.phaseAssignment.findUnique({
      where: { phaseId_workerId: { phaseId, workerId } },
    });
    if (!assignment || assignment.removedAt) throw new NotFoundException('Membro não encontrado na fase.');

    const wasLead = assignment.role === PhaseAssignmentRole.lead;

    return this.prisma.$transaction(async (tx) => {
      // Fechar segmento aberto do worker
      await this.timeTracking.pauseWorkerSessionsForPhase(phaseId, workerId);

      await tx.phaseAssignment.update({
        where: { phaseId_workerId: { phaseId, workerId } },
        data: { removedAt: new Date(), removedBy: adminUserId },
      });

      if (wasLead) {
        // Promover próximo membro ativo (mais antigo), ou usar leadWorkerId se fornecido
        let newLeadId = dto.leadWorkerId;
        if (!newLeadId) {
          const next = await tx.phaseAssignment.findFirst({
            where: { phaseId, removedAt: null, workerId: { not: workerId } },
            orderBy: { assignedAt: 'asc' },
          });
          newLeadId = next?.workerId ?? undefined;
        }

        if (newLeadId) {
          await tx.phaseAssignment.update({
            where: { phaseId_workerId: { phaseId, workerId: newLeadId } },
            data: { role: PhaseAssignmentRole.lead },
          });
          await tx.projectPhase.update({ where: { id: phaseId }, data: { assignedWorkerId: newLeadId } });
        } else {
          // Último membro removido → fase volta ao pool
          await tx.projectPhase.update({ where: { id: phaseId }, data: { assignedWorkerId: null } });
        }
      }

      this.eventEmitter.emit('worker.removed_from_project', { projectId, workerId });
      await this.cache.invalidateByPrefix('projects:list:');

      return { removed: workerId, wasLead };
    });
  }

  /** Troca o líder da fase (transação atômica). */
  async setLead(
    projectId: string,
    phaseId: string,
    dto: { workerId: string },
    adminUserKey: string,
  ) {
    await this.resolveUserId(adminUserKey);

    const assignment = await this.prisma.phaseAssignment.findUnique({
      where: { phaseId_workerId: { phaseId, workerId: dto.workerId } },
    });
    if (!assignment || assignment.removedAt) {
      throw new BadRequestException('Worker não é membro ativo desta fase.');
    }

    return this.prisma.$transaction(async (tx) => {
      // Rebaixar líder atual
      await tx.phaseAssignment.updateMany({
        where: { phaseId, role: PhaseAssignmentRole.lead, removedAt: null },
        data: { role: PhaseAssignmentRole.member },
      });

      // Promover novo líder
      await tx.phaseAssignment.update({
        where: { phaseId_workerId: { phaseId, workerId: dto.workerId } },
        data: { role: PhaseAssignmentRole.lead },
      });

      // Espelhar em assignedWorkerId
      await tx.projectPhase.update({ where: { id: phaseId }, data: { assignedWorkerId: dto.workerId } });

      return tx.phaseAssignment.findMany({
        where: { phaseId, removedAt: null },
        include: { worker: { include: { user: { select: { id: true, name: true, avatarUrl: true } } } } },
      });
    }).then(async (result) => {
      await this.cache.invalidateByPrefix('projects:list:');
      return result;
    });
  }
}
