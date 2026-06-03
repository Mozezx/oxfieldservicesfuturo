import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { IsNotEmpty, IsOptional, IsString, MaxLength } from 'class-validator';

export class CreateFeedbackDto {
  @ApiProperty({ description: 'A opinião / nota do operador.' })
  @IsString()
  @IsNotEmpty()
  @MaxLength(4000)
  note: string;

  @ApiPropertyOptional({
    description: 'Tema. Omitido → classificado por IA (e editável depois).',
  })
  @IsOptional()
  @IsString()
  @MaxLength(80)
  theme?: string;

  @ApiPropertyOptional({ description: 'URL/pathname da página de origem.' })
  @IsOptional()
  @IsString()
  pageUrl?: string;

  @ApiPropertyOptional({ description: 'Seletor CSV do elemento escolhido.' })
  @IsOptional()
  @IsString()
  elementSelector?: string;

  @ApiPropertyOptional({ description: 'Rótulo legível do elemento escolhido.' })
  @IsOptional()
  @IsString()
  @MaxLength(200)
  elementLabel?: string;
}
