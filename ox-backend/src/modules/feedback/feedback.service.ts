import {
  ForbiddenException,
  Injectable,
  InternalServerErrorException,
  Logger,
  NotFoundException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { createClient, SupabaseClient } from '@supabase/supabase-js';
import OpenAI from 'openai';
import { PrismaService } from '../../prisma/prisma.service';
import { CreateFeedbackDto } from './dto/create-feedback.dto';
import { UpdateFeedbackDto } from './dto/update-feedback.dto';

const FEEDBACK_BUCKET = 'feedback';

/** Taxonomia de temas (PT). A IA escolhe um; o operador pode editar depois. */
export const FEEDBACK_THEMES = [
  'Navegação',
  'Visual / Layout',
  'Funcionalidade',
  'Desempenho',
  'Conteúdo / Texto',
  'Acessibilidade',
  'Outro',
] as const;

const VALID_STATUS = ['open', 'planned', 'done', 'dismissed'];

@Injectable()
export class FeedbackService {
  private readonly log = new Logger(FeedbackService.name);
  private readonly supabase: SupabaseClient = createClient(
    process.env.SUPABASE_URL!,
    process.env.SUPABASE_SERVICE_KEY!,
  );
  private readonly openai: OpenAI;
  private readonly classifyModel: string;
  private bucketReady?: Promise<void>;

  constructor(
    private readonly prisma: PrismaService,
    private readonly config: ConfigService,
  ) {
    this.openai = new OpenAI({
      apiKey: this.config.get<string>('OPENAI_API_KEY') ?? 'missing',
      baseURL: this.config.get<string>('OPENAI_BASE_URL') || undefined,
    });
    // Classificação leve → modelo barato por defeito.
    this.classifyModel =
      this.config.get<string>('OPENAI_FEEDBACK_MODEL') ?? 'gpt-4o-mini';
  }

  private async resolveUserId(userKey: string): Promise<string> {
    const key = userKey?.trim();
    if (!key) throw new ForbiddenException('Sessão inválida.');
    const u = await this.prisma.user.findFirst({
      where: { OR: [{ id: key }, { authId: key }] },
      select: { id: true },
    });
    if (!u) throw new ForbiddenException('Utilizador não encontrado.');
    return u.id;
  }

  private async getUserOrganizationIds(userId: string): Promise<string[]> {
    const ms = await this.prisma.organizationMember.findMany({
      where: { userId },
      select: { organizationId: true },
    });
    return ms.map((m) => m.organizationId);
  }

  private async getAdminOrgId(userId: string): Promise<string | null> {
    const m = await this.prisma.organizationMember.findFirst({
      where: { userId, role: 'admin' },
      orderBy: { joinedAt: 'asc' },
      select: { organizationId: true },
    });
    return m?.organizationId ?? null;
  }

  /**
   * Workers não entram em `OrganizationMember` — pertencem à org através da crew.
   * Deriva a org pela crew mais recente do worker para o feedback aterrar no
   * quadro do admin dessa org.
   */
  private async getWorkerOrgId(userId: string): Promise<string | null> {
    const cm = await this.prisma.crewMember.findFirst({
      where: { worker: { userId } },
      orderBy: { addedAt: 'desc' },
      select: { crew: { select: { organizationId: true } } },
    });
    return cm?.crew?.organizationId ?? null;
  }

  /** Cria o bucket público `feedback` se ainda não existir (idempotente). */
  private async ensureBucket(): Promise<void> {
    if (!this.bucketReady) {
      this.bucketReady = (async () => {
        const { data } = await this.supabase.storage.getBucket(FEEDBACK_BUCKET);
        if (data) return;
        const { error } = await this.supabase.storage.createBucket(FEEDBACK_BUCKET, {
          public: true,
          fileSizeLimit: 15 * 1024 * 1024,
        });
        if (error && !/already exists/i.test(error.message)) {
          this.log.warn(`Falha ao criar bucket ${FEEDBACK_BUCKET}: ${error.message}`);
        }
      })().catch((e) => {
        this.bucketReady = undefined;
        this.log.warn(`ensureBucket: ${e instanceof Error ? e.message : e}`);
      });
    }
    return this.bucketReady;
  }

  private async uploadPng(
    orgKey: string,
    file: Express.Multer.File,
    kind: 'shot' | 'draw',
  ): Promise<string> {
    await this.ensureBucket();
    const safe = (orgKey || 'shared').replace(/[^a-zA-Z0-9_-]/g, '_');
    const path = `${safe}/${Date.now()}-${Math.random()
      .toString(36)
      .slice(2, 8)}-${kind}.png`;
    const { error } = await this.supabase.storage
      .from(FEEDBACK_BUCKET)
      .upload(path, file.buffer, {
        contentType: file.mimetype || 'image/png',
        cacheControl: 'public, max-age=31536000, immutable',
      });
    if (error) {
      throw new InternalServerErrorException(
        `Falha no upload do feedback: ${error.message}`,
      );
    }
    const {
      data: { publicUrl },
    } = this.supabase.storage.from(FEEDBACK_BUCKET).getPublicUrl(path);
    return publicUrl;
  }

  /**
   * Classifica o tema do feedback com uma chamada leve e isolada (não toca no chat).
   * Devolve sempre um tema válido — em caso de erro/sem chave, cai para "Outro".
   */
  private async classifyTheme(input: {
    note: string;
    elementLabel?: string;
    pageUrl?: string;
  }): Promise<string> {
    if (!this.config.get<string>('OPENAI_API_KEY')) return 'Outro';
    try {
      const completion = await this.openai.chat.completions.create({
        model: this.classifyModel,
        temperature: 0,
        max_tokens: 16,
        messages: [
          {
            role: 'system',
            content: `Classificas feedback de UI numa única categoria. Responde APENAS com uma destas opções, exatamente: ${FEEDBACK_THEMES.join(' | ')}.`,
          },
          {
            role: 'user',
            content: [
              `Nota: ${input.note}`,
              input.elementLabel ? `Elemento: ${input.elementLabel}` : '',
              input.pageUrl ? `Página: ${input.pageUrl}` : '',
            ]
              .filter(Boolean)
              .join('\n'),
          },
        ],
      });
      const raw = (completion.choices[0]?.message?.content ?? '').trim();
      const match = FEEDBACK_THEMES.find(
        (th) => th.toLowerCase() === raw.toLowerCase(),
      );
      return match ?? 'Outro';
    } catch (err) {
      this.log.warn(
        `classifyTheme falhou: ${err instanceof Error ? err.message : err}`,
      );
      return 'Outro';
    }
  }

  async create(
    userKey: string,
    dto: CreateFeedbackDto,
    files?: { screenshot?: Express.Multer.File; annotation?: Express.Multer.File },
  ) {
    const userId = await this.resolveUserId(userKey);
    // Admins têm uma org onde são admin; trabalhadores (sem org de admin) caem
    // para a 1.ª org de que são membros, para o feedback aterrar no quadro dessa org.
    let organizationId = await this.getAdminOrgId(userId);
    if (!organizationId) {
      const memberOrgs = await this.getUserOrganizationIds(userId);
      organizationId = memberOrgs[0] ?? null;
    }
    // Workers não são OrganizationMembers: derivam a org pela crew.
    if (!organizationId) {
      organizationId = await this.getWorkerOrgId(userId);
    }
    const orgKey = organizationId ?? userId;

    const theme =
      dto.theme?.trim() ||
      (await this.classifyTheme({
        note: dto.note,
        elementLabel: dto.elementLabel,
        pageUrl: dto.pageUrl,
      }));

    let screenshotUrl: string | undefined;
    let annotationUrl: string | undefined;
    if (files?.screenshot) {
      screenshotUrl = await this.uploadPng(orgKey, files.screenshot, 'shot');
    }
    if (files?.annotation) {
      annotationUrl = await this.uploadPng(orgKey, files.annotation, 'draw');
    }

    return this.prisma.feedback.create({
      data: {
        userId,
        organizationId,
        theme,
        note: dto.note.trim(),
        pageUrl: dto.pageUrl,
        elementSelector: dto.elementSelector,
        elementLabel: dto.elementLabel,
        screenshotUrl,
        annotationUrl,
      },
    });
  }

  /** Lista o feedback da(s) org(s) do operador, por tema e cronológico (recente primeiro). */
  async list(
    userKey: string,
    filters?: { theme?: string; status?: string },
  ) {
    const userId = await this.resolveUserId(userKey);
    const orgIds = await this.getUserOrganizationIds(userId);

    return this.prisma.feedback.findMany({
      where: {
        // Vê o feedback das suas orgs + o próprio feedback sem org.
        OR: [
          ...(orgIds.length ? [{ organizationId: { in: orgIds } }] : []),
          { userId, organizationId: null },
        ],
        ...(filters?.theme ? { theme: filters.theme } : {}),
        ...(filters?.status ? { status: filters.status } : {}),
      },
      orderBy: [{ theme: 'asc' }, { createdAt: 'desc' }],
      include: {
        user: { select: { id: true, name: true, avatarUrl: true } },
      },
    });
  }

  async update(id: string, userKey: string, dto: UpdateFeedbackDto) {
    const fb = await this.assertAccess(id, userKey);
    if (dto.status && !VALID_STATUS.includes(dto.status)) {
      throw new ForbiddenException(`Status inválido: ${dto.status}`);
    }
    return this.prisma.feedback.update({
      where: { id: fb.id },
      data: {
        ...(dto.theme !== undefined ? { theme: dto.theme.trim() || 'Outro' } : {}),
        ...(dto.status !== undefined ? { status: dto.status } : {}),
        ...(dto.note !== undefined ? { note: dto.note.trim() } : {}),
      },
    });
  }

  async remove(id: string, userKey: string) {
    const fb = await this.assertAccess(id, userKey);
    for (const url of [fb.screenshotUrl, fb.annotationUrl]) {
      const path = this.extractPath(url);
      if (path) await this.supabase.storage.from(FEEDBACK_BUCKET).remove([path]);
    }
    await this.prisma.feedback.delete({ where: { id: fb.id } });
    return { deleted: true };
  }

  /** Garante que o operador pode ver/editar este feedback (mesma org ou autor). */
  private async assertAccess(id: string, userKey: string) {
    const userId = await this.resolveUserId(userKey);
    const orgIds = await this.getUserOrganizationIds(userId);
    const fb = await this.prisma.feedback.findUnique({ where: { id } });
    if (!fb) throw new NotFoundException('Feedback não encontrado.');
    const sameOrg = fb.organizationId && orgIds.includes(fb.organizationId);
    if (!sameOrg && fb.userId !== userId) {
      throw new ForbiddenException('Sem acesso a este feedback.');
    }
    return fb;
  }

  private extractPath(url: string | null): string | null {
    if (!url) return null;
    try {
      return (
        new URL(url).pathname.split(`/object/public/${FEEDBACK_BUCKET}/`)[1] ?? null
      );
    } catch {
      return null;
    }
  }
}
