import { IsString, MinLength } from 'class-validator';
import { ApiProperty } from '@nestjs/swagger';

export class ChangePasswordDto {
  @ApiProperty({ description: 'Senha atual' })
  @IsString()
  current: string;

  @ApiProperty({ description: 'Nova senha (mín. 8 caracteres)' })
  @IsString()
  @MinLength(8)
  next: string;
}
