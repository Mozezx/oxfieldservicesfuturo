import { Injectable } from '@nestjs/common';
import { PrismaService } from '../../prisma/prisma.service';

@Injectable()
export class StatsService {
  constructor(private prisma: PrismaService) {}

  async refresh(phaseId: string): Promise<void> {
    const [segAgg, geofencePauseCount] = await Promise.all([
      this.prisma.phaseTimeSegment.aggregate({
        where: { session: { phaseId }, endedAt: { not: null } },
        _sum: { durationMs: true },
      }),
      this.prisma.phaseTimeSegment.count({
        where: { session: { phaseId }, endReason: 'GEOFENCE_EXIT' },
      }),
    ]);

    const totalActiveMs = segAgg._sum.durationMs ?? 0n;

    await this.prisma.phaseTimeStats.upsert({
      where: { phaseId },
      create: { phaseId, totalActiveMs, geofencePauseCount },
      update: { totalActiveMs, geofencePauseCount },
    });
  }
}
