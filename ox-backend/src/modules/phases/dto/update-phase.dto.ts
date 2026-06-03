import { ApiPropertyOptional } from '@nestjs/swagger';
import {
  IsBoolean,
  IsOptional,
  IsUUID,
  IsDateString,
  IsString,
  MaxLength,
  MinLength,
  ValidateIf,
} from 'class-validator';

export class UpdatePhaseDto {
  @ApiPropertyOptional({
    description: 'Worker responsável pela fase. Um ProjectAssignment será criado automaticamente se necessário. null remove.',
    nullable: true,
  })
  @IsOptional()
  @ValidateIf((_, v) => v !== null && v !== undefined)
  @IsUUID()
  assignedWorkerId?: string | null;

  @ApiPropertyOptional({ description: 'Novo nome da fase.' })
  @IsOptional()
  @IsString()
  @MinLength(1)
  @MaxLength(200)
  name?: string;

  @ApiPropertyOptional({
    description:
      'Mover a fase para outra obra (UUID da obra de destino). A fase passa para o fim da ordem da obra de destino.',
  })
  @IsOptional()
  @IsUUID()
  projectId?: string;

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

  @ApiPropertyOptional({
    description:
      'Quando true junto de assignedWorkerId, desfaz a equipe da fase (remove demais membros e limpa o vínculo de crew), tornando-a uma atribuição individual.',
  })
  @IsOptional()
  @IsBoolean()
  clearCrew?: boolean;
}
