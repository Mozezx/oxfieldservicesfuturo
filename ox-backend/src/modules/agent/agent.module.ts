import { Module } from '@nestjs/common';
import { ConfigModule } from '@nestjs/config';
import { PrismaModule } from '../../prisma/prisma.module';
import { AdminModule } from '../admin/admin.module';
import { ProjectsModule } from '../projects/projects.module';
import { TemplatesModule } from '../templates/templates.module';
import { PhasesModule } from '../phases/phases.module';
import { WorkersModule } from '../workers/workers.module';
import { AssignmentsModule } from '../assignments/assignments.module';
import { AgentController } from './agent.controller';
import { AgentService } from './agent.service';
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
  ],
  controllers: [AgentController],
  providers: [AgentService, AgentThreadsService],
})
export class AgentModule {}
