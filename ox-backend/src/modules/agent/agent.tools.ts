import { AdminService } from '../admin/admin.service';
import { ProjectsService } from '../projects/projects.service';
import { TemplatesService } from '../templates/templates.service';
import { PhasesService } from '../phases/phases.service';
import { WorkersService } from '../workers/workers.service';
import { AssignmentsService } from '../assignments/assignments.service';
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
      'Lista as obras (projetos) existentes. Usa SEMPRE isto para encontrar uma obra antes de mudar o status, apagar ou adicionar fases — nunca cries uma obra nova quando o operador se refere a uma já existente.',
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
      'Apaga uma obra EXISTENTE. Só funciona em obras em rascunho (draft). Obtém o projectId com list_projects. NÃO uses create_project para isto.',
    requiresConfirmation: true,
    summarize: (a) => `**Apagar obra:** ${a.title ?? a.projectId}`,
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
    handler: (args, ctx) => ctx.projects.remove(args.projectId, ctx.userKey),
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
];

export const AGENT_TOOLS_BY_NAME: Map<string, AgentTool> = new Map(
  AGENT_TOOLS.map((t) => [t.name, t]),
);
