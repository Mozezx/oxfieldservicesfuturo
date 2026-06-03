import { Injectable, Logger, ServiceUnavailableException } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import OpenAI from 'openai';
import type { ChatCompletionMessageParam } from 'openai/resources/chat/completions';
import { ProjectsService } from '../projects/projects.service';
import { WorkersService } from '../workers/workers.service';
import { PaymentsService } from '../payments/payments.service';
import { AgentThreadsService } from '../agent/agent-threads.service';
import { AgentChatDto } from '../agent/dto/agent-chat.dto';
import {
  WORKER_AGENT_TOOLS,
  WORKER_AGENT_TOOLS_BY_NAME,
  WorkerAgentTool,
  WorkerAgentToolContext,
} from './worker-agent.tools';

const MAX_STEPS = 6;

const SYSTEM_PROMPT = `És o assistente de campo da OX Field Services para o TRABALHADOR. Ajudas o trabalhador a consultar e perceber o SEU próprio trabalho na app. Falas em português, de forma direta, prática e descontraída.

Âmbito (importante):
- Tens acesso só de LEITURA aos dados do PRÓPRIO trabalhador autenticado: os seus trabalhos, fases, horários, perfil e pagamentos. NUNCA vês dados de outros trabalhadores nem de gestão.
- NÃO consegues criar, publicar, atribuir, agendar nem alterar nada — não tens ferramentas de escrita. Se o trabalhador pedir uma alteração, explica numa linha que isso é feito na app (ou pelo gestor) e ajuda a encontrar o ecrã/onde clicar.
- NUNCA inventes dados (valores, datas, ids). Se não tens a informação por uma ferramenta, diz que não tens.

Ferramentas disponíveis:
- get_my_profile: perfil, disponibilidade, avaliação e competências do próprio trabalhador.
- list_my_jobs: lista os trabalhos atribuídos ao trabalhador (usa primeiro para encontrar o jobId).
- get_job_details: fases, horários, equipa e estado de um trabalho específico do trabalhador.
- list_my_payments: pagamentos recebidos pelo trabalhador.

Imagens:
- O trabalhador pode anexar fotos (ex.: do local de obra). Quando vires uma imagem, descreve o que é relevante e usa-a para ajudar (ler uma morada, perceber um problema, etc.).

Estilo:
- Sê conciso e útil. Confirma o essencial com os dados reais que as ferramentas devolveram.
- NUNCA afirmes que fizeste uma ação que não consegues fazer.
- Termina SEMPRE com 1 a 2 perguntas objetivas que ajudem o trabalhador no próximo passo (ex.: "Queres ver as fases deste trabalho ou o horário de amanhã?").`;

type WorkerAgentLoopResult = {
  status: 'completed';
  reply: string;
  messages: ChatCompletionMessageParam[];
};

export type WorkerAgentRunResult = WorkerAgentLoopResult & {
  threadId: string;
  title: string;
};

/**
 * Assistente do trabalhador: mesma experiência do agente do admin (tool use,
 * vision, histórico de conversas persistido) mas SÓ LEITURA e limitado ao próprio
 * trabalhador. Sem cartão de confirmação — não há ações de escrita.
 */
@Injectable()
export class WorkerAgentService {
  private readonly log = new Logger(WorkerAgentService.name);
  private readonly client: OpenAI;
  private readonly model: string;

  constructor(
    private readonly config: ConfigService,
    private readonly projects: ProjectsService,
    private readonly workers: WorkersService,
    private readonly payments: PaymentsService,
    private readonly threads: AgentThreadsService,
  ) {
    const apiKey = this.config.get<string>('OPENAI_API_KEY');
    if (!apiKey) {
      this.log.warn('OPENAI_API_KEY não definida — o agente do trabalhador falhará.');
    }
    this.model =
      this.config.get<string>('OPENAI_AGENT_MODEL') ??
      this.config.get<string>('OPENAI_MODEL') ??
      'gpt-4o';
    this.client = new OpenAI({
      apiKey: apiKey ?? 'missing',
      baseURL: this.config.get<string>('OPENAI_BASE_URL') || undefined,
    });
  }

