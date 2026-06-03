import { ProjectsService } from '../projects/projects.service';
import { WorkersService } from '../workers/workers.service';
import { PaymentsService } from '../payments/payments.service';

/**
 * Contexto injetado em cada handler de tool do assistente do TRABALHADOR.
 * Ao contrário do agente do admin, este só faz LEITURA e está sempre limitado
 * ao próprio trabalhador autenticado (`userId`). Nenhuma tool escala privilégios
 * além do que a app do trabalhador já consegue ler pela API normal.
 */
export interface WorkerAgentToolContext {
  /** id interno (Prisma) do utilizador autenticado. */
  userId: string;
  /** Chave de visualização passada aos serviços (igual ao userId). */
  userKey: string;
  projects: ProjectsService;
  workers: WorkersService;
  payments: PaymentsService;
  /** Cache da resolução worker↔user dentro de um mesmo turno (undefined = ainda não resolvido). */
  _workerRow?: { id: string; accessTier: unknown } | null;
}

export interface WorkerAgentTool {
  name: string;
  description: string;
  /** JSON Schema dos parâmetros (formato function calling OpenAI). */
  parameters: Record<string, unknown>;
  handler: (
    args: Record<string, any>,
    ctx: WorkerAgentToolContext,
  ) => Promise<unknown>;
}

/** Resolve (uma vez por turno) a linha `Worker` do utilizador autenticado. */
async function resolveWorker(
  ctx: WorkerAgentToolContext,
): Promise<{ id: string; accessTier: unknown } | null> {
  if (ctx._workerRow !== undefined) return ctx._workerRow;
  const row = await ctx.projects.findWorkerForAppUser(ctx.userId);
  ctx._workerRow = row ?? null;
  return ctx._workerRow;
}

function rowsOf(res: any): any[] {
  return Array.isArray(res) ? res : (res?.data ?? res?.items ?? []);
}

export const WORKER_AGENT_TOOLS: WorkerAgentTool[] = [
  {
    name: 'get_my_profile',
    description:
      'Devolve o perfil do próprio trabalhador autenticado: nome, disponibilidade, avaliação (rating), competências (skills) e avaliações recentes. Usa quando o trabalhador pergunta sobre o seu próprio estado/perfil.',
    parameters: { type: 'object', properties: {}, additionalProperties: false },
    handler: (_args, ctx) => ctx.workers.findMe(ctx.userId),
  },
  {
    name: 'list_my_jobs',
    description:
      'Lista os trabalhos (obras/projetos) atribuídos ao próprio trabalhador, com estado, localização e prazo. Usa SEMPRE isto para encontrar um trabalho antes de pedir detalhes. Não vê obras de outros trabalhadores.',
    parameters: {
      type: 'object',
      properties: {
        status: {
          type: 'string',
          description:
            'Filtro opcional por estado: matched, contract_signed, active_escrow, in_execution, closing, closed.',
        },
      },
      additionalProperties: false,
    },
    handler: async (args, ctx) => {
      const worker = await resolveWorker(ctx);
      if (!worker) return { jobs: [], note: 'Sem perfil de trabalhador associado.' };
      const orgIds = await ctx.projects.findOrganizationIdsForUser(ctx.userId);
      const res = await ctx.projects.findAll({
        take: 50,
        workerId: worker.id,
        workerAccessTier: worker.accessTier as any,
        workerOrganizationIds: orgIds,
        ...(args.status ? { status: args.status } : {}),
      });
      const rows = rowsOf(res);
      return rows.map((p) => ({
        id: p.id,
        title: p.title,
        status: p.status,
        location: p.location,
        deadline: p.deadline,
        budget: p.budget != null ? Number(p.budget) : undefined,
        phases: Array.isArray(p.phases) ? p.phases.length : undefined,
      }));
    },
  },
  {
    name: 'get_job_details',
    description:
      'Lê um trabalho específico do próprio trabalhador: estado, fases (nome, estado, horário planeado, worker responsável e nº de evidências) e equipa. Obtém o jobId com list_my_jobs. Falha se o trabalho não for do próprio trabalhador.',
    parameters: {
      type: 'object',
      properties: {
        jobId: { type: 'string', description: 'UUID do trabalho (campo id de list_my_jobs)' },
      },
      required: ['jobId'],
      additionalProperties: false,
    },
    handler: async (args, ctx) => {
      const p: any = await ctx.projects.findOne(args.jobId, ctx.userKey);
      return {
        id: p.id,
        title: p.title,
        status: p.status,
        location: p.location,
        deadline: p.deadline,
        phases: Array.isArray(p.phases)
          ? p.phases.map((ph: any) => ({
              id: ph.id,
              name: ph.name,
              status: ph.status,
              order: ph.order,
              scheduledStartAt: ph.scheduledStartAt,
              scheduledEndAt: ph.scheduledEndAt,
              assignedWorker: ph.assignedWorker?.user?.name,
              evidences: Array.isArray(ph.evidences) ? ph.evidences.length : 0,
            }))
          : [],
        team: Array.isArray(p.assignments)
          ? p.assignments.map((a: any) => a.worker?.user?.name).filter(Boolean)
          : [],
      };
    },
  },
  {
    name: 'list_my_payments',
    description:
      'Lista os pagamentos recebidos pelo próprio trabalhador (valor, data, estado do escrow e o trabalho associado). Usa quando o trabalhador pergunta quanto/quando recebeu.',
    parameters: { type: 'object', properties: {}, additionalProperties: false },
    handler: async (_args, ctx) => {
      const worker = await resolveWorker(ctx);
      if (!worker) return { payments: [], note: 'Sem perfil de trabalhador associado.' };
      const rows: any[] = (await ctx.payments.listWorkerPayments(worker.id)) as any[];
      return rows.map((p) => ({
        id: p.id,
        amount: p.amount,
        status: p.status,
        paidAt: p.paidAt,
        project: p.escrow?.contract?.project?.title,
      }));
    },
  },
];

export const WORKER_AGENT_TOOLS_BY_NAME: Map<string, WorkerAgentTool> = new Map(
  WORKER_AGENT_TOOLS.map((t) => [t.name, t]),
);
