/**
 * M10 — Export do dataset ML de estimativa de duração de fases.
 *
 * Lê a materialized view `phase_completion_features` (criada em migration
 * 20260525120000_ml_dataset_view) e exporta um arquivo CSV ou JSONL,
 * com `worker_id` substituído por hash SHA-256 (PII).
 *
 * Uso (a partir da raiz do ox-backend):
 *   npx ts-node -r tsconfig-paths/register scripts/export-ml-dataset.ts \
 *     --org=<organizationId> --out=./dataset.csv [--format=csv|jsonl] \
 *     [--only-completed] [--refresh] [--salt=<segredo>]
 *
 * Flags:
 *   --org              Obrigatório. UUID da organização (isolamento multi-tenant).
 *   --out              Obrigatório. Caminho do ficheiro de saída.
 *   --format           csv (default) ou jsonl.
 *   --only-completed   Inclui apenas fases com status = completed.
 *   --refresh          Faz REFRESH MATERIALIZED VIEW CONCURRENTLY antes do export.
 *   --salt             Salt para o hash de worker_id (default: env ML_EXPORT_SALT
 *                      ou string vazia). Use sempre o mesmo salt para joinabilidade
 *                      entre exports incrementais.
 *
 * Saídas: stdout traz contagem e caminho final; código de saída != 0 em erro.
 */

import 'dotenv/config';
import { createHash } from 'crypto';
import { writeFileSync, mkdirSync } from 'fs';
import { dirname, resolve } from 'path';
import { PrismaClient } from '@prisma/client';

type Args = {
  org: string;
  out: string;
  format: 'csv' | 'jsonl';
  onlyCompleted: boolean;
  refresh: boolean;
  salt: string;
};

function parseArgs(argv: string[]): Args {
  const map = new Map<string, string | true>();
  for (const a of argv.slice(2)) {
    if (!a.startsWith('--')) continue;
    const [k, v] = a.slice(2).split('=', 2);
    map.set(k, v ?? true);
  }
  const org = map.get('org');
  const out = map.get('out');
  if (typeof org !== 'string' || !org) {
    throw new Error('Missing required flag: --org=<organizationId>');
  }
  if (typeof out !== 'string' || !out) {
    throw new Error('Missing required flag: --out=<filepath>');
  }
  const format = (map.get('format') === 'jsonl' ? 'jsonl' : 'csv') as
    | 'csv'
    | 'jsonl';
  return {
    org,
    out: resolve(out),
    format,
    onlyCompleted: map.get('only-completed') === true,
    refresh: map.get('refresh') === true,
    salt:
      (typeof map.get('salt') === 'string' ? (map.get('salt') as string) : '') ||
      process.env.ML_EXPORT_SALT ||
      '',
  };
}

function hashWorker(workerId: string | null, salt: string): string | null {
  if (!workerId) return null;
  return createHash('sha256').update(`${salt}:${workerId}`).digest('hex');
}

function normalize(v: unknown): unknown {
  if (v === null || v === undefined) return v;
  if (typeof v === 'bigint') return Number(v);
  // Prisma Decimal expõe toFixed/toNumber sem ser instância de Number.
  if (typeof v === 'object' && v !== null) {
    const anyV = v as { toNumber?: () => number; constructor?: { name?: string } };
    if (typeof anyV.toNumber === 'function' && anyV.constructor?.name === 'Decimal') {
      return anyV.toNumber();
    }
  }
  return v;
}

function toCsvCell(v: unknown): string {
  const norm = normalize(v);
  if (norm === null || norm === undefined) return '';
  if (Array.isArray(norm)) {
    const s = JSON.stringify(norm);
    return `"${s.replace(/"/g, '""')}"`;
  }
  if (norm instanceof Date) return norm.toISOString();
  if (typeof norm === 'number' || typeof norm === 'boolean') return String(norm);
  const s = typeof norm === 'object' ? JSON.stringify(norm) : String(norm);
  if (s.includes(',') || s.includes('"') || s.includes('\n')) {
    return `"${s.replace(/"/g, '""')}"`;
  }
  return s;
}

async function main() {
  const args = parseArgs(process.argv);
  const prisma = new PrismaClient();

  try {
    if (args.refresh) {
      // CONCURRENTLY evita lock global; aceita staleness leve.
      // Requer unique index (criado na migration).
      process.stdout.write('Refrescando phase_completion_features... ');
      await prisma.$executeRawUnsafe(
        'REFRESH MATERIALIZED VIEW CONCURRENTLY phase_completion_features',
      );
      process.stdout.write('ok\n');
    }

    const filter = args.onlyCompleted ? 'AND is_completed = true' : '';
    const rows = await prisma.$queryRawUnsafe<Record<string, unknown>[]>(
      `SELECT * FROM phase_completion_features
       WHERE organization_id = $1 ${filter}
       ORDER BY phase_created_at ASC`,
      args.org,
    );

    if (rows.length === 0) {
      process.stdout.write(
        `Nenhuma fase encontrada para org=${args.org}. Nada a exportar.\n`,
      );
      process.exit(0);
    }

    // Hash worker_id (PII) + normalização para JSONL (CSV normaliza no toCsvCell).
    for (const r of rows) {
      r.worker_id_hash = hashWorker(r.worker_id as string | null, args.salt);
      delete r.worker_id;
      if (args.format === 'jsonl') {
        for (const [k, v] of Object.entries(r)) r[k] = normalize(v);
      }
    }

    mkdirSync(dirname(args.out), { recursive: true });

    if (args.format === 'jsonl') {
      const body = rows.map((r) => JSON.stringify(r)).join('\n') + '\n';
      writeFileSync(args.out, body, 'utf-8');
    } else {
      const headers = Object.keys(rows[0]);
      const lines: string[] = [headers.join(',')];
      for (const r of rows) {
        lines.push(headers.map((h) => toCsvCell(r[h])).join(','));
      }
      writeFileSync(args.out, lines.join('\n') + '\n', 'utf-8');
    }

    process.stdout.write(
      `Exportadas ${rows.length} fases para ${args.out} (${args.format}, org=${args.org}).\n`,
    );
  } finally {
    await prisma.$disconnect();
  }
}

main().catch((err) => {
  process.stderr.write(`Export falhou: ${err instanceof Error ? err.message : String(err)}\n`);
  process.exit(1);
});
