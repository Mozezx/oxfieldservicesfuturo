import { Module } from '@nestjs/common';
import { SuppliersController } from './suppliers.controller';
import { SuppliersService } from './suppliers.service';
import { PrismaModule } from '../../../prisma/prisma.module';
import { RolesGuard } from '../../../common/guards/roles.guard';

@Module({
  imports: [PrismaModule],
  controllers: [SuppliersController],
  providers: [SuppliersService, RolesGuard],
  exports: [SuppliersService],
})
export class SuppliersModule {}
