import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import {
  IsArray,
  IsIn,
  IsOptional,
  IsString,
  ValidateNested,
} from 'class-validator';

/**
 * Parte de conteúdo multimodal (formato OpenAI). Texto OU referência a uma imagem
 * por URL. **Nunca base64**: a imagem é subida primeiro via `POST /admin/agent/upload`
 * e só a URL viaja nas mensagens (senão o JSON da thread incha e estoura tokens).
 */
export type AgentContentPart =
  | { type: 'text'; text: string }
  | { type: 'image_url'; image_url: { url: string; detail?: 'auto' | 'low' | 'high' } };

/**
 * Mensagem no formato OpenAI Chat. O cliente devolve o array completo a cada turno
 * (conversa efémera, sem persistência em DB). O servidor injeta o `system` próprio.
 */
export class AgentMessageDto {
  @ApiProperty({ enum: ['user', 'assistant', 'tool'] })
  @IsIn(['user', 'assistant', 'tool'])
  role: 'user' | 'assistant' | 'tool';

  @ApiPropertyOptional({
    description:
      'Conteúdo: string de texto, OU array de partes multimodais ({type:"text"} / {type:"image_url"}), OU null em mensagens só com tool_calls.',
  })
  @IsOptional()
  content?: string | AgentContentPart[] | null;

  @ApiPropertyOptional({ description: 'tool_calls emitidos pelo assistant (opaco; reenviar tal como recebido)' })
  @IsOptional()
  tool_calls?: unknown;

  @ApiPropertyOptional({ description: 'id do tool_call a que esta mensagem (role=tool) responde' })
  @IsOptional()
  @IsString()
  tool_call_id?: string;
}

export class AgentConfirmDto {
  @ApiProperty({ description: 'id do tool_call proposto que o operador aprovou' })
  @IsString()
  toolCallId: string;
}

export class AgentChatDto {
  @ApiPropertyOptional({
    description:
      'id da conversa a continuar. Omitido cria uma nova conversa e devolve o id gerado.',
  })
  @IsOptional()
  @IsString()
  threadId?: string;

  @ApiProperty({ type: [AgentMessageDto], description: 'Histórico da conversa (sem system)' })
  @IsArray()
  @ValidateNested({ each: true })
  @Type(() => AgentMessageDto)
  messages: AgentMessageDto[];

  @ApiPropertyOptional({
    description:
      'Aprovação de uma ação proposta. Quando presente, o servidor executa o tool_call pendente.',
    type: AgentConfirmDto,
  })
  @IsOptional()
  @ValidateNested()
  @Type(() => AgentConfirmDto)
  confirm?: AgentConfirmDto;
}
