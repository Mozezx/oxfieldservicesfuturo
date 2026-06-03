import {
  Body,
  Controller,
  Delete,
  Get,
  Param,
  ParseUUIDPipe,
  Post,
  Req,
  UploadedFile,
  UseGuards,
  UseInterceptors,
} from '@nestjs/common';
import { FileInterceptor } from '@nestjs/platform-express';
import {
  ApiBearerAuth,
  ApiBody,
  ApiConsumes,
  ApiOperation,
  ApiTags,
} from '@nestjs/swagger';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { RolesGuard } from '../../common/guards/roles.guard';
import { Roles } from '../../common/decorators/roles.decorator';
import { AgentMediaService } from '../agent/agent-media.service';
import { AgentThreadsService } from '../agent/agent-threads.service';
import { AgentChatDto } from '../agent/dto/agent-chat.dto';
import { WorkerAgentService } from './worker-agent.service';

@ApiTags('Agent (Worker)')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard, RolesGuard)
@Controller('worker/agent')
export class WorkerAgentController {
  constructor(
    private readonly agent: WorkerAgentService,
    private readonly media: AgentMediaService,
    private readonly threads: AgentThreadsService,
  ) {}

  private userKey(req: { user?: { id?: string; authId?: string } }): string {
    return String(req.user?.id ?? req.user?.authId ?? '');
  }

  @Post('chat')
  @Roles('worker')
  @ApiOperation({
    summary:
      'Conversa com o assistente de campo do trabalhador (só leitura dos seus próprios dados). Persiste a conversa.',
  })
  chat(@Req() req: any, @Body() dto: AgentChatDto) {
    return this.agent.run(this.userKey(req), dto);
  }

  @Post('upload')
  @Roles('worker')
  @ApiOperation({
    summary: 'Sobe uma imagem para o chat (vision). Devolve a URL pública a usar na mensagem.',
  })
  @ApiConsumes('multipart/form-data')
  @ApiBody({
    schema: {
      type: 'object',
      required: ['file'],
      properties: { file: { type: 'string', format: 'binary' } },
    },
  })
  @UseInterceptors(FileInterceptor('file', { limits: { fileSize: 20 * 1024 * 1024 } }))
  upload(@Req() req: any, @UploadedFile() file: Express.Multer.File) {
    return this.media.uploadImage(this.userKey(req), file);
  }

  @Post('transcribe')
  @Roles('worker')
  @ApiOperation({ summary: 'Transcreve áudio (voz → texto) para preencher o input do chat.' })
  @ApiConsumes('multipart/form-data')
  @ApiBody({
    schema: {
      type: 'object',
      required: ['file'],
      properties: { file: { type: 'string', format: 'binary' } },
    },
  })
  @UseInterceptors(FileInterceptor('file', { limits: { fileSize: 25 * 1024 * 1024 } }))
  transcribe(@UploadedFile() file: Express.Multer.File) {
    return this.media.transcribe(file);
  }

  @Get('threads')
  @Roles('worker')
  @ApiOperation({ summary: 'Listar as conversas do trabalhador (sem o corpo das mensagens)' })
  listThreads(@Req() req: any) {
    return this.threads.list(this.userKey(req));
  }

  @Get('threads/:id')
  @Roles('worker')
  @ApiOperation({ summary: 'Obter uma conversa completa (com mensagens)' })
  getThread(@Req() req: any, @Param('id', ParseUUIDPipe) id: string) {
    return this.threads.get(this.userKey(req), id);
  }

  @Delete('threads/:id')
  @Roles('worker')
  @ApiOperation({ summary: 'Apagar uma conversa' })
  deleteThread(@Req() req: any, @Param('id', ParseUUIDPipe) id: string) {
    return this.threads.remove(this.userKey(req), id);
  }
}
