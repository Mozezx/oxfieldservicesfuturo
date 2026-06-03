import { ApiPropertyOptional } from '@nestjs/swagger';
import { IsIn, IsOptional, IsString, MaxLength } from 'class-validator';

export class UpdateFeedbackDto {
  @ApiPropertyOptional({ description: 'Novo tema (editável pelo operador).' })
  @IsOptional()
  @IsString()
  @MaxLength(80)
  theme?: string;

  @ApiPropertyOptional({ enum: ['open', 'planned', 'done', 'dismissed'] })
  @IsOptional()
  @IsIn(['open', 'planned', 'done', 'dismissed'])
  status?: string;

  @ApiPropertyOptional({ description: 'Texto da nota.' })
  @IsOptional()
  @IsString()
  @MaxLength(4000)
  note?: string;
}
