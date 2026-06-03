import { Module } from '@nestjs/common';
import { ConfigModule } from '@nestjs/config';
import { ProjectsModule } from '../projects/projects.module';
import { WorkersModule } from '../workers/workers.module';
import { PaymentsModule } from '../payments/payments.module';
import { AgentModule } from '../agent/agent.module';
import { WorkerAgentController } from './worker-agent.controller';
import { WorkerAgentService } from './worker-agent.service';

@Module({
  imports: [
    ConfigModule,
    ProjectsModule,
    WorkersModule,
    PaymentsModule,
    // Reaproveita a mídia (upload/transcrição) e a persistência de conversas do agente.
    AgentModule,
  ],
  controllers: [WorkerAgentController],
  providers: [WorkerAgentService],
})
export class WorkerAgentModule {}
