/**
 * Marca feedbacks do PLANO_MELHORIAS_FEEDBACK_WORKER.md como done.
 *
 * Uso (ox-backend): node scripts/mark-worker-feedbacks-done.mjs
 * Carrega .env.local depois .env (DATABASE_URL).
 */
import { config } from 'dotenv';
import { PrismaClient } from '@prisma/client';

config({ path: '.env.local', override: true });

const prisma = new PrismaClient();

/** UUIDs completos dos 5 feedbacks do app worker implementados. */
const MARK_DONE = [
  '540ef30e-7dc9-4431-9d79-5ce897d728cd', // W1 — card home: imagem de fundo + "Abrir execução"
  '89deba89-b52a-4555-8c65-bffe189031b5', // W2 — remover Walkthrough IA + compactar execução
  '434619a3-9814-4970-a9fd-5510ee6392cb', // W3 — remover círculo solto em Meus Pagamentos
  'a64c5848-1459-4e58-8660-50fec51a6e4a', // W4 — compartilhar obra via share sheet nativo
  '4d485e66-d142-4bcc-8ab4-704171ca2347', // W5 — remover card "Impress your customers"
];

async function main() {
  let updated = 0;
  for (const id of MARK_DONE) {
    const row = await prisma.feedback.findUnique({ where: { id }, select: { id: true, status: true } });
    if (!row) { console.warn(`Não encontrado: ${id}`); continue; }
    if (row.status === 'done') { console.log(`já done: ${id}`); continue; }
    await prisma.feedback.update({ where: { id }, data: { status: 'done' } });
    console.log(`done: ${id}`);
    updated++;
  }
  console.log(`\nTotal: ${updated} → done`);
}

main()
  .catch((e) => { console.error(e); process.exit(1); })
  .finally(() => prisma.$disconnect());
