import { Module } from '@nestjs/common';
import { ConfigModule } from '@nestjs/config';
import { PrismaModule } from '../../prisma/prisma.module';
import { FeedbackController } from './feedback.controller';
import { WorkerFeedbackController } from './worker-feedback.controller';
import { FeedbackService } from './feedback.service';

@Module({
  imports: [ConfigModule, PrismaModule],
  controllers: [FeedbackController, WorkerFeedbackController],
  providers: [FeedbackService],
})
export class FeedbackModule {}
