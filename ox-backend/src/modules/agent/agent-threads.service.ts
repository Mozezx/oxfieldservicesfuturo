import { Injectable, NotFoundException } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { PrismaService } from '../../prisma/prisma.service';

const MAX_TITLE = 60;

@Injectable()
export class AgentThreadsService {
  constructor(private readonly prisma: PrismaService) {}

  /** Lista (sem o corpo das mensagens) das conversas do utilizador, mais recente primeiro. */
  list(userId: string) {
    return this.prisma.agentThread.findMany({
      where: { userId },
      orderBy: { updatedAt: 'desc' },
      select: { id: true, title: true, createdAt: true, updatedAt: true },
    });
  }

  /** Conversa completa (com mensagens). Garante posse. */
  async get(userId: string, id: string) {
    const thread = await this.prisma.agentThread.findFirst({
      where: { id, userId },
    });
    if (!thread) throw new NotFoundException('Conversa não encontrada.');
    return thread;
  }

  async remove(userId: string, id: string) {
    const { count } = await this.prisma.agentThread.deleteMany({
      where: { id, userId },
    });
    if (count === 0) throw new NotFoundException('Conversa não encontrada.');
    return { ok: true };
  }

  /**
   * Cria ou atualiza a conversa com o array de mensagens corrente.
   * Quando `id` é omitido, cria uma nova (título derivado da 1.ª mensagem do utilizador).
   * Devolve sempre o id da thread persistida.
   */
  async upsert(
    userId: string,
    id: string | undefined,
    messages: unknown[],
  ): Promise<{ id: string; title: string }> {
    const data = messages as unknown as Prisma.InputJsonValue;

    if (id) {
      const existing = await this.prisma.agentThread.findFirst({
        where: { id, userId },
        select: { id: true, title: true },
      });
      if (!existing) throw new NotFoundException('Conversa não encontrada.');
      await this.prisma.agentThread.update({
        where: { id },
        data: { messages: data },
      });
      return { id: existing.id, title: existing.title };
    }

    const title = this.deriveTitle(messages);
    const created = await this.prisma.agentThread.create({
      data: { userId, title, messages: data },
      select: { id: true, title: true },
    });
    return created;
  }

  private deriveTitle(messages: unknown[]): string {
    const firstUser = messages.find(
      (m): m is { role: string; content?: unknown } =>
        !!m &&
        typeof m === 'object' &&
        (m as any).role === 'user' &&
        typeof (m as any).content === 'string',
    );
    const raw = (firstUser?.content as string | undefined)?.trim();
    if (!raw) return 'Nova conversa';
    const clean = raw.replace(/\s+/g, ' ');
    return clean.length <= MAX_TITLE ? clean : clean.slice(0, MAX_TITLE - 1) + '…';
  }
}
