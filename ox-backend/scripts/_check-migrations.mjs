require('dotenv').config({ path: '.env.local' });
const { PrismaClient } = require('@prisma/client');

async function main() {
  const p = new PrismaClient();
  try {
    const cols = await p.$queryRaw`
      SELECT column_name FROM information_schema.columns
      WHERE table_schema = 'public' AND table_name = 'ProjectPhase'
        AND column_name IN ('scheduledStartAt', 'scheduledEndAt')
    `;
    console.log('columns', cols);

    const migrations = await p.$queryRaw`
      SELECT migration_name, finished_at, rolled_back_at, logs
      FROM _prisma_migrations
      WHERE migration_name LIKE ${'%dispatch%'}
         OR finished_at IS NULL
      ORDER BY started_at DESC
      LIMIT 8
    `;
    console.log('migrations', migrations);
  } finally {
    await p.$disconnect();
  }
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
