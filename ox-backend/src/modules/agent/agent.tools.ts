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
import { EVENT_LABELS } from '../../common/state-machine/project.machine';

/**
 * Contexto injetado em cada handler de tool. Carrega os serviços de domínio e a
 * identidade do operador autenticado — as tools nunca escalam privilégios além do
 * que aquele admin já podia fazer pela API normal.
 */
export interface AgentToolContext {
  userKey: string;
  admin: AdminService;
  projects: ProjectsService;
  templates: TemplatesService;
  phases: PhasesService;
  workers: WorkersService;
  assignments: AssignmentsService;
  invoices: InvoiceService;
  crews: CrewsService;
  reports: ReportsService;
  inspector: InspectorService;
}

export interface AgentTool {
  name: string;
  description: string;
  /** JSON Schema dos parâmetros (formato function calling OpenAI). */
  parameters: Record<string, unknown>;
  /** Ações de escrita pedem confirmação humana antes de executar. */
  requiresConfirmation: boolean;
  /** Resumo legível mostrado no card de confirmação (PT). */
  summarize?: (args: Record<string, any>) => string;
  handler: (args: Record<string, any>, ctx: AgentToolContext) => Promise<unknown>;
}

function fmtEUR(v: unknown): string {
  const n = Number(v);
  if (!Number.isFinite(n)) return String(v ?? '—');
  return new Intl.NumberFormat('pt-PT', {
    style: 'currency',
    currency: 'EUR',
  }).format(n);
}

