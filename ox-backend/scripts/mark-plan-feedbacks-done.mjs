/**
 * Marca feedbacks do PLANO_MELHORIAS_FEEDBACK.md como done/dismissed.
 *
 * Uso (ox-backend): node scripts/mark-plan-feedbacks-done.mjs
 * Carrega .env.local depois .env (DATABASE_URL).
 */
import { config } from 'dotenv';
import { PrismaClient } from '@prisma/client';

// override: true — .env não pode sobrescrever o Postgres local (54322)
config({ path: '.env.local', override: true });

const prisma = new PrismaClient();

/** Prefixos de 8 chars do id UUID no quadro. */
const MARK_DONE = [
  'a3c697a1', // BUG1
  '7933f014', // BUG1 dup
  'f4fec19d', // B1
  'cb2edfe2', // A3
  '406be30a', // A6
  '67bcdd35', // A2
  '31dff753', // W2
  '15490001', // D1
  'd857a5b6', // A1
  'd9016436', // A4
  'd0ccfc1a', // C1
  '3ed130b0', // A5
  '7a59ab80', // BUG2
];

const MARK_DISMISSED = ['a58c9b0f']; // teste

async function patchByPrefixes(prefixes, status) {
  let updated = 0;
  for (const prefix of prefixes) {
    const rows = await prisma.feedback.findMany({
      where: { id: { startsWith: prefix } },
      select: { id: true, status: true },
    });
    for (const row of rows) {
      if (row.status === status) continue;
      await prisma.feedback.update({
        where: { id: row.id },
        data: { status },
      });
      console.log(`${status}: ${row.id}`);
      updated += 1;
    }
    if (rows.length === 0) {
      console.warn(`Nenhum feedback com prefixo ${prefix}`);
    }
  }
  return updated;
}

async function main() {
  const done = await patchByPrefixes(MARK_DONE, 'done');
  const dismissed = await patchByPrefixes(MARK_DISMISSED, 'dismissed');
  console.log(`\nTotal: ${done} → done, ${dismissed} → dismissed`);
}

main()
  .catch((e) => {
    console.error(e);
    process.exit(1);
  })
  .finally(() => prisma.$disconnect());
