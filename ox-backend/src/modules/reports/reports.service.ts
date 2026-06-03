import { BadRequestException, Injectable, NotFoundException } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { InjectQueue } from '@nestjs/bull';
import type { Queue } from 'bull';
import { createClient, type SupabaseClient } from '@supabase/supabase-js';
import { ProjectsService } from '../projects/projects.service';
import { PrismaService } from '../../prisma/prisma.service';
import { CreateReportDto } from './dto/create-report.dto';
import { REPORT_GENERATION_QUEUE } from './reports.constants';
import type { ReportGenerationJobData } from './report-generation.job';

@Injectable()
export class ReportsService {
  private readonly supabase: SupabaseClient | null;

  constructor(
    private readonly prisma: PrismaService,
    private readonly projectsService: ProjectsService,
    private readonly config: ConfigService,
    @InjectQueue(REPORT_GENERATION_QUEUE)
    private readonly reportQueue: Queue<ReportGenerationJobData>,
  ) {
    const url = this.config.get<string>('SUPABASE_URL');
    const key =
      this.config.get<string>('SUPABASE_SERVICE_KEY') ??
      this.config.get<string>('SUPABASE_SERVICE_ROLE_KEY');
    this.supabase = url && key ? createClient(url, key) : null;
  }

  private reportsBucket(): string {
    return this.config.get<string>('REPORTS_STORAGE_BUCKET') ?? 'project-reports';
  }

  /** Caminho canónico no Storage (igual ao ReportProcessor). */
  reportStoragePath(report: {
    organizationId: string;
    projectId: string;
    id: string;
  }): string {
    return `orgs/${report.organizationId}/projects/${report.projectId}/${report.id}.pdf`;
  }

  storagePathFromPublicUrl(fileUrl: string): string | null {
    const bucket = this.reportsBucket();
    const marker = `/object/public/${bucket}/`;
    const i = fileUrl.indexOf(marker);
    if (i === -1) return null;
    try {
      return decodeURIComponent(fileUrl.slice(i + marker.length));
    } catch {
      return null;
    }
  }

  /**
   * URL para abrir o PDF: signed URL (1h) se o ficheiro existir no caminho canónico;
   * senão tenta o path guardado em fileUrl (relatórios antigos).
   */
  async resolveReportDownloadUrl(report: {
    organizationId: string;
    projectId: string;
    id: string;
    fileUrl?: string | null;
  }): Promise<string | null> {
    if (!this.supabase) return report.fileUrl?.trim() || null;

    const bucket = this.reportsBucket();
    const candidates = [
      this.reportStoragePath(report),
      report.fileUrl ? this.storagePathFromPublicUrl(report.fileUrl) : null,
    ].filter((p): p is string => !!p);

    const unique = [...new Set(candidates)];

    for (const path of unique) {
      const { data, error } = await this.supabase.storage
        .from(bucket)
        .createSignedUrl(path, 3600);
      if (!error && data?.signedUrl) {
        return data.signedUrl;
      }
    }

    return null;
  }

  async create(projectId: string, userKey: string, dto: CreateReportDto) {
    const { userId, organizationId } =
      await this.projectsService.ensureReportProjectAccess(projectId, userKey);

    const report = await this.prisma.projectReport.create({
      data: {
        projectId,
        organizationId,
        type: dto.type,
        fileUrl: '',
        generatedBy: userId,
      },
    });

    await this.reportQueue.add(
      {
        reportId: report.id,
        projectId,
        organizationId,
        type: dto.type,
      },
      {
        attempts: 2,
        backoff: { type: 'exponential', delay: 5000 },
        removeOnComplete: true,
      },
    );

    return { reportId: report.id };
  }

  async getStatus(projectId: string, reportId: string, userKey: string) {
    const { organizationId } =
      await this.projectsService.ensureReportProjectAccess(projectId, userKey);

    const report = await this.prisma.projectReport.findFirst({
      where: { id: reportId, projectId, organizationId },
    });

    if (!report) {
      throw new NotFoundException('Relatório não encontrado');
    }

    const out: {
      status: typeof report.status;
      fileUrl?: string;
      progress?: number | null;
    } = {
      status: report.status,
    };

    if (report.status === 'COMPLETED') {
      const downloadUrl = await this.resolveReportDownloadUrl(report);
      if (downloadUrl) out.fileUrl = downloadUrl;
    }
    if (report.progress != null) {
      out.progress = report.progress;
    }

    return out;
  }

