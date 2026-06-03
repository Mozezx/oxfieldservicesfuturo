import { Injectable } from '@nestjs/common';
import { PrismaService } from '../../prisma/prisma.service';

@Injectable()
export class StatsService {
  constructor(private prisma: PrismaService) {}

  async refresh(phaseId: string): Promise<void> {
    const segments = await this.prisma.phaseTimeSegment.findMany({
      where: { session: { phaseId }, endedAt: { not: null } },
      select: {
        startedAt: true,
        endedAt: true,
        durationMs: true,
        session: { select: { workerId: true } },
      },
      orderBy: { startedAt: 'asc' },
    });

    // (a) horas-homem = soma de todas as durações (comportamento anterior, agora separado)
    const laborSumMs = segments.reduce(
      (acc, s) => acc + (s.durationMs ?? 0n),
      0n,
    );

    // (b) wall-clock = união de intervalos entre TODAS as sessões (não infla com N workers)
    let wallClockMs = 0n;
    let curStart: number | null = null;
    let curEnd = 0;
    for (const s of segments) {
      const a = s.startedAt.getTime();
      const b = s.endedAt!.getTime();
      if (curStart === null) {
        curStart = a;
        curEnd = b;
        continue;
      }
      if (a <= curEnd) {
        curEnd = Math.max(curEnd, b);
      } else {
        wallClockMs += BigInt(curEnd - curStart);
        curStart = a;
        curEnd = b;
      }
    }
    if (curStart !== null) {
      wallClockMs += BigInt(curEnd - curStart);
    }

    const activeWorkerCount = new Set(segments.map((s) => s.session.workerId))
      .size;

    const geofencePauseCount = await this.prisma.phaseTimeSegment.count({
      where: { session: { phaseId }, endReason: 'GEOFENCE_EXIT' },
    });

    await this.prisma.phaseTimeStats.upsert({
      where: { phaseId },
      create: {
        phaseId,
        totalActiveMs: wallClockMs,
        laborSumMs,
        activeWorkerCount,
        geofencePauseCount,
      },
      update: {
        totalActiveMs: wallClockMs,
        laborSumMs,
        activeWorkerCount,
        geofencePauseCount,
      },
    });
  }
}
