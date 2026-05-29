/**
 * Apaga todos os projetos (obras), dados dependentes na BD, histórico de
 * notificações, imagens no Supabase Storage e vídeos/ficheiros locais em uploads/projects.
 *
 * Mantém utilizadores, organizações, workers, templates, ferramentas (tool-images), etc.
 *
 * Uso (em ox-backend):
 *   npx dotenv -e .env.local -- node scripts/delete-all-projects.mjs
 * ou, se só tiveres `.env`:
 *   node scripts/delete-all-projects.mjs
 *
 * Requer: DATABASE_URL, SUPABASE_URL, SUPABASE_SERVICE_KEY (ou SUPABASE_SERVICE_ROLE_KEY)
 */
import 'dotenv/config';
import { createClient } from '@supabase/supabase-js';
import { rm } from 'fs/promises';
import { join } from 'path';
import { PrismaClient, SignatureTarget } from '@prisma/client';

const prisma = new PrismaClient();

const EVIDENCES_BUCKET = 'evidences';
const DOCUMENTS_BUCKET = process.env.DOCUMENTS_STORAGE_BUCKET?.trim() || 'documents';
const REPORTS_BUCKET = process.env.REPORTS_STORAGE_BUCKET?.trim() || 'project-reports';

function requireEnv(...names) {
  for (const name of names) {
    const v = process.env[name]?.trim();
    if (v) return v;
  }
  throw new Error(`Defina uma destas variáveis: ${names.join(', ')}`);
}

/** @param {string} fileUrl @param {string} bucket */
function storagePathFromPublicUrl(fileUrl, bucket) {
  if (!fileUrl || typeof fileUrl !== 'string') return null;
  const marker = `/object/public/${bucket}/`;
  const i = fileUrl.indexOf(marker);
  if (i === -1) return null;
  try {
    return decodeURIComponent(fileUrl.slice(i + marker.length));
  } catch {
    return null;
  }
}

/** @param {import('@supabase/supabase-js').SupabaseClient} supabase @param {string} bucket @param {string} [folder] */
async function listAllStoragePaths(supabase, bucket, folder = '') {
  const paths = [];
  const { data, error } = await supabase.storage.from(bucket).list(folder, {
    limit: 1000,
    sortBy: { column: 'name', order: 'asc' },
  });
  if (error) {
    console.warn(`  list ${bucket}/${folder || '(root)'}: ${error.message}`);
    return paths;
  }
  for (const item of data ?? []) {
    const path = folder ? `${folder}/${item.name}` : item.name;
    if (item.metadata) {
      paths.push(path);
    } else {
      paths.push(...(await listAllStoragePaths(supabase, bucket, path)));
    }
  }
  return paths;
}

/** @param {import('@supabase/supabase-js').SupabaseClient} supabase @param {string} bucket @param {string[]} paths */
async function removeStoragePaths(supabase, bucket, paths) {
  const unique = [...new Set(paths.filter(Boolean))];
  if (!unique.length) return 0;
  let removed = 0;
  for (let i = 0; i < unique.length; i += 100) {
    const batch = unique.slice(i, i + 100);
    const { error } = await supabase.storage.from(bucket).remove(batch);
    if (error) {
      console.warn(`  remove ${bucket} (lote ${i / 100 + 1}): ${error.message}`);
    } else {
      removed += batch.length;
    }
  }
  return removed;
}

