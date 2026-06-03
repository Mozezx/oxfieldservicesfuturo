import {
  Body,
  Controller,
  Delete,
  Get,
  Param,
  ParseUUIDPipe,
  Patch,
  Post,
  Query,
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
import { UpdateFeedbackDto } from './dto/update-feedback.dto';

@ApiTags('Feedback (Admin)')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard, RolesGuard)
@Controller('admin/feedback')
export class FeedbackController {
  constructor(private readonly feedback: FeedbackService) {}

  private userKey(req: { user?: { id?: string; authId?: string } }): string {
    return String(req.user?.id ?? req.user?.authId ?? '');
  }

  @Post()
  @Roles('admin')
  @ApiOperation({
    summary:
      'Cria feedback de UI (print + desenho opcionais). Tema sugerido por IA quando omitido.',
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

  @Get()
  @Roles('admin')
  @ApiOperation({ summary: 'Lista o feedback por tema (cronológico dentro de cada tema).' })
  list(
    @Req() req: any,
    @Query('theme') theme?: string,
    @Query('status') status?: string,
  ) {
    return this.feedback.list(this.userKey(req), { theme, status });
  }

  @Patch(':id')
  @Roles('admin')
  @ApiOperation({ summary: 'Edita o tema/estado/nota de um feedback.' })
  update(
    @Req() req: any,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: UpdateFeedbackDto,
  ) {
    return this.feedback.update(id, this.userKey(req), dto);
  }

  @Delete(':id')
  @Roles('admin')
  @ApiOperation({ summary: 'Apaga um feedback (e os ficheiros associados).' })
  remove(@Req() req: any, @Param('id', ParseUUIDPipe) id: string) {
    return this.feedback.remove(id, this.userKey(req));
  }
}