export const AGENT_TOOLS: AgentTool[] = [
  {
    name: 'list_clients',
    description:
      'Lista os clientes da plataforma. Usa para encontrar um cliente existente por nome antes de criar um novo.',
    requiresConfirmation: false,
    parameters: {
      type: 'object',
      properties: {},
      additionalProperties: false,
    },
    handler: (_args, ctx) => ctx.admin.listClients(),
  },
  {
    name: 'lookup_or_create_client',
    description:
      'Procura um cliente por e-mail; se não existir, cria-o. Se não houver e-mail, cria um cliente não registado (o cliente preencherá os dados depois pelo link).',
    requiresConfirmation: false,
    parameters: {
      type: 'object',
      properties: {
        email: { type: 'string', description: 'E-mail do cliente (preferencial para deduplicar)' },
        name: { type: 'string', description: 'Nome do cliente' },
        phone: { type: 'string', description: 'Telefone do cliente' },
        unregistered: {
          type: 'boolean',
          description: 'true para criar cliente sem e-mail (preenche depois)',
        },
      },
      additionalProperties: false,
    },
    handler: (args, ctx) =>
      ctx.admin.lookupOrCreateClient({
        email: args.email,
        name: args.name,
        phone: args.phone,
        unregistered: args.unregistered,
      }),
  },
  {
    name: 'list_templates',
    description:
      'Lista os templates de obra ativos da organização. Cada template define fases e checklists que são aplicados automaticamente ao criar a obra.',
    requiresConfirmation: false,
    parameters: {
      type: 'object',
      properties: {},
      additionalProperties: false,
    },
    handler: (_args, ctx) =>
      ctx.templates.findAllForUser(ctx.userKey, { includeInactive: false }),
  },
  {
    name: 'create_project',
    description:
      'Cria uma obra (projeto). A obra nasce como rascunho (draft) a não ser que submit=true. Fornece clientId (obtido por lookup_or_create_client) OU clientEmail. Usa templateId para aplicar fases automaticamente, ou define phases manualmente.',
    requiresConfirmation: true,
    summarize: (a) => {
      const lines = [
        `**Título:** ${a.title ?? '—'}`,
        `**Localização:** ${a.location ?? '—'}`,
        `**Orçamento:** ${fmtEUR(a.budget)}`,
      ];
      if (a.deadline) lines.push(`**Prazo:** ${a.deadline}`);
      if (a.templateId) lines.push(`**Template:** ${a.templateId}`);
      if (Array.isArray(a.phases) && a.phases.length)
        lines.push(`**Fases:** ${a.phases.length}`);
      lines.push(`**Estado inicial:** ${a.submit ? 'matched (publicada)' : 'draft (rascunho)'}`);
      return lines.join('\n');
    },
    parameters: {
      type: 'object',
      properties: {
        title: { type: 'string', description: 'Título da obra' },
        budget: { type: 'number', description: 'Orçamento total em euros' },
        location: { type: 'string', description: 'Morada / localização da obra' },
        clientId: { type: 'string', description: 'UUID do cliente (de lookup_or_create_client)' },
        clientEmail: { type: 'string', description: 'E-mail do cliente (alternativa a clientId)' },
        deadline: { type: 'string', description: 'Prazo em formato ISO (YYYY-MM-DD)' },
        templateId: { type: 'string', description: 'UUID do template a aplicar' },
        latitude: { type: 'number', description: 'Latitude WGS84 (opcional, p/ geofencing)' },
        longitude: { type: 'number', description: 'Longitude WGS84 (opcional)' },
        geofenceRadiusM: { type: 'number', description: 'Raio do geofence em metros (50–500)' },
        submit: {
          type: 'boolean',
          description: 'true publica direto em matched; omitido/false fica draft',
        },
        phases: {
          type: 'array',
          description: 'Fases manuais (ignorar se usar templateId)',
          items: {
            type: 'object',
            properties: {
              name: { type: 'string' },
              order: { type: 'number' },
              amount: { type: 'number' },
            },
            required: ['name', 'order', 'amount'],
          },
        },
      },
      required: ['title', 'budget', 'location'],
      additionalProperties: false,
    },
    handler: async (args, ctx) => {
      // Garante que o cliente existe. Se o modelo deu só um clientEmail (mesmo
      // inventado) que ainda não está no banco, cria-o em vez de rebentar — assim
      // "inventar obras" funciona sempre, sem o ciclo de tentativas falhadas.
      let clientId = args.clientId as string | undefined;
      if (!clientId && args.clientEmail) {
        const client = (await ctx.admin.lookupOrCreateClient({
          email: args.clientEmail,
        })) as { id: string };
        clientId = client.id;
      }
      return ctx.projects.create(ctx.userKey, {
        title: args.title,
        budget: args.budget,
        location: args.location,
        clientId,
        clientEmail: clientId ? undefined : args.clientEmail,
        deadline: args.deadline,
        templateId: args.templateId,
        latitude: args.latitude,
        longitude: args.longitude,
        geofenceRadiusM: args.geofenceRadiusM,
        submit: args.submit,
        phases: args.phases,
      });
    },
  },
  {
    name: 'list_projects',
    description:
      'Lista as obras (projetos) existentes. Cada obra inclui mediaCount (total de ficheiros de evidência: fotos/vídeos por fase + evidências directas ao projeto) — usa para ordenar ou escolher "a obra com mais mídia". Usa SEMPRE isto para encontrar uma obra antes de mudar o status, apagar ou adicionar fases — nunca cries uma obra nova quando o operador se refere a uma já existente.',
    requiresConfirmation: false,
    parameters: {
      type: 'object',
      properties: {
        status: {
          type: 'string',
          description:
            'Filtro opcional por status: draft, matched, contract_signed, active_escrow, in_execution, closing, closed, rejected.',
        },
      },
      additionalProperties: false,
    },
    handler: async (args, ctx) => {
      const res: any = await ctx.projects.findAll({
        take: 50,
        ...(args.status ? { status: args.status } : {}),
      });
      const rows: any[] = Array.isArray(res) ? res : res?.data ?? res?.items ?? [];
      return rows.map((p) => ({
        id: p.id,
        title: p.title,
        status: p.status,
        budget: Number(p.budget),
        location: p.location,
        phases: Array.isArray(p.phases) ? p.phases.length : undefined,
        mediaCount: typeof p.mediaCount === 'number' ? p.mediaCount : 0,
      }));
    },
  },
  {
    name: 'update_project_status',
    description:
      'Muda o status de uma obra EXISTENTE pela máquina de estados. Eventos: READY (draft→matched, "publicar"), PAY (contract_signed→active_escrow), START (active_escrow→in_execution), COMPLETE (in_execution→closing), CONFIRM (closing→closed). Obtém o projectId com list_projects. NÃO uses create_project para isto.',
    requiresConfirmation: true,
    summarize: (a) =>
      `**Obra:** ${a.title ?? a.projectId}\n**Ação:** ${EVENT_LABELS[a.event] ?? a.event}`,
    parameters: {
      type: 'object',
      properties: {
        projectId: { type: 'string', description: 'UUID da obra' },
        event: {
          type: 'string',
          enum: ['READY', 'PAY', 'START', 'COMPLETE', 'CONFIRM'],
          description: 'Evento de transição da máquina de estados',
        },
        title: {
          type: 'string',
          description: 'Título da obra (apenas para mostrar na confirmação)',
        },
      },
      required: ['projectId', 'event'],
      additionalProperties: false,
    },
    handler: (args, ctx) =>
      ctx.projects.updateStatus(args.projectId, ctx.userKey, { event: args.event }),
  },
  {
    name: 'delete_project',
    description:
      'Apaga uma obra EXISTENTE, em QUALQUER estado (rascunho, em execução, fechada…). Remove em cascata tudo o que depende dela: fases, evidências/fotos, contrato, escrow, pagamentos, faturas, relatórios e atribuições. É IRREVERSÍVEL — usa apenas quando o operador pedir explicitamente para apagar/excluir a obra. Obtém o projectId com list_projects. NÃO uses create_project para isto.',
    requiresConfirmation: true,
    summarize: (a) =>
      [
        `**⚠️ Apagar obra:** ${a.title ?? a.projectId}`,
        'Ação **irreversível**: remove a obra e TODOS os dados associados (fases,',
        'evidências/fotos, contrato, escrow, pagamentos, faturas e relatórios).',
      ].join('\n'),
    parameters: {
      type: 'object',
      properties: {
        projectId: { type: 'string', description: 'UUID da obra a apagar' },
        title: {
          type: 'string',
          description: 'Título da obra (apenas para mostrar na confirmação)',
        },
      },
      required: ['projectId'],
      additionalProperties: false,
    },
    handler: (args, ctx) =>
      ctx.projects.remove(args.projectId, ctx.userKey, { force: true }),
  },
  {
    name: 'add_phases',
    description:
      'Adiciona uma ou mais fases a uma obra JÁ EXISTENTE (não cria obra nova). Obtém o projectId com list_projects. NÃO uses create_project para isto.',
    requiresConfirmation: true,
    summarize: (a) => {
      const phases = Array.isArray(a.phases) ? a.phases : [];
      const lines = [
        `**Obra:** ${a.title ?? a.projectId}`,
        `**Fases a adicionar:** ${phases.length}`,
      ];
      phases.forEach((p: any, i: number) =>
        lines.push(`${i + 1}. ${p.name} — ${fmtEUR(p.amount)}`),
      );
      return lines.join('\n');
    },
    parameters: {
      type: 'object',
      properties: {
        projectId: { type: 'string', description: 'UUID da obra' },
        title: {
          type: 'string',
          description: 'Título da obra (apenas para mostrar na confirmação)',
        },
        phases: {
          type: 'array',
          description: 'Fases a adicionar à obra',
          items: {
            type: 'object',
            properties: {
              name: { type: 'string', description: 'Nome da fase' },
              amount: { type: 'number', description: 'Valor da fase em euros' },
              order: {
                type: 'number',
                description: 'Ordem (opcional; anexa ao fim se omitido)',
              },
            },
            required: ['name', 'amount'],
          },
        },
      },
      required: ['projectId', 'phases'],
      additionalProperties: false,
    },
    handler: async (args, ctx) => {
      const phases: any[] = Array.isArray(args.phases) ? args.phases : [];
      const created: any[] = [];
      for (const p of phases) {
        created.push(
          await ctx.phases.addPhaseToProject(args.projectId, {
            name: p.name,
            amount: p.amount,
            order: p.order,
          }),
        );
      }
      return {
        added: created.length,
        phases: created.map((c) => ({ id: c.id, name: c.name, order: c.order })),
      };
    },
  },
  {
    name: 'list_workers',
    description:
      'Lista os trabalhadores (workers). Usa isto para mostrar ao operador as opções disponíveis e obter o workerId antes de atribuir alguém a uma obra — NUNCA peças o ID ao operador, mostra a lista.',
    requiresConfirmation: false,
    parameters: {
      type: 'object',
      properties: {
        available: {
          type: 'boolean',
          description:
            'true = só os disponíveis para novos projetos; omitido = todos (com o seu estado de disponibilidade).',
        },
      },
      additionalProperties: false,
    },
    handler: async (args, ctx) => {
      const res: any = await ctx.workers.findAll({
        take: 50,
        ...(typeof args.available === 'boolean' ? { available: args.available } : {}),
      });
      const rows: any[] = Array.isArray(res) ? res : res?.data ?? [];
      return rows.map((w) => ({
        workerId: w.id,
        name: w.user?.name ?? w.name ?? '—',
        email: w.user?.email,
        available: w.available,
        rating: w.rating,
        activeProjects: w._count?.assignments ?? w.activeProjects,
        skills: w.skills,
      }));
    },
  },
  {
    name: 'assign_worker',
    description:
      'Atribui um worker à equipa de uma obra existente. Obtém o workerId com list_workers e o projectId com list_projects. A obra precisa estar num estado que aceite atribuições (ex.: matched). NÃO uses create_project nem add_phases para isto.',
    requiresConfirmation: true,
    summarize: (a) =>
      `**Atribuir worker:** ${a.workerName ?? a.workerId}\n**À obra:** ${a.title ?? a.projectId}`,
    parameters: {
      type: 'object',
      properties: {
        projectId: { type: 'string', description: 'UUID da obra' },
        workerId: {
          type: 'string',
          description: 'UUID do worker (campo workerId de list_workers — não é o userId)',
        },
        title: {
          type: 'string',
          description: 'Título da obra (apenas para mostrar na confirmação)',
        },
        workerName: {
          type: 'string',
          description: 'Nome do worker (apenas para mostrar na confirmação)',
        },
      },
      required: ['projectId', 'workerId'],
      additionalProperties: false,
    },
    handler: (args, ctx) =>
      ctx.assignments.assign(args.projectId, { workerId: args.workerId }, ctx.userKey),
  },
  {
    name: 'list_phases',
    description:
      'Lista as fases de uma obra existente, com phaseId, worker responsável e horário agendado. Usa para referenciar "esta fase" antes de chamar update_phase. NÃO uses isto para criar fases.',
    requiresConfirmation: false,
    parameters: {
      type: 'object',
      properties: {
        projectId: { type: 'string', description: 'UUID da obra' },
      },
      required: ['projectId'],
      additionalProperties: false,
    },
    handler: (args, ctx) => ctx.phases.listForProject(args.projectId),
  },
  {
    name: 'update_phase',
    description:
      'Atualiza uma fase JÁ EXISTENTE: responsabiliza um worker pela fase e/ou define o horário planeado (início/fim). É a MESMA operação da interface — reflete-se no dispatch e no agendamento. Obtém o phaseId com list_phases e o workerId com list_workers. NÃO uses add_phases para isto (add_phases só cria fases novas) nem assign_worker (esse é só ao nível da obra/equipa).',
    requiresConfirmation: true,
    summarize: (a) => {
      const lines = [`**Fase:** ${a.phaseName ?? a.phaseId}`];
      if (a.workerName || a.assignedWorkerId)
        lines.push(`**Worker:** ${a.workerName ?? a.assignedWorkerId}`);
      if (a.scheduledStartAt) lines.push(`**Início:** ${a.scheduledStartAt}`);
      if (a.scheduledEndAt) lines.push(`**Fim:** ${a.scheduledEndAt}`);
      return lines.join('\n');
    },
    parameters: {
      type: 'object',
      properties: {
        projectId: { type: 'string', description: 'UUID da obra' },
        phaseId: { type: 'string', description: 'UUID da fase (de list_phases)' },
        assignedWorkerId: {
          type: 'string',
          description:
            'UUID do worker responsável pela fase (de list_workers). Omite se não quiseres alterar o worker.',
        },
        scheduledStartAt: {
          type: 'string',
          description:
            'Início planeado em ISO 8601 (ex.: 2026-05-30T12:00:00). Omite se não quiseres alterar.',
        },
        scheduledEndAt: {
          type: 'string',
          description: 'Fim planeado em ISO 8601. Omite se não quiseres alterar.',
        },
        phaseName: {
          type: 'string',
          description: 'Nome da fase (apenas para mostrar na confirmação)',
        },
        workerName: {
          type: 'string',
          description: 'Nome do worker (apenas para mostrar na confirmação)',
        },
      },
      required: ['projectId', 'phaseId'],
      additionalProperties: false,
    },
    handler: (args, ctx) => {
      const dto: {
        assignedWorkerId?: string | null;
        scheduledStartAt?: string | null;
        scheduledEndAt?: string | null;
      } = {};
      if (args.assignedWorkerId !== undefined) dto.assignedWorkerId = args.assignedWorkerId;
      if (args.scheduledStartAt !== undefined) dto.scheduledStartAt = args.scheduledStartAt;
      if (args.scheduledEndAt !== undefined) dto.scheduledEndAt = args.scheduledEndAt;
      return ctx.phases.updatePhaseForProject(args.projectId, args.phaseId, dto, ctx.userKey);
    },
  },
  {
    name: 'get_project_details',
    description:
      'Lê uma obra inteira (detalhes, fases, equipa, estado). Obtém o projectId com list_projects. Usa quando o operador pergunta "como está a obra X" ou pede pormenores.',
    requiresConfirmation: false,
    parameters: {
      type: 'object',
      properties: {
        projectId: { type: 'string', description: 'UUID da obra' },
      },
      required: ['projectId'],
      additionalProperties: false,
    },
    handler: (args, ctx) => ctx.projects.findOne(args.projectId, ctx.userKey),
  },
  {
    name: 'list_invoices',
    description:
      'Lista cobranças (faturas). Sem projectId, lista todas as do admin; com projectId, só as dessa obra. Usa para encontrar uma fatura antes de agir.',
    requiresConfirmation: false,
    parameters: {
      type: 'object',
      properties: {
        projectId: {
          type: 'string',
          description: 'UUID da obra (opcional) para filtrar as faturas',
        },
      },
      additionalProperties: false,
    },
    handler: async (args, ctx) => {
      const rows: any[] = args.projectId
        ? await ctx.invoices.listByProject(args.projectId)
        : await ctx.invoices.listAllAdmin();
      return rows.map((inv) => ({
        id: inv.id,
        number: inv.number,
        status: inv.status,
        total: Number(inv.totalAmount ?? inv.total ?? 0),
        clientName: inv.clientName,
        projectId: inv.projectId,
      }));
    },
  },
  {
    name: 'create_invoice',
    description:
      'Cria uma cobrança (fatura) para uma obra. Fornece projectId (de list_projects), clientName, clientEmail e as linhas (items: descrição, quantidade, preço unitário). NÃO inventes o projectId.',
    requiresConfirmation: true,
    summarize: (a) => {
      const items = Array.isArray(a.items) ? a.items : [];
      const total = items.reduce(
        (s: number, it: any) => s + Number(it.quantity || 0) * Number(it.unitPrice || 0),
        0,
      );
      const lines = [
        `**Obra:** ${a.title ?? a.projectId}`,
        `**Cliente:** ${a.clientName} (${a.clientEmail})`,
        `**Linhas:** ${items.length}`,
        `**Total (s/ taxas):** ${fmtEUR(total)}`,
      ];
      return lines.join('\n');
    },
    parameters: {
      type: 'object',
      properties: {
        projectId: { type: 'string', description: 'UUID da obra' },
        clientName: { type: 'string', description: 'Nome do cliente final (pagador)' },
        clientEmail: { type: 'string', description: 'E-mail do cliente (para o link de pagamento)' },
        phaseId: { type: 'string', description: 'UUID da fase (opcional)' },
        title: { type: 'string', description: 'Título da obra (só para a confirmação)' },
        items: {
          type: 'array',
          description: 'Linhas da fatura',
          items: {
            type: 'object',
            properties: {
              description: { type: 'string' },
              quantity: { type: 'number' },
              unitPrice: { type: 'number', description: 'Preço unitário em euros' },
            },
            required: ['description', 'quantity', 'unitPrice'],
          },
        },
      },
      required: ['projectId', 'clientName', 'clientEmail', 'items'],
      additionalProperties: false,
    },
    handler: (args, ctx) =>
      ctx.invoices.createInvoice({
        projectId: args.projectId,
        phaseId: args.phaseId,
        clientName: args.clientName,
        clientEmail: args.clientEmail,
        items: args.items,
      } as any),
  },
  {
    name: 'list_crews',
    description:
      'Lista as equipas (crews) da organização, com os seus membros. Usa para encontrar a crewId antes de assign_crew — mostra as opções ao operador, não peças o ID.',
    requiresConfirmation: false,
    parameters: { type: 'object', properties: {}, additionalProperties: false },
    handler: async (_args, ctx) => {
      const rows: any[] = (await ctx.crews.list(ctx.userKey)) as any[];
      return rows.map((c) => ({
        crewId: c.id,
        name: c.name,
        members: Array.isArray(c.members)
          ? c.members.map((m: any) => m.worker?.user?.name ?? m.worker?.id).filter(Boolean)
          : undefined,
      }));
    },
  },
  {
    name: 'assign_crew',
    description:
      'Atribui uma equipa (crew) inteira a uma obra. Obtém a crewId com list_crews e o projectId com list_projects. A obra precisa estar num estado que aceite atribuições (ex.: matched).',
    requiresConfirmation: true,
    summarize: (a) =>
      `**Atribuir equipa:** ${a.crewName ?? a.crewId}\n**À obra:** ${a.title ?? a.projectId}`,
    parameters: {
      type: 'object',
      properties: {
        projectId: { type: 'string', description: 'UUID da obra' },
        crewId: { type: 'string', description: 'UUID da equipa (de list_crews)' },
        title: { type: 'string', description: 'Título da obra (só para a confirmação)' },
        crewName: { type: 'string', description: 'Nome da equipa (só para a confirmação)' },
      },
      required: ['projectId', 'crewId'],
      additionalProperties: false,
    },
    handler: (args, ctx) =>
      ctx.crews.assignCrewToProject(ctx.userKey, args.projectId, { crewId: args.crewId }),
  },
  {
    name: 'list_pending_reviews',
    description:
      'Lista as fases à espera de revisão/inspeção (status under_review), com a obra, o worker e as evidências. Usa quando o operador pergunta o que está por validar.',
    requiresConfirmation: false,
    parameters: { type: 'object', properties: {}, additionalProperties: false },
    handler: async (_args, ctx) => {
      const rows: any[] = (await ctx.inspector.getPendingReviews()) as any[];
      return rows.map((p) => ({
        phaseId: p.id,
        phase: p.name,
        projectId: p.project?.id,
        project: p.project?.title,
        worker: p.assignedWorker?.user?.name,
        evidences: Array.isArray(p.evidences) ? p.evidences.length : 0,
      }));
    },
  },
  {
    name: 'generate_report',
    description:
      'Gera um relatório de uma obra (FULL = completo, DAILY_LOG = diário, PHASE_SUMMARY = resumo de fases, PAYMENT_SUMMARY = resumo de pagamentos). Obtém o projectId com list_projects. O relatório é processado em background — após confirmar, usa get_report com o reportId devolvido para obter o link quando estiver pronto.',
    requiresConfirmation: true,
    summarize: (a) =>
      `**Relatório:** ${a.type ?? 'FULL'}\n**Obra:** ${a.title ?? a.projectId}`,
    parameters: {
      type: 'object',
      properties: {
        projectId: { type: 'string', description: 'UUID da obra' },
        type: {
          type: 'string',
          enum: ['FULL', 'DAILY_LOG', 'PHASE_SUMMARY', 'PAYMENT_SUMMARY'],
          description: 'Tipo de relatório',
        },
        title: { type: 'string', description: 'Título da obra (só para a confirmação)' },
      },
      required: ['projectId', 'type'],
      additionalProperties: false,
    },
    handler: (args, ctx) =>
      ctx.reports.create(args.projectId, ctx.userKey, { type: args.type } as any),
  },
  {
    name: 'get_report',
    description:
      'Consulta o estado de um relatório gerado (processamento assíncrono). Usa SEMPRE após generate_report para confirmar se está pronto e obter o link. Aceita reportId (devolvido por generate_report) ou projectId (último relatório da obra). Quando status=COMPLETED, mostra o campo markdown ao operador tal como vem.',
    requiresConfirmation: false,
    parameters: {
      type: 'object',
      properties: {
        reportId: {
          type: 'string',
          description: 'UUID do relatório (campo reportId devolvido por generate_report)',
        },
        projectId: {
          type: 'string',
          description:
            'UUID da obra — devolve o relatório mais recente (alternativa a reportId)',
        },
      },
      additionalProperties: false,
    },
    handler: (args, ctx) =>
      ctx.reports.getReportForAgent(ctx.userKey, {
        reportId: args.reportId,
        projectId: args.projectId,
      }),
  },
  {
    name: 'open_admin_page',
    description:
      'Devolve um link clicável para uma página do painel admin. Usa quando for mais útil o operador abrir a página do que receber os dados em texto. Apresenta SEMPRE o resultado ao operador usando o campo "markdown" tal como vem (formato [texto](link)).',
    requiresConfirmation: false,
    parameters: {
      type: 'object',
      properties: {
        page: {
          type: 'string',
          enum: [
            'dashboard',
            'projects',
            'project',
            'invoices',
            'invoice',
            'dispatch',
            'map',
            'workers',
            'clients',
            'crews',
            'feedback',
            'reviews',
          ],
          description: 'Página a abrir. "project"/"invoice" requerem o id correspondente.',
        },
        id: { type: 'string', description: 'UUID do recurso (para "project" ou "invoice")' },
        label: { type: 'string', description: 'Texto a mostrar no link (opcional)' },
      },
      required: ['page'],
      additionalProperties: false,
    },
    handler: async (args) => {
      const MAP: Record<string, { path: string; label: string; needsId?: boolean }> = {
        dashboard: { path: '/', label: 'Painel' },
        projects: { path: '/projects', label: 'Obras' },
        project: { path: '/projects', label: 'Obra', needsId: true },
        invoices: { path: '/invoices', label: 'Cobranças' },
        invoice: { path: '/invoices', label: 'Cobrança', needsId: true },
        dispatch: { path: '/matching', label: 'Dispatch' },
        map: { path: '/map', label: 'Mapa' },
        workers: { path: '/workers', label: 'Workers' },
        clients: { path: '/clients', label: 'Clientes' },
        crews: { path: '/crews', label: 'Equipas' },
        feedback: { path: '/feedback', label: 'Feedback' },
        reviews: { path: '/inspectors', label: 'Inspeções' },
      };
      const entry = MAP[String(args.page)];
      if (!entry) return { error: `página desconhecida: ${args.page}` };
      const path = entry.needsId && args.id ? `${entry.path}/${args.id}` : entry.path;
      const label = args.label || entry.label;
      return { path, label, markdown: `[${label}](${path})` };
    },
  },
];

export const AGENT_TOOLS_BY_NAME: Map<string, AgentTool> = new Map(
  AGENT_TOOLS.map((t) => [t.name, t]),
);
