import { Module } from '@nestjs/common';
import { PhaseAssignmentsService } from './phase-assignments.service';
import { PhaseAssignmentsController } from './phase-assignments.controller';
import { TimeTrackingModule } from '../time-tracking/time-tracking.module';

@Module({
  imports: [TimeTrackingModule],
  providers: [PhaseAssignmentsService],
  controllers: [PhaseAssignmentsController],
  exports: [PhaseAssignmentsService],
})
export class PhaseAssignmentsModule {}
