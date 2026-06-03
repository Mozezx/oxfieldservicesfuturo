import {
  Body,
  Controller,
  Post,
  Req,
  UploadedFiles,
  UseGuards,
  UseInterceptors,
} from '@nestjs/common';
import { FileFieldsInterceptor } from '@nestjs/platform-express';
import {
  ApiBearerAuth,
  ApiConsumes,
  ApiOperation,
  ApiTags,
} from '@nestjs/swagger';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { RolesGuard } from '../../common/guards/roles.guard';
import { Roles } from '../../common/decorators/roles.decorator';
import { FeedbackService } from './feedback.service';
import { CreateFeedbackDto } from './dto/create-feedback.dto';

/**
 * O trabalhador só pode CRIAR feedback (print + desenho opcionais). O feedback é
 * etiquetado com a org do trabalhador, ficando visível no quadro de feedback dos
 * admins dessa org (mesma `FeedbackService.create` do admin).
 */
@ApiTags('Feedback (Worker)')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard, RolesGuard)
@Controller('worker/feedback')
export class WorkerFeedbackController {
  constructor(private readonly feedback: FeedbackService) {}

  private userKey(req: { user?: { id?: string; authId?: string } }): string {
    return String(req.user?.id ?? req.user?.authId ?? '');
  }

  @Post()
  @Roles('worker')
  @ApiOperation({
    summary: 'Trabalhador envia feedback de UI (print + desenho opcionais). Tema sugerido por IA.',
  })
  @ApiConsumes('multipart/form-data')
  @UseInterceptors(
    FileFieldsInterceptor(
      [
        { name: 'screenshot', maxCount: 1 },
        { name: 'annotation', maxCount: 1 },
      ],
      { limits: { fileSize: 15 * 1024 * 1024 } },
    ),
  )
  create(
    @Req() req: any,
    @Body() dto: CreateFeedbackDto,
    @UploadedFiles()
    files: {
      screenshot?: Express.Multer.File[];
      annotation?: Express.Multer.File[];
    },
  ) {
    return this.feedback.create(this.userKey(req), dto, {
      screenshot: files?.screenshot?.[0],
      annotation: files?.annotation?.[0],
    });
  }
}