/** @param {string[]} projectIds */
async function collectMediaUrls(projectIds) {
  const evidencePaths = [];
  const documentPaths = [];
  const reportPaths = [];
  const localUrls = [];

  const addUrl = (url) => {
    if (!url) return;
    if (url.includes('/uploads/projects/') || url.includes('/uploads/evidences/')) {
      localUrls.push(url);
      return;
    }
    const ev = storagePathFromPublicUrl(url, EVIDENCES_BUCKET);
    if (ev) {
      evidencePaths.push(ev);
      return;
    }
    const doc = storagePathFromPublicUrl(url, DOCUMENTS_BUCKET);
    if (doc) {
      documentPaths.push(doc);
      return;
    }
    const rep = storagePathFromPublicUrl(url, REPORTS_BUCKET);
    if (rep) reportPaths.push(rep);
  };

  const phaseEvidences = await prisma.phaseEvidence.findMany({
    where: { phase: { projectId: { in: projectIds } } },
    select: { url: true },
  });
  for (const row of phaseEvidences) addUrl(row.url);

  const projectEvidences = await prisma.projectEvidence.findMany({
    where: { projectId: { in: projectIds } },
    select: { url: true },
  });
  for (const row of projectEvidences) addUrl(row.url);

  const voiceComments = await prisma.evidenceComment.findMany({
    where: { evidence: { phase: { projectId: { in: projectIds } } } },
    select: { voiceUrl: true },
  });
  for (const row of voiceComments) addUrl(row.voiceUrl);

  const projectVoiceComments = await prisma.projectEvidenceComment.findMany({
    where: { evidence: { projectId: { in: projectIds } } },
    select: { voiceUrl: true },
  });
  for (const row of projectVoiceComments) addUrl(row.voiceUrl);

  const documents = await prisma.projectDocument.findMany({
    where: { projectId: { in: projectIds } },
    select: { fileUrl: true },
  });
  for (const row of documents) addUrl(row.fileUrl);

  const reports = await prisma.projectReport.findMany({
    where: { projectId: { in: projectIds } },
    select: { fileUrl: true },
  });
  for (const row of reports) {
    if (row.fileUrl) addUrl(row.fileUrl);
  }

  const comparisons = await prisma.beforeAfterComparison.findMany({
    where: { projectId: { in: projectIds } },
    select: { beforeUrl: true, afterUrl: true, exportUrl: true },
  });
  for (const row of comparisons) {
    addUrl(row.beforeUrl);
    addUrl(row.afterUrl);
    addUrl(row.exportUrl);
  }

  const walkthroughs = await prisma.aIWalkthrough.findMany({
    where: { projectId: { in: projectIds } },
    select: { audioUrl: true },
  });
  for (const row of walkthroughs) addUrl(row.audioUrl);

  return { evidencePaths, documentPaths, reportPaths, localUrls };
}

/** @param {import('@prisma/client').Prisma.TransactionClient} tx @param {string[]} projectIds */
async function deleteAllProjectsInTx(tx, projectIds) {
  const phaseRows = await tx.projectPhase.findMany({
    where: { projectId: { in: projectIds } },
    select: { id: true },
  });
  const phaseIds = phaseRows.map((r) => r.id);

  const reportRows = await tx.projectReport.findMany({
    where: { projectId: { in: projectIds } },
    select: { id: true },
  });
  const reportIds = reportRows.map((r) => r.id);

  const contractRows = await tx.contract.findMany({
    where: { projectId: { in: projectIds } },
    select: { id: true },
  });
  const contractIds = contractRows.map((r) => r.id);

  const sigOr = [];
  if (phaseIds.length) {
    sigOr.push({ entityType: SignatureTarget.PHASE_VALIDATION, entityId: { in: phaseIds } });
  }
  if (contractIds.length) {
    sigOr.push({ entityType: SignatureTarget.CONTRACT, entityId: { in: contractIds } });
  }
  if (reportIds.length) {
    sigOr.push({ entityType: SignatureTarget.PROJECT_REPORT, entityId: { in: reportIds } });
  }
  if (sigOr.length) {
    await tx.digitalSignature.deleteMany({ where: { OR: sigOr } });
  }

  await tx.payment.deleteMany({
    where: { escrow: { contract: { projectId: { in: projectIds } } } },
  });

  await tx.escrowTxn.deleteMany({
    where: { contract: { projectId: { in: projectIds } } },
  });

  await tx.contract.deleteMany({
    where: { projectId: { in: projectIds } },
  });

  await tx.phaseEvidence.deleteMany({
    where: { phase: { projectId: { in: projectIds } } },
  });

  await tx.projectInvite.deleteMany({
    where: { projectId: { in: projectIds } },
  });

  await tx.projectPhase.deleteMany({
    where: { projectId: { in: projectIds } },
  });

  const deletedProjects = await tx.project.deleteMany({
    where: { id: { in: projectIds } },
  });

  const deletedNotifications = await tx.notification.deleteMany();

  return { projects: deletedProjects.count, notifications: deletedNotifications.count };
}

