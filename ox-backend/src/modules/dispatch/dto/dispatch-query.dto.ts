import { ApiPropertyOptional } from '@nestjs/swagger';
import { IsOptional, IsDateString, IsIn, IsBoolean, IsInt, Min, Max } from 'class-validator';
import { Transform } from 'class-transformer';

export class DispatchQueryDto {
  @ApiPropertyOptional({ description: 'Data base no formato YYYY-MM-DD. Padrão: hoje.' })
  @IsOptional()
  @IsDateString()
  date?: string;

  @ApiPropertyOptional({ enum: ['day', 'week', 'month'], default: 'day' })
  @IsOptional()
  @IsIn(['day', 'week', 'month'])
  view?: 'day' | 'week' | 'month';

  @ApiPropertyOptional({ description: 'Incluir fases concluídas no board.', default: false })
  @IsOptional()
  @Transform(({ value }) => value === 'true' || value === true)
  @IsBoolean()
  includeCompleted?: boolean;

  @ApiPropertyOptional({ description: 'Filtrar por skill dos workers (separado por vírgula).' })
  @IsOptional()
  skills?: string;

  @ApiPropertyOptional({
    description:
      'Offset de fuso do cliente em minutos (convenção Date.getTimezoneOffset(): minutos que somados à hora local dão UTC). Alinha a janela do board ao dia local do operador. Padrão: 0 (UTC).',
  })
  @IsOptional()
  @Transform(({ value }) =>
    value === undefined || value === null || value === '' ? undefined : Number(value),
  )
  @IsInt()
  @Min(-840)
  @Max(840)
  tzOffset?: number;
}