  async listForProject(projectId: string, userKey: string) {
    const { organizationId } =
      await this.projectsService.ensureReportProjectAccess(projectId, userKey);

    const rows = await this.prisma.projectReport.findMany({
      where: { projectId, organizationId },
      orderBy: { generatedAt: 'desc' },
    });

    const userIds = [...new Set(rows.map((r) => r.generatedBy))];
    const users = await this.prisma.user.findMany({
      where: { id: { in: userIds } },
      select: { id: true, name: true, email: true },
    });
    const userById = new Map(users.map((u) => [u.id, u]));

    return rows.map((r) => {
      const u = userById.get(r.generatedBy);
      return {
        id: r.id,
        type: r.type,
        status: r.status,
        fileUrl: r.fileUrl || null,
        generatedAt: r.generatedAt.toISOString(),
        progress: r.progress,
        generatedBy: u
          ? { id: u.id, name: u.name, email: u.email }
          : { id: r.generatedBy, name: '—', email: null as string | null },
      };
    });
  }

  /**
   * Estado de um relatório para o agente admin — inclui markdown clicável quando COMPLETED.
   * Aceita reportId (de generate_report) ou só projectId (último relatório da obra).
   */
  async getReportForAgent(
    userKey: string,
    opts: { reportId?: string; projectId?: string },
  ) {
    const reportId = opts.reportId?.trim();
    const projectId = opts.projectId?.trim();

    if (!reportId && !projectId) {
      throw new BadRequestException('Indica reportId ou projectId.');
    }

    let report: {
      id: string;
      projectId: string;
      organizationId: string;
      status: string;
      progress: number | null;
      fileUrl: string;
    } | null = null;

    if (reportId) {
      const where: { id: string; projectId?: string } = { id: reportId };
      if (projectId) where.projectId = projectId;

      const row = await this.prisma.projectReport.findFirst({ where });
      if (!row) {
        throw new NotFoundException('Relatório não encontrado');
      }

      const { organizationId } =
        await this.projectsService.ensureReportProjectAccess(row.projectId, userKey);
      if (row.organizationId !== organizationId) {
        throw new NotFoundException('Relatório não encontrado');
      }
      report = row;
    } else if (projectId) {
      const { organizationId } =
        await this.projectsService.ensureReportProjectAccess(projectId, userKey);

      report = await this.prisma.projectReport.findFirst({
        where: { projectId, organizationId },
        orderBy: { generatedAt: 'desc' },
      });

      if (!report) {
        throw new NotFoundException('Nenhum relatório encontrado para esta obra.');
      }
    }

    if (!report) {
      throw new NotFoundException('Relatório não encontrado');
    }

    const downloadUrl =
      report.status === 'COMPLETED'
        ? await this.resolveReportDownloadUrl(report)
        : null;

    const base = {
      reportId: report.id,
      projectId: report.projectId,
      status: report.status,
      progress: report.progress,
      fileUrl: downloadUrl,
    };

    if (report.status === 'COMPLETED' && downloadUrl) {
      return {
        ...base,
        markdown: `[Abrir relatório](${downloadUrl})`,
      };
    }

    if (report.status === 'COMPLETED' && !downloadUrl) {
      return {
        ...base,
        markdown: null,
        message:
          'Relatório marcado como concluído, mas o PDF não está no Storage (caminho em falta ou Supabase local foi reiniciado). Pede para gerar o relatório outra vez.',
      };
    }

    if (report.status === 'PENDING') {
      const pct =
        report.progress != null ? ` (${report.progress}%)` : '';
      return {
        ...base,
        markdown: null,
        message: `Relatório em processamento${pct}. Usa get_report novamente dentro de momentos.`,
      };
    }

    if (report.status === 'FAILED') {
      return {
        ...base,
        markdown: null,
        message: 'A geração do relatório falhou. Podes pedir para gerar outro.',
      };
    }

    return base;
  }
}