/** @param {import('@supabase/supabase-js').SupabaseClient} supabase */
async function purgeProjectStorage(supabase, collected) {
  console.log('A limpar ficheiros no Supabase Storage...');

  const evidenceFromDb = collected.evidencePaths;
  const evidenceOrphans = [
    ...(await listAllStoragePaths(supabase, EVIDENCES_BUCKET, 'phases')),
    ...(await listAllStoragePaths(supabase, EVIDENCES_BUCKET, 'projects')),
  ];
  const nEv = await removeStoragePaths(supabase, EVIDENCES_BUCKET, [
    ...evidenceFromDb,
    ...evidenceOrphans,
  ]);
  console.log(`  ${EVIDENCES_BUCKET}: ${nEv} objeto(s) removido(s).`);

  const nDoc = await removeStoragePaths(supabase, DOCUMENTS_BUCKET, collected.documentPaths);
  console.log(`  ${DOCUMENTS_BUCKET}: ${nDoc} objeto(s) removido(s).`);

  const nRep = await removeStoragePaths(supabase, REPORTS_BUCKET, collected.reportPaths);
  console.log(`  ${REPORTS_BUCKET}: ${nRep} objeto(s) removido(s).`);
}

async function purgeLocalProjectUploads() {
  const uploadsRoot = join(process.cwd(), 'uploads', 'projects');
  try {
    await rm(uploadsRoot, { recursive: true, force: true });
    console.log(`Pasta local removida: ${uploadsRoot}`);
  } catch (e) {
    console.warn(`Aviso ao remover uploads locais: ${e.message}`);
  }
}

async function main() {
  const projects = await prisma.project.findMany({
    select: { id: true, title: true },
  });
  if (projects.length === 0) {
    console.log('Nenhum projeto na base de dados.');
    const notifCount = await prisma.notification.count();
    if (notifCount > 0) {
      const { count } = await prisma.notification.deleteMany();
      console.log(`Removidas ${count} notificação(ões).`);
    }
    await purgeLocalProjectUploads();
    return;
  }

  console.log(`A remover ${projects.length} projeto(s) e media associada...`);
  const projectIds = projects.map((p) => p.id);

  const collected = await collectMediaUrls(projectIds);
  console.log(
    `URLs recolhidas: ${collected.evidencePaths.length} evidência(s), ` +
      `${collected.documentPaths.length} documento(s), ${collected.reportPaths.length} relatório(s), ` +
      `${collected.localUrls.length} ficheiro(s) local(is) referenciados na BD.`,
  );

  const supabaseUrl = requireEnv('SUPABASE_URL');
  const serviceKey = requireEnv('SUPABASE_SERVICE_KEY', 'SUPABASE_SERVICE_ROLE_KEY');
  const supabase = createClient(supabaseUrl, serviceKey);

  const { projects: deletedProjectCount, notifications: deletedNotificationCount } =
    await prisma.$transaction(
      (tx) => deleteAllProjectsInTx(tx, projectIds),
      { timeout: 120_000 },
    );
  console.log(`Removidos ${deletedProjectCount} projeto(s) na base de dados.`);
  console.log(`Removidas ${deletedNotificationCount} notificação(ões).`);

  await purgeProjectStorage(supabase, collected);
  await purgeLocalProjectUploads();

  console.log('Concluído.');
}

main()
  .catch((e) => {
    console.error(e);
    process.exitCode = 1;
  })
  .finally(() => prisma.$disconnect());