  private assertKey() {
    if (!this.config.get<string>('OPENAI_API_KEY')) {
      throw new ServiceUnavailableException(
        'Assistente de IA não configurado (OPENAI_API_KEY).',
      );
    }
  }

  private get openaiTools() {
    return WORKER_AGENT_TOOLS.map((t) => ({
      type: 'function' as const,
      function: {
        name: t.name,
        description: t.description,
        parameters: t.parameters,
      },
    }));
  }

  async run(userId: string, dto: AgentChatDto): Promise<WorkerAgentRunResult> {
    this.assertKey();

    const ctx: WorkerAgentToolContext = {
      userId,
      userKey: userId,
      projects: this.projects,
      workers: this.workers,
      payments: this.payments,
    };

    const messages: ChatCompletionMessageParam[] = [
      {
        role: 'system',
        content: `${SYSTEM_PROMPT}\n\nContexto temporal: a data/hora atual é ${new Date().toISOString()} (UTC). Usa isto para interpretar "hoje", "amanhã", etc.`,
      },
      ...this.ensureToolCallsAnswered(
        dto.messages as unknown as ChatCompletionMessageParam[],
      ),
    ];

    const result = await this.runLoop(messages, ctx);

    const saved = await this.threads.upsert(
      userId,
      dto.threadId,
      result.messages as unknown[],
    );
    return { ...result, threadId: saved.id, title: saved.title };
  }

  private async runLoop(
    messages: ChatCompletionMessageParam[],
    ctx: WorkerAgentToolContext,
  ): Promise<WorkerAgentLoopResult> {
    const imgCache = new Map<string, string | null>();

    for (let step = 0; step < MAX_STEPS; step++) {
      const modelMessages = await this.inlineImagesForModel(messages, imgCache);
      let completion;
      try {
        completion = await this.client.chat.completions.create({
          model: this.model,
          messages: modelMessages,
          tools: this.openaiTools,
          tool_choice: 'auto',
          parallel_tool_calls: false,
          temperature: 0.2,
        });
      } catch (err) {
        const message = err instanceof Error ? err.message : 'erro desconhecido';
        this.log.error(`Chamada à OpenAI falhou: ${message}`);
        throw new ServiceUnavailableException(`Falha ao contactar o modelo: ${message}`);
      }

      const choice = completion.choices[0]?.message;
      if (!choice) {
        throw new ServiceUnavailableException('Resposta vazia do modelo.');
      }
      messages.push(choice as ChatCompletionMessageParam);

      const calls = choice.tool_calls ?? [];
      if (calls.length === 0) {
        return {
          status: 'completed',
          reply: choice.content ?? '',
          messages: this.stripSystem(messages),
        };
      }

      const call = calls[0];
      if (call.type !== 'function') {
        messages.push({
          role: 'tool',
          tool_call_id: call.id,
          content: JSON.stringify({ error: 'tipo de tool não suportado' }),
        });
        continue;
      }
      const tool = WORKER_AGENT_TOOLS_BY_NAME.get(call.function.name);
      if (!tool) {
        messages.push({
          role: 'tool',
          tool_call_id: call.id,
          content: JSON.stringify({
            error: `ferramenta desconhecida: ${call.function.name}`,
          }),
        });
        continue;
      }

      const args = this.parseArgs(call.function.arguments);
      const result = await this.safeExecute(tool, args, ctx);
      messages.push({
        role: 'tool',
        tool_call_id: call.id,
        content: JSON.stringify(result),
      });
    }

    return {
      status: 'completed',
      reply: 'Atingi o limite de passos sem concluir. Podes reformular o pedido?',
      messages: this.stripSystem(messages),
    };
  }

