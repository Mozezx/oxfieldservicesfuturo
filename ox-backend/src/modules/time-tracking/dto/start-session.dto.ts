import { IsUUID, IsNumber, IsOptional, IsDateString, Min, Max } from 'class-validator';
import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';

export class StartSessionDto {
  @ApiProperty({ description: 'UUID gerado no device para idempotência' })
  @IsUUID()
  clientEventId: string;

  @ApiProperty({ description: 'Latitude atual do worker' })
  @IsNumber()
  @Min(-90)
  @Max(90)
  currentLatitude: number;

  @ApiProperty({ description: 'Longitude atual do worker' })
  @IsNumber()
  @Min(-180)
  @Max(180)
  currentLongitude: number;

  @ApiPropertyOptional({ description: 'Precisão do GPS em metros' })
  @IsOptional()
  @IsNumber()
  currentAccuracyM?: number;

  @ApiProperty({ description: 'Timestamp do evento no device (ISO8601)' })
  @IsDateString()
  occurredAt: string;
}
