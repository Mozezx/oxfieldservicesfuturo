import { IsEnum, IsOptional } from 'class-validator';
import { ApiPropertyOptional } from '@nestjs/swagger';
import { PhaseTimeSegmentReason } from '@prisma/client';

export class CloseSessionDto {
  @ApiPropertyOptional({ enum: PhaseTimeSegmentReason, default: PhaseTimeSegmentReason.PHASE_CLOSED })
  @IsOptional()
  @IsEnum(PhaseTimeSegmentReason)
  reason?: PhaseTimeSegmentReason;
}
