import { IsUUID, IsNumber, IsOptional, IsDateString, IsEnum } from 'class-validator';
import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { PhaseTimeSegmentReason } from '@prisma/client';

export class AppendSegmentDto {
  @ApiPropertyOptional({ description: 'ID do segmento a fechar. Omitir para abrir novo segmento.' })
  @IsOptional()
  @IsUUID()
  segmentId?: string;

  @ApiProperty({ description: 'UUID gerado no device para idempotência' })
  @IsUUID()
  clientEventId: string;

  @ApiProperty({ description: 'Timestamp do evento no device (ISO8601)' })
  @IsDateString()
  occurredAt: string;

  @ApiProperty({ enum: PhaseTimeSegmentReason })
  @IsEnum(PhaseTimeSegmentReason)
  reason: PhaseTimeSegmentReason;

  @ApiPropertyOptional()
  @IsOptional()
  @IsNumber()
  latitude?: number;

  @ApiPropertyOptional()
  @IsOptional()
  @IsNumber()
  longitude?: number;

  @ApiPropertyOptional()
  @IsOptional()
  @IsNumber()
  accuracyM?: number;
}
