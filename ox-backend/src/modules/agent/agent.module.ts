import { Module } from '@nestjs/common';
import { ConfigModule } from '@nestjs/config';
import { PrismaModule } from '../../prisma/prisma.module';
import { AdminModule } from '../admin/admin.module';
import { ProjectsModule } from '../projects/projects.module';
import { TemplatesModule } from '../templates/templates.module';
import { PhasesModule } from '../phases/phases.module';
import { WorkersModule } from '../workers/workers.module';
import { AssignmentsModule } from '../assignments/assignments.module';
import { PaymentsModule } from '../payments/payments.module';
import { CrewsModule } from '../crews/crews.module';
import { ReportsModule } from '../reports/reports.module';
import { InspectorModule } from '../inspector/inspector.module';
import { AgentController } from './agent.controller';
import { AgentService } from './agent.service';
import { AgentMediaService } from './agent-media.service';
import { AgentThreadsService } from './agent-threads.service';

@Module({
  imports: [
    ConfigModule,
    PrismaModule,
    AdminModule,
    ProjectsModule,
    TemplatesModule,
    PhasesModule,
    WorkersModule,
    AssignmentsModule,
    PaymentsModule,
    CrewsModule,
    ReportsModule,
    InspectorModule,
  ],
  controllers: [AgentController],
  providers: [AgentService, AgentMediaService, AgentThreadsService],
  // Reaproveitados pelo assistente do trabalhador (worker-agent).
  exports: [AgentMediaService, AgentThreadsService],
})
export class AgentModule {}
