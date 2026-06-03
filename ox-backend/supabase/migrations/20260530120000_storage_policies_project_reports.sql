-- RLS: bucket project-reports (PDFs gerados pelo ReportProcessor com service role).
-- Leitura pública para URLs /object/public/project-reports/... (admin, agente, cliente).

drop policy if exists "project_reports_public_read" on storage.objects;
drop policy if exists "project_reports_auth_insert" on storage.objects;
drop policy if exists "project_reports_auth_update" on storage.objects;
drop policy if exists "project_reports_auth_delete" on storage.objects;

create policy "project_reports_public_read"
on storage.objects for select
to public
using (bucket_id = 'project-reports');

create policy "project_reports_auth_insert"
on storage.objects for insert
to authenticated
with check (bucket_id = 'project-reports');

create policy "project_reports_auth_update"
on storage.objects for update
to authenticated
using (bucket_id = 'project-reports')
with check (bucket_id = 'project-reports');

create policy "project_reports_auth_delete"
on storage.objects for delete
to authenticated
using (bucket_id = 'project-reports');
