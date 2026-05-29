import { ApiPropertyOptional } from '@nestjs/swagger';
import { IsOptional, IsUUID, IsDateString, ValidateIf } from 'class-validator';

export class UpdatePhaseDto {
  @ApiPropertyOptional({
    description:
      'Worker responsável pela fase. Um ProjectAssignment será criado automaticamente se necessário. null remove.',
    nullable: true,
  })
  @IsOptional()
  @ValidateIf((_, v) => v !== null && v !== undefined)
  @IsUUID()
  assignedWorkerId?: string | null;

  @ApiPropertyOptional({
    description: 'Início planejado da fase (ISO 8601). null remove.',
    nullable: true,
  })
  @IsOptional()
  @ValidateIf((_, v) => v !== null && v !== undefined)
  @IsDateString()
  scheduledStartAt?: string | null;

  @ApiPropertyOptional({
    description: 'Fim planejado da fase (ISO 8601). null remove.',
    nullable: true,
  })
  @IsOptional()
  @ValidateIf((_, v) => v !== null && v !== undefined)
  @IsDateString()
  scheduledEndAt?: string | null;
}
