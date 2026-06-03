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

/** Prefixos de 8 chars do id UUID no quadro. Lote 3 (PLANO_MELHORIAS_FEEDBACK_3.md). */
const MARK_DONE = [
  'be3f59d4', // BUG1 — card não fixa na faixa da equipe
  'be20da15', // BUG2 — arrastar fase de equipe → worker
  '52ca5f14', // BUG3 — modal de edição na lane de equipe
  'ad502127', // BUG4 — redimensionar fase na lane de equipe
  'be9bab6e', // BUG5 — handle de redimensionar a bandeja
  'de8ac445', // BUG6 — registros de tempo zerados
  '8315517d', // BUG7 — modal "Eliminar equipe?"
  'e102e5ae', // S1  — filtro "Equipes": ocultar estados vazios de worker
  'f528d745', // M1  — tocar no tempo p/ play/pause + 1 botão
  '5fab3cfb', // M2  — multi-seleção na galeria
  '9f5f4e37', // M3  — qualidade da câmera interna
  '1e6074ff', // M4  — compactar "Nova cobrança"
  '476fb175', // N1  — ícones de equipe na lane do worker sozinho
  'c3a48795', // N2  — card "fantasma" REG na lane
];

const MARK_DISMISSED = [];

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
