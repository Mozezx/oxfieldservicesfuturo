import { IsUUID, IsNumber, IsOptional, IsDateString, IsInt, IsString, IsBoolean } from 'class-validator';
import { Type } from 'class-transformer';
import { ValidateNested, ArrayMaxSize } from 'class-validator';
import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';

export class LocationPingDto {
  @ApiProperty()
  @IsUUID()
  clientEventId: string;

  @ApiProperty()
  @IsDateString()
  capturedAt: string;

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

  @ApiPropertyOptional()
  @IsOptional()
  @IsNumber()
  altitudeM?: number;

  @ApiPropertyOptional()
  @IsOptional()
  @IsNumber()
  headingDeg?: number;

  @ApiPropertyOptional()
  @IsOptional()
  @IsNumber()
  speedMps?: number;

  @ApiPropertyOptional()
  @IsOptional()
  @IsInt()
  batteryPct?: number;

  @ApiPropertyOptional({ description: 'still | walking | running | in_vehicle | unknown' })
  @IsOptional()
  @IsString()
  activity?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsBoolean()
  isForeground?: boolean;
}

export class LocationPingBatchDto {
  @ValidateNested({ each: true })
  @Type(() => LocationPingDto)
  @ArrayMaxSize(200)
  pings: LocationPingDto[];
}
