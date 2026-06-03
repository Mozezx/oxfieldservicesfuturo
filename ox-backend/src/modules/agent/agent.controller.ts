import {
  BadRequestException,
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
import { AgentService } from './agent.service';
import { AgentMediaService } from './agent-media.service';
import { AgentThreadsService } from './agent-threads.service';
import { AgentChatDto } from './dto/agent-chat.dto';

@ApiTags('Agent (Admin)')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard, RolesGuard)
@Controller('admin/agent')
export class AgentController {
  constructor(
    private readonly agent: AgentService,
    private readonly media: AgentMediaService,
    private readonly threads: AgentThreadsService,
  ) {}

  private userKey(req: { user?: { id?: string; authId?: string } }): string {
    return String(req.user?.id ?? req.user?.authId ?? '');
  }

  @Post('chat')
  @Roles('admin')
  @ApiOperation({
    summary:
      'Conversa com o assistente de operações (tool use). Ações de escrita exigem confirmação. Persiste a conversa.',
  })
  chat(@Req() req: any, @Body() dto: AgentChatDto) {
    return this.agent.run(this.userKey(req), dto);
  }

  @Post('upload')
  @Roles('admin')
  @ApiOperation({
    summary:
      'Sobe uma imagem para o chat (vision). Devolve a URL pública a usar numa parte image_url da mensagem.',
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
  @Roles('admin')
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
  @Roles('admin')
  @ApiOperation({ summary: 'Listar as conversas do operador (sem o corpo das mensagens)' })
  listThreads(@Req() req: any) {
    return this.threads.list(this.userKey(req));
  }

  @Get('threads/:id')
  @Roles('admin')
  @ApiOperation({ summary: 'Obter uma conversa completa (com mensagens)' })
  getThread(@Req() req: any, @Param('id', ParseUUIDPipe) id: string) {
    return this.threads.get(this.userKey(req), id);
  }

  @Delete('threads/:id')
  @Roles('admin')
  @ApiOperation({ summary: 'Apagar uma conversa' })
  deleteThread(@Req() req: any, @Param('id', ParseUUIDPipe) id: string) {
    return this.threads.remove(this.userKey(req), id);
  }

  @Post('generate-phases')
  @Roles('admin')
  @ApiOperation({ summary: 'Gerar fases estruturadas por IA a partir de uma descrição de obra' })
  generatePhases(@Body() body: { description: string }) {
    const description = (body.description ?? '').trim();
    if (!description) throw new BadRequestException('Descrição obrigatória.');
    return this.agent.generatePhases(description).then((phases) => ({ phases }));
  }
}
