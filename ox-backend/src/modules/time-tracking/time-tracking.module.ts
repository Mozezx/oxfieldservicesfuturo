import { Module } from '@nestjs/common';
import { PrismaModule } from '../../prisma/prisma.module';
import { TimeTrackingController } from './time-tracking.controller';
import { TimeTrackingService } from './time-tracking.service';
import { GeofenceService } from './geofence.service';
import { StatsService } from './stats.service';

@Module({
  imports: [PrismaModule],
  controllers: [TimeTrackingController],
  providers: [TimeTrackingService, GeofenceService, StatsService],
  exports: [TimeTrackingService],
})
export class TimeTrackingModule {}
