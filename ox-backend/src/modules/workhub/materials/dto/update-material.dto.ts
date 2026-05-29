import { PartialType } from '@nestjs/swagger';
import { IsBoolean, IsInt, IsOptional, Min } from 'class-validator';
import { CreateMaterialDto } from './create-material.dto';

export class UpdateMaterialDto extends PartialType(CreateMaterialDto) {}

export class UpdateStockDto {
  @IsInt()
  @Min(0)
  stock: number;

  @IsOptional()
  @IsBoolean()
  active?: boolean;
}
