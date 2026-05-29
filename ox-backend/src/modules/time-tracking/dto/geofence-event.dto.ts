import { IsUUID, IsNumber, IsOptional, IsDateString, IsEnum } from 'class-validator';
import { Type } from 'class-transformer';
import { ValidateNested, ArrayMaxSize } from 'class-validator';
import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { GeofenceEventKind } from '@prisma/client';

export class GeofenceEventItemDto {
  @ApiProperty({ enum: GeofenceEventKind })
  @IsEnum(GeofenceEventKind)
  kind: GeofenceEventKind;

  @ApiProperty()
  @IsNumber()
  latitude: number;

  @ApiProperty()
  @IsNumber()
  longitude: number;

  @ApiPropertyOptional()
  @IsOptional()
  @IsNumber()
  accuracyM?: number;

  @ApiProperty({ description: 'Timestamp do evento no device (ISO8601)' })
  @IsDateString()
  occurredAt: string;

  @ApiProperty({ description: 'UUID gerado no device para idempotência' })
  @IsUUID()
  clientEventId: string;
}

export class GeofenceEventBatchDto {
  @ValidateNested({ each: true })
  @Type(() => GeofenceEventItemDto)
  @ArrayMaxSize(50)
  events: GeofenceEventItemDto[];
}
