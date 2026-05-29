import { Module } from '@nestjs/common';
import { PrismaModule } from '../../prisma/prisma.module';
import { ToolsController } from './tools.controller';
import { ToolsService } from './tools.service';
import { RequisitionsController } from './requisitions.controller';
import { RequisitionsService } from './requisitions.service';

@Module({
  imports: [PrismaModule],
  controllers: [ToolsController, RequisitionsController],
  providers: [ToolsService, RequisitionsService],
})
export class ToolsModule {}
