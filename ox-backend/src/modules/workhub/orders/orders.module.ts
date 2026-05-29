import { Module } from '@nestjs/common';
import { ConfigModule } from '@nestjs/config';
import { OrdersController } from './orders.controller';
import { OrdersService } from './orders.service';
import { CommissionService } from './commission.service';
import { PrismaModule } from '../../../prisma/prisma.module';
import { RolesGuard } from '../../../common/guards/roles.guard';
import { NotificationsModule } from '../../notifications/notifications.module';

@Module({
  imports: [PrismaModule, ConfigModule, NotificationsModule],
  controllers: [OrdersController],
  providers: [OrdersService, CommissionService, RolesGuard],
  exports: [OrdersService, CommissionService],
})
export class OrdersModule {}
