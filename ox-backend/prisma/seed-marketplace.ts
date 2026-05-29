import { PrismaClient } from '@prisma/client';

const prisma = new PrismaClient();

const CATEGORIES = [
  { name: 'Tinta & Revestimento', slug: 'tinta-revestimento', icon: '🎨', sortOrder: 1 },
  { name: 'Pavimento & Cerâmica', slug: 'pavimento-ceramica', icon: '🪨', sortOrder: 2 },
  { name: 'Elétrica', slug: 'eletrica', icon: '⚡', sortOrder: 3 },
  { name: 'Hidráulica', slug: 'hidraulica', icon: '🔧', sortOrder: 4 },
  { name: 'Ferramentas', slug: 'ferramentas', icon: '🔨', sortOrder: 5 },
  { name: 'Fixação & Parafusos', slug: 'fixacao-parafusos', icon: '🔩', sortOrder: 6 },
  { name: 'Isolamento', slug: 'isolamento', icon: '🧱', sortOrder: 7 },
  { name: 'Portas & Janelas', slug: 'portas-janelas', icon: '🚪', sortOrder: 8 },
  { name: 'Iluminação', slug: 'iluminacao', icon: '💡', sortOrder: 9 },
  { name: 'Jardim & Exterior', slug: 'jardim-exterior', icon: '🌿', sortOrder: 10 },
];

async function main() {
  console.log('Seeding marketplace categories...');

  for (const cat of CATEGORIES) {
    await prisma.materialCategory.upsert({
      where: { slug: cat.slug },
      create: cat,
      update: { name: cat.name, icon: cat.icon, sortOrder: cat.sortOrder },
    });
    console.log(`  ✓ ${cat.name}`);
  }

  console.log(`\nSeed completo: ${CATEGORIES.length} categorias criadas/atualizadas.`);
}

main()
  .catch(e => { console.error(e); process.exit(1); })
  .finally(() => prisma.$disconnect());
