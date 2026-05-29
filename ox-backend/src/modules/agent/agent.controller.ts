import {
  Body,
  Controller,
  Delete,
  Get,
  Param,
  ParseUUIDPipe,
  Post,
  Req,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { RolesGuard } from '../../common/guards/roles.guard';
import { Roles } from '../../common/decorators/roles.decorator';
import { AgentService } from './agent.service';
import { AgentThreadsService } from './agent-threads.service';
import { AgentChatDto } from './dto/agent-chat.dto';

@ApiTags('Agent (Admin)')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard, RolesGuard)
@Controller('admin/agent')
export class AgentController {
  constructor(
    private readonly agent: AgentService,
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
}
