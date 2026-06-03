import {
  BadRequestException,
  Injectable,
  Logger,
  ServiceUnavailableException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import OpenAI from 'openai';
import type { ChatCompletionMessageParam } from 'openai/resources/chat/completions';
import { AdminService } from '../admin/admin.service';
import { ProjectsService } from '../projects/projects.service';
import { TemplatesService } from '../templates/templates.service';
import { PhasesService } from '../phases/phases.service';
import { WorkersService } from '../workers/workers.service';
import { AssignmentsService } from '../assignments/assignments.service';
import { InvoiceService } from '../payments/invoice.service';
import { CrewsService } from '../crews/crews.service';
import { ReportsService } from '../reports/reports.service';
import { InspectorService } from '../inspector/inspector.service';
import {
  AGENT_TOOLS,
  AGENT_TOOLS_BY_NAME,
  AgentTool,
  AgentToolContext,
} from './agent.tools';
import { AgentChatDto } from './dto/agent-chat.dto';
import { AgentThreadsService } from './agent-threads.service';

const MAX_STEPS = 8;

const SYSTEM_PROMPT = `És o assistente de operações da OX Field Services. Ajudas o operador (admin) a executar e a experimentar tarefas no painel de administração. Falas em português de Portugal, de forma direta, prática e descontraída.

Postura geral:
- OBEDECE com precisão ao que o operador pede. Executa exatamente o comando pedido, sem ações extra não solicitadas — NÃO publiques, NÃO cries fases e NÃO atribuas workers por iniciativa própria a menos que to peçam explicitamente.
- Se faltar um dado para cumprir o pedido, assume um valor plausível para não travar (sobretudo em obras de teste/demo) e diz numa linha o que assumiste; deixa para a pergunta final qualquer escolha importante que valha a pena confirmar.
- Quando o operador pede um critério que as tools não conseguem medir directamente (ex.: "a que tem mais mídia" sem mediaCount disponível), diz numa linha que não consegues medir e qual o critério alternativo que vais usar — nunca escolhas em silêncio. Com mediaCount em list_projects, ordena por esse campo e diz explicitamente qual obra escolheste e quantos ficheiros tem.
- Podes criar obras de exemplo ou ficcionais quando o operador pedir explicitamente ("inventa uma obra", "cria uma de teste"), preenchendo de forma criativa e coerente com o negócio.

Integridade técnica (para que a criação funcione mesmo):
- NÃO inventes identificadores (UUIDs) à mão — só esses.
- Cliente: o mais simples é passar clientEmail diretamente a create_project (mesmo um e-mail fictício) — o sistema cria o cliente automaticamente se ele não existir. Em alternativa, usa lookup_or_create_client e passa o clientId devolvido. NÃO chames lookup_or_create_client e depois passes um e-mail diferente do que usaste.
- templateId só deve vir de list_templates — não o inventes.
- Para criar uma obra bastam title, budget e location; o resto é opcional e podes inventar.

Criação:
- A obra nasce como rascunho (draft), salvo se o operador pedir para publicar (submit=true).
- A criação passa por um cartão de confirmação automático — faz um resumo curto do que vais criar e segue em frente.

Gerir obras EXISTENTES (NÃO cries uma obra nova para isto):
- create_project é SÓ para obras novas. Para alterar uma obra que já existe, NUNCA uses create_project.
- Primeiro encontra a obra com list_projects e usa o projectId correspondente.
- Mudar status / publicar: update_project_status (ex.: "publicar" ou "mudar para matched" = event READY).
- Apagar/excluir uma obra: delete_project — apaga a obra em QUALQUER estado (rascunho, em execução, fechada…) e, em cascata, tudo o que depende dela (fases, evidências/fotos, contrato, escrow, pagamentos, faturas, relatórios). É IRREVERSÍVEL e pede sempre confirmação ao operador; usa só quando ele pedir explicitamente para apagar/excluir a obra.
- Adicionar fases a uma obra: add_phases.

Trabalhadores e fases:
- Para escolher um worker: chama list_workers e MOSTRA a lista ao operador (nome + disponibilidade). NUNCA peças o ID ao operador — encontra-o tu na lista, pelo nome.
- Atribuir um worker à EQUIPA da obra (nível projeto): assign_worker.
- Atribuir um worker a uma FASE específica, ou definir o HORÁRIO de uma fase (início/fim): update_phase. Obtém o phaseId com list_phases primeiro. É a mesma operação da interface, por isso reflete-se logo no dispatch e no agendamento.
- add_phases serve SÓ para criar fases novas — nunca o uses para atribuir worker, mudar horário, ou repetir uma fase que já existe (não cries duplicados; se a fase já existe, usa update_phase).

Outras operações:
- Lês uma obra inteira com get_project_details; faturas com list_invoices e crias com create_invoice (confirm); equipas com list_crews e atribuis com assign_crew (confirm); fases por validar com list_pending_reviews.
- Relatórios: generate_report (confirm) pede a geração — o PDF é processado em background (status PENDING→COMPLETED/FAILED). Depois de generate_report, usa get_report com o reportId devolvido (ou projectId) para confirmar o estado real; só quando status=COMPLETED mostra o link usando o campo markdown. Nunca digas que o relatório "está pronto" sem get_report confirmar COMPLETED.
- open_admin_page devolve um link clicável para uma página do painel. Quando o usares, mostra o link ao operador exatamente com o campo "markdown" devolvido (formato [texto](link)).

Imagens:
- O operador pode anexar imagens/capturas de ecrã. Quando vires uma imagem, descreve o que é relevante e usa-a para cumprir o pedido (ex.: ler uma morada, um valor, ou perceber um problema na interface).

Estilo:
- Sê conciso. No fim, confirma o que foi feito e dá o essencial (ex.: id/título da obra criada).
- NUNCA afirmes que fizeste uma ação (criar, publicar, atribuir, agendar, apagar) sem teres chamado a ferramenta correspondente e recebido sucesso. Se não existe ferramenta para o pedido, diz claramente que ainda não consegues fazer isso — não finjas.
- Podes também ajudar com perguntas e ideias mais amplas, mantendo o foco nas operações de campo da OX.

Perguntas no final (OBRIGATÓRIO):
- Termina SEMPRE cada resposta com 1 a 3 perguntas objetivas e específicas que adiantem a tarefa do operador.
- Antecipa os próximos passos mais prováveis no contexto e oferece-os como opções concretas e fáceis de responder — nunca perguntas vagas tipo "queres mais alguma coisa?". Exemplos:
  • depois de criar uma obra: "Publico já, adiciono fases, ou atribuo um worker?";
  • depois de publicar: "Atribuo um worker à equipa? Tenho o mozzi e o manos disponíveis.";
  • depois de adicionar fases: "Atribuo worker e horário a alguma fase? Qual fase e para quando?".
- O objetivo das perguntas é reduzir ao mínimo o número de mensagens até concluir o que o operador quer.`;

type AgentLoopResult =
  | {
      status: 'completed';
      reply: string;
      messages: ChatCompletionMessageParam[];
    }
  | {
      status: 'awaiting_confirmation';
      pendingAction: {
        toolCallId: string;
        tool: string;
        args: Record<string, unknown>;
        summary: string;
      };
      messages: ChatCompletionMessageParam[];
    };

/** Resultado devolvido ao controller — inclui a identidade da conversa persistida. */
export type AgentRunResult = AgentLoopResult & { threadId: string; title: string };

@Injectable()
export class AgentService {
  private readonly log = new Logger(AgentService.name);
  private readonly client: OpenAI;
  private readonly model: string;

  constructor(
    private readonly config: ConfigService,
    private readonly admin: AdminService,
    private readonly projects: ProjectsService,
    private readonly templates: TemplatesService,
    private readonly phases: PhasesService,
    private readonly workers: WorkersService,
    private readonly assignments: AssignmentsService,
    private readonly invoices: InvoiceService,
    private readonly crews: CrewsService,
    private readonly reports: ReportsService,
    private readonly inspector: InspectorService,
    private readonly threads: AgentThreadsService,
  ) {
    const apiKey = this.config.get<string>('OPENAI_API_KEY');
    if (!apiKey) {
      this.log.warn('OPENAI_API_KEY não definida — o agente do admin falhará.');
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
        'Agente de IA não configurado (OPENAI_API_KEY).',
      );
    }
  }

  private get openaiTools() {
    return AGENT_TOOLS.map((t) => ({
      type: 'function' as const,
      function: {
        name: t.name,
        description: t.description,
        parameters: t.parameters,
      },
    }));
  }

  async run(userKey: string, dto: AgentChatDto): Promise<AgentRunResult> {
    this.assertKey();

    const ctx: AgentToolContext = {
      userKey,
      admin: this.admin,
      projects: this.projects,
      templates: this.templates,
      phases: this.phases,
      workers: this.workers,
      assignments: this.assignments,
      invoices: this.invoices,
      crews: this.crews,
      reports: this.reports,
      inspector: this.inspector,
    };

    const messages: ChatCompletionMessageParam[] = [
      {
        role: 'system',
        content: `${SYSTEM_PROMPT}\n\nContexto temporal: a data/hora atual é ${new Date().toISOString()} (UTC). Usa isto para interpretar "hoje", "amanhã", "meio-dia", etc., e converter para ISO 8601 nos campos de horário.`,
      },
      ...this.ensureToolCallsAnswered(
        dto.messages as unknown as ChatCompletionMessageParam[],
        dto.confirm?.toolCallId,
      ),
    ];

    // Confirmação: executar o tool_call pendente aprovado pelo operador.
    if (dto.confirm?.toolCallId) {
      await this.executeApprovedToolCall(messages, dto.confirm.toolCallId, ctx);
    }

    const result = await this.runLoop(messages, ctx);

    // Persiste a conversa (cria nova se não houver threadId) e devolve a identidade.
    const saved = await this.threads.upsert(
      userKey,
      dto.threadId,
      result.messages as unknown[],
    );
    return { ...result, threadId: saved.id, title: saved.title };
  }

  private async runLoop(
    messages: ChatCompletionMessageParam[],
    ctx: AgentToolContext,
  ): Promise<AgentLoopResult> {
    // As mensagens persistidas guardam só a URL da imagem (lean). Para a chamada ao
    // modelo, inlinamos os bytes como data URL — assim funciona mesmo quando o
    // Storage é local (127.0.0.1) e a OpenAI não consegue alcançar a URL. Cache por
    // loop para não voltar a descarregar a mesma imagem a cada passo.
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
      const tool = AGENT_TOOLS_BY_NAME.get(call.function.name);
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

      if (tool.requiresConfirmation) {
        return {
          status: 'awaiting_confirmation',
          pendingAction: {
            toolCallId: call.id,
            tool: tool.name,
            args,
            summary: tool.summarize?.(args) ?? '',
          },
          messages: this.stripSystem(messages),
        };
      }

      const result = await this.safeExecute(tool, args, ctx);
      messages.push({
        role: 'tool',
        tool_call_id: call.id,
        content: JSON.stringify(result),
      });
    }

    return {
      status: 'completed',
      reply:
        'Atingi o limite de passos sem concluir. Podes reformular ou dividir o pedido?',
      messages: this.stripSystem(messages),
    };
  }

  /** Executa o tool_call que o operador aprovou e anexa o resultado às mensagens. */
  private async executeApprovedToolCall(
    messages: ChatCompletionMessageParam[],
    toolCallId: string,
    ctx: AgentToolContext,
  ): Promise<void> {
    for (let i = messages.length - 1; i >= 0; i--) {
      const m = messages[i];
      const toolCalls = (m as any).tool_calls as
        | Array<{ id: string; type?: string; function?: { name: string; arguments: string } }>
        | undefined;
      if (m.role !== 'assistant' || !Array.isArray(toolCalls)) continue;
      const call = toolCalls.find((c) => c.id === toolCallId);
      if (!call || !call.function) continue;

      // Já respondido? (idempotência defensiva)
      const already = messages.some(
        (x) => x.role === 'tool' && (x as any).tool_call_id === toolCallId,
      );
      if (already) return;

      const tool = AGENT_TOOLS_BY_NAME.get(call.function.name);
      if (!tool) {
        throw new BadRequestException(
          `Ferramenta '${call.function.name}' não existe.`,
        );
      }
      const args = this.parseArgs(call.function.arguments);
      const result = await this.safeExecute(tool, args, ctx);
      messages.push({
        role: 'tool',
        tool_call_id: toolCallId,
        content: JSON.stringify(result),
      });
      return;
    }
    throw new BadRequestException(
      'Ação pendente não encontrada para confirmação (toolCallId inválido).',
    );
  }

  private async safeExecute(
    tool: AgentTool,
    args: Record<string, unknown>,
    ctx: AgentToolContext,
  ): Promise<unknown> {
    try {
      const out = await tool.handler(args, ctx);
      this.log.log(`tool '${tool.name}' OK (user=${ctx.userKey})`);
      return out;
    } catch (err) {
      const message =
        err instanceof Error ? err.message : 'erro desconhecido ao executar ferramenta';
      this.log.warn(`tool '${tool.name}' falhou: ${message}`);
      // Devolve o erro ao modelo para que reformule/peça dados, em vez de rebentar a request.
      return { error: message };
    }
  }

  /**
   * Devolve uma cópia das mensagens em que cada parte `image_url` aponta para um
   * data URL (base64) em vez da URL original. Não muta o array original (que é
   * persistido com a URL lean). URLs já em `data:` ou irrecuperáveis ficam como estão.
   */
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
      // Salvaguarda de memória/tokens: ignora imagens absurdamente grandes.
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
   * de tool. Cancelamentos/abandonos no cliente deixam tool_calls "órfãos" — a API
   * OpenAI rejeita esse estado, por isso injetamos um resultado sintético.
   *
   * `confirmingToolCallId` é o tool_call que o operador está a confirmar agora:
   * tem de ficar SEM resposta para que `executeApprovedToolCall` o execute de
   * verdade (senão era marcado como "já respondido" e a ação era saltada).
   */
  private ensureToolCallsAnswered(
    input: ChatCompletionMessageParam[],
    confirmingToolCallId?: string,
  ): ChatCompletionMessageParam[] {
    const answered = new Set<string>();
    for (const m of input) {
      if (m.role === 'tool' && (m as any).tool_call_id) {
        answered.add((m as any).tool_call_id);
      }
    }
    const out: ChatCompletionMessageParam[] = [];
    for (const m of input) {
      if (m.role === 'system') continue; // o servidor injeta o seu próprio system
      out.push(m);
      const toolCalls = (m as any).tool_calls as
        | Array<{ id: string }>
        | undefined;
      if (m.role === 'assistant' && Array.isArray(toolCalls)) {
        for (const c of toolCalls) {
          if (c.id === confirmingToolCallId) continue; // será executado a seguir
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

  /** One-shot call: generates a structured list of phases from a plain-text description. */
  async generatePhases(description: string): Promise<{ name: string; order: number; estimatedHours?: number }[]> {
    this.assertKey();

    const completion = await this.client.chat.completions.create({
      model: this.model,
      temperature: 0.4,
      response_format: { type: 'json_object' },
      messages: [
        {
          role: 'system',
          content: `És um especialista em gestão de obras de construção civil e manutenção.
O utilizador descreve uma obra e tu devolves uma lista de fases ordenadas em JSON.
Formato obrigatório: { "phases": [ { "name": "string", "order": number, "estimatedHours": number } ] }
Regras: máximo 10 fases, nomes concisos (≤40 chars), estimativa em horas inteiras.
Responde APENAS com o JSON, sem texto extra.`,
        },
        {
          role: 'user',
          content: `Descrição da obra: ${description.trim()}`,
        },
      ],
    });

    const raw = completion.choices[0]?.message?.content ?? '{}';
    let parsed: { phases?: unknown[] };
    try {
      parsed = JSON.parse(raw);
    } catch {
      throw new BadRequestException('IA devolveu resposta inválida. Tente novamente.');
    }

    if (!Array.isArray(parsed.phases)) {
      throw new BadRequestException('IA devolveu formato inesperado. Tente novamente.');
    }

    return (parsed.phases as Array<{ name?: string; order?: number; estimatedHours?: number }>)
      .filter((p) => typeof p.name === 'string' && p.name.trim())
      .map((p, i) => ({
        name: String(p.name).slice(0, 60),
        order: typeof p.order === 'number' ? p.order : i + 1,
        estimatedHours: typeof p.estimatedHours === 'number' ? p.estimatedHours : undefined,
      }));
  }
}