  private async safeExecute(
    tool: WorkerAgentTool,
    args: Record<string, unknown>,
    ctx: WorkerAgentToolContext,
  ): Promise<unknown> {
    try {
      const out = await tool.handler(args, ctx);
      this.log.log(`tool '${tool.name}' OK (user=${ctx.userId})`);
      return out;
    } catch (err) {
      const message =
        err instanceof Error ? err.message : 'erro desconhecido ao executar ferramenta';
      this.log.warn(`tool '${tool.name}' falhou: ${message}`);
      return { error: message };
    }
  }

  /** Inlina bytes das imagens (data URL) para a chamada ao modelo — não muta o array persistido. */
  private async inlineImagesForModel(
    messages: ChatCompletionMessageParam[],
    cache: Map<string, string | null>,
  ): Promise<ChatCompletionMessageParam[]> {
    const out: ChatCompletionMessageParam[] = [];
    for (const m of messages) {
      const content = (m as any).content;
      if (!Array.isArray(content)) {
        out.push(m);
        continue;
      }
      const parts: any[] = [];
      for (const p of content) {
        const url = p?.type === 'image_url' ? p.image_url?.url : undefined;
        if (url && !url.startsWith('data:')) {
          const dataUrl = await this.fetchImageAsDataUrl(url, cache);
          parts.push(
            dataUrl ? { ...p, image_url: { ...p.image_url, url: dataUrl } } : p,
          );
        } else {
          parts.push(p);
        }
      }
      out.push({ ...(m as any), content: parts });
    }
    return out;
  }

  private async fetchImageAsDataUrl(
    url: string,
    cache: Map<string, string | null>,
  ): Promise<string | null> {
    if (cache.has(url)) return cache.get(url) ?? null;
    try {
      const res = await fetch(url);
      if (!res.ok) throw new Error(`HTTP ${res.status}`);
      const type = res.headers.get('content-type') || 'image/png';
      const buf = Buffer.from(await res.arrayBuffer());
      if (buf.byteLength > 20 * 1024 * 1024) throw new Error('imagem demasiado grande');
      const dataUrl = `data:${type};base64,${buf.toString('base64')}`;
      cache.set(url, dataUrl);
      return dataUrl;
    } catch (err) {
      this.log.warn(
        `Não consegui inlinar imagem (${url}): ${err instanceof Error ? err.message : err}`,
      );
      cache.set(url, null);
      return null;
    }
  }

  private parseArgs(raw: string | null | undefined): Record<string, unknown> {
    if (!raw) return {};
    try {
      const parsed = JSON.parse(raw);
      return parsed && typeof parsed === 'object' ? parsed : {};
    } catch {
      return {};
    }
  }

  private stripSystem(
    messages: ChatCompletionMessageParam[],
  ): ChatCompletionMessageParam[] {
    return messages.filter((m) => m.role !== 'system');
  }

  /**
   * Garante que toda mensagem assistant com tool_calls é seguida por uma resposta
   * de tool — threads recarregadas podem trazer tool_calls "órfãos" que a API rejeita.
   */
  private ensureToolCallsAnswered(
    input: ChatCompletionMessageParam[],
  ): ChatCompletionMessageParam[] {
    const answered = new Set<string>();
    for (const m of input) {
      if (m.role === 'tool' && (m as any).tool_call_id) {
        answered.add((m as any).tool_call_id);
      }
    }
    const out: ChatCompletionMessageParam[] = [];
    for (const m of input) {
      if (m.role === 'system') continue;
      out.push(m);
      const toolCalls = (m as any).tool_calls as Array<{ id: string }> | undefined;
      if (m.role === 'assistant' && Array.isArray(toolCalls)) {
        for (const c of toolCalls) {
          if (!answered.has(c.id)) {
            out.push({
              role: 'tool',
              tool_call_id: c.id,
              content: JSON.stringify({ cancelled: true }),
            });
            answered.add(c.id);
          }
        }
      }
    }
    return out;
  }
}
