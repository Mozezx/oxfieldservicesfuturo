-- RLS policies for evidences and documents buckets.
-- Authenticated users (workers, admins) can upload; public can read (buckets are public).

-- ── evidences ────────────────────────────────────────────────────────────────
drop policy if exists "evidences_public_read"    on storage.objects;
drop policy if exists "evidences_auth_insert"    on storage.objects;
drop policy if exists "evidences_auth_update"    on storage.objects;
drop policy if exists "evidences_auth_delete"    on storage.objects;

create policy "evidences_public_read"
on storage.objects for select
to public
using (bucket_id = 'evidences');

create policy "evidences_auth_insert"
on storage.objects for insert
to authenticated
with check (bucket_id = 'evidences');

create policy "evidences_auth_update"
on storage.objects for update
to authenticated
using (bucket_id = 'evidences')
with check (bucket_id = 'evidences');

create policy "evidences_auth_delete"
on storage.objects for delete
to authenticated
using (bucket_id = 'evidences');

-- ── documents ─────────────────────────────────────────────────────────────────
drop policy if exists "documents_public_read"    on storage.objects;
drop policy if exists "documents_auth_insert"    on storage.objects;
drop policy if exists "documents_auth_update"    on storage.objects;
drop policy if exists "documents_auth_delete"    on storage.objects;

create policy "documents_public_read"
on storage.objects for select
to public
using (bucket_id = 'documents');

create policy "documents_auth_insert"
on storage.objects for insert
to authenticated
with check (bucket_id = 'documents');

create policy "documents_auth_update"
on storage.objects for update
to authenticated
using (bucket_id = 'documents')
with check (bucket_id = 'documents');

create policy "documents_auth_delete"
on storage.objects for delete
to authenticated
using (bucket_id = 'documents');
