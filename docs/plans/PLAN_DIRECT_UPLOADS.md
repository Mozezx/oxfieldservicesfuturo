# Plano: Upload direto dos apps Flutter → Supabase Storage

## Contexto

Atualmente todos os arquivos (fotos, vídeos, documentos) passam pelo backend antes de chegar ao Supabase:

```
Flutter → multipart POST → NestJS (300 MB em RAM) → Supabase Storage
```

O objetivo é eliminar o backend como intermediário de bytes:

```
Flutter → Supabase Storage (direto, autenticado)
Flutter → Backend JSON POST (apenas metadados: path, GPS, tipo...)
Backend → registra no DB + dispara AI caption / OCR
```

O avatar já funciona assim. Vamos estender o padrão para todas as mídias.

---

## Arquitetura nova

```
┌─────────────────────────────────────────────┐
│  Flutter app (supabase_flutter já autenticado) │
│                                             │
│  1. Supabase.instance.client.storage        │
│     .from('evidences')                      │
│     .upload(storagePath, File(...))         │  ← upload direto, sem backend
│                                             │
│  2. dio.post('/phases/{id}/evidence/register', │
│     data: { storagePath, mimeType, ...gps })│  ← só metadados (JSON)
└─────────────────────────────────────────────┘

┌─────────────────────────────────────────────┐
│  Backend (NestJS)                           │
│  - Valida acesso ao projeto/fase            │
│  - Registra URL no banco                    │
│  - Dispara AI caption / OCR (async)         │
│  - SEM leitura de arquivo em RAM            │
└─────────────────────────────────────────────┘
```

---

## Buckets e RLS no Supabase

### M1 — Configurar RLS nos buckets (Supabase Dashboard)

Para cada bucket abaixo, adicionar política de INSERT para usuários autenticados:

| Bucket | Path de upload | RLS INSERT |
|--------|---------------|------------|
| `evidences` | `phases/{phaseId}/...` e `projects/{projectId}/...` | `auth.role() = 'authenticated'` |
| `documents` | `{orgId}/{projectId}/...` | `auth.role() = 'authenticated'` |

**Política SQL para o bucket `evidences`:**
```sql
CREATE POLICY "Authenticated users can upload evidences"
ON storage.objects FOR INSERT
TO authenticated
WITH CHECK (bucket_id = 'evidences');
```

**Política SQL para o bucket `documents`:**
```sql
CREATE POLICY "Authenticated users can upload documents"
ON storage.objects FOR INSERT
TO authenticated
WITH CHECK (bucket_id = 'documents');
```

> A validação de negócio (quem pode subir para qual fase/projeto) continua no backend
> no endpoint de registro. O RLS garante apenas que usuários autenticados podem inserir.

**Configurar `fileSizeLimit` nos buckets:**
- `evidences`: `314572800` (300 MB)
- `documents`: `41943040` (40 MB)

---

## Backend — novos endpoints de registro

### M2 — `POST /phases/:id/evidence/register`

**Arquivo:** `ox-backend/src/modules/phases/evidence.service.ts` + `phases.controller.ts`

Substitui o upload multipart por um endpoint JSON que recebe apenas metadados:

```typescript
// DTO
class RegisterEvidenceDto {
  storagePath: string;   // ex: "phases/uuid/idempotency-key.mp4"
  mimeType: string;
  size: number;          // bytes (para validação)
  latitude?: number;
  longitude?: number;
  gpsAccuracy?: number;
  capturedAt?: string;
}
```

**Lógica do service:**
1. Validar que o usuário tem acesso à fase
2. Validar `mimeType` (mesmo whitelist atual)
3. Validar `size` ≤ 300 MB
4. Verificar idempotência (extrair chave do `storagePath`)
5. Montar URL pública: `supabase.storage.from('evidences').getPublicUrl(storagePath)`
6. Registrar no banco (`phaseEvidence.create`)
7. Disparar AI caption para imagens (já existente)

> Manter o endpoint multipart antigo por enquanto com `@deprecated` para não quebrar
> versões antigas dos apps até a release ser distribuída.

### M3 — `POST /projects/:id/evidences/register`

**Arquivo:** `ox-backend/src/modules/projects/project-evidence.service.ts` + controller

```typescript
class RegisterProjectEvidenceDto {
  storagePath: string;
  mimeType: string;
  size: number;
  latitude?: number;
  longitude?: number;
  gpsAccuracy?: number;
  capturedAt?: string;
  note?: string;
}
```

Mesma lógica do M2.

### M4 — `POST /projects/:id/documents/register`

**Arquivo:** `ox-backend/src/modules/documents/documents.service.ts` + controller

```typescript
class RegisterDocumentDto {
  storagePath: string;
  mimeType: string;
  size: number;
  type: ProjectDocumentType;  // CONTRACT | RECEIPT | BLUEPRINT | etc.
  fileName: string;
  phaseId?: string;
}
```

Mesma lógica + disparo de OCR para imagens.

---

## Flutter — Worker App

### M5 — Utilitário de upload direto ao Supabase

**Arquivo novo:** `ox-app-worker/lib/core/storage/supabase_upload.dart`

```dart
class SupabaseUpload {
  static Future<String> uploadFile({
    required String bucket,
    required String storagePath,
    required File file,
    required String contentType,
    bool upsert = false,
  }) async {
    await Supabase.instance.client.storage
        .from(bucket)
        .upload(
          storagePath,
          file,
          fileOptions: FileOptions(contentType: contentType, upsert: upsert),
        );
    return Supabase.instance.client.storage
        .from(bucket)
        .getPublicUrl(storagePath);
  }
}
```

### M6 — Atualizar `evidence_sync.dart` (offline queue)

**Arquivo:** `ox-app-worker/lib/core/sync/evidence_sync.dart`

Mudar `_executeUploadPhoto` / `_executeUploadVideo` de:
```dart
// Antes: multipart POST com o arquivo
await postMultipartWithRetries(dio: dio, path: endpoint, data: formData);
```

Para:
```dart
// Depois: upload direto + registro JSON
final ext = path.extension(item.localFilePath);
final storagePath = 'phases/${item.entityId}/${item.id}$ext';

// Passo 1: upload direto ao Supabase (idempotente via upsert)
await SupabaseUpload.uploadFile(
  bucket: 'evidences',
  storagePath: storagePath,
  file: File(item.localFilePath),
  contentType: item.mimeType,
  upsert: true,
);

// Passo 2: registrar no backend (JSON)
await dio.post(
  '/phases/${item.entityId}/evidence/register',
  data: {
    'storagePath': storagePath,
    'mimeType': item.mimeType,
    'size': await File(item.localFilePath).length(),
    if (item.latitude != null) 'latitude': item.latitude,
    if (item.longitude != null) 'longitude': item.longitude,
    if (item.gpsAccuracy != null) 'gpsAccuracy': item.gpsAccuracy,
    if (item.capturedAtIso != null) 'capturedAt': item.capturedAtIso,
  },
  options: Options(headers: {'x-idempotency-key': item.id}),
);
```

> O `item.id` do outbox serve como idempotency key — o `storagePath` inclui o ID,
> então retry de Supabase é idempotente (`upsert: true`) e retry do backend
> também (chave no header).

Fazer o mesmo para `uploadProjectPhoto`, `uploadProjectVideo`.

### M7 — Atualizar `job_documents_provider.dart`

**Arquivo:** `ox-app-worker/lib/features/jobs/job_documents_provider.dart`

```dart
// Antes
await postMultipartWithRetries(dio: dio, path: endpoint, data: formData);

// Depois
final storagePath = '$orgId/$projectId/${DateTime.now().millisecondsSinceEpoch}-$fileName';
await SupabaseUpload.uploadFile(
  bucket: 'documents',
  storagePath: storagePath,
  file: File(filePath),
  contentType: _mimeOf(fileName),
);
await dio.post(
  ApiEndpoints.projectDocuments(projectId),
  data: {
    'storagePath': storagePath,
    'mimeType': _mimeOf(fileName),
    'size': await File(filePath).length(),
    'type': type.value,
    'fileName': fileName,
  },
);
```

> Será necessário expor o `organizationId` para montar o path. Pode ser obtido
> do provider de projeto ou adicionado ao endpoint de registro pelo backend
> (backend conhece o orgId via projectId).

---

## Arquivos a modificar

| Arquivo | O que muda |
|---------|-----------|
| Supabase Dashboard | Adicionar RLS INSERT nos buckets `evidences` e `documents` |
| `ox-backend/src/modules/phases/phases.controller.ts` | Novo endpoint `POST /phases/:id/evidence/register` |
| `ox-backend/src/modules/phases/evidence.service.ts` | Método `register()` sem Multer |
| `ox-backend/src/modules/projects/project-evidence.controller.ts` | Novo endpoint `/evidences/register` |
| `ox-backend/src/modules/projects/project-evidence.service.ts` | Método `register()` |
| `ox-backend/src/modules/documents/documents.controller.ts` | Novo endpoint `/documents/register` |
| `ox-backend/src/modules/documents/documents.service.ts` | Método `register()` |
| `ox-app-worker/lib/core/storage/supabase_upload.dart` | **Novo** — utilitário de upload |
| `ox-app-worker/lib/core/sync/evidence_sync.dart` | Trocar multipart → Supabase + JSON |
| `ox-app-worker/lib/features/jobs/job_documents_provider.dart` | Trocar multipart → Supabase + JSON |

**Não mudam:** `signatures.service.ts` (gerado server-side), `tools.service.ts` (admin only), `avatar_upload.dart` (já direto).

---

## Ordem de implementação recomendada

1. **M1** — RLS no Supabase Dashboard (sem código, feito via UI)
2. **M2/M3/M4** — Endpoints de registro no backend (deploy no VPS)
3. **M5** — `supabase_upload.dart` no worker
4. **M6** — `evidence_sync.dart` (offline queue) — maior impacto
5. **M7** — `job_documents_provider.dart` (documentos)
6. Testar e remover endpoints multipart antigos

---

## Verificação

1. Fazer upload de foto → verificar que a URL no banco é `supabase.co/storage/...` e chegou sem passar pelo backend
2. Fazer upload de vídeo grande (>50 MB) → confirmar que o servidor não tem pico de RAM
3. Colocar app em modo avião → upload → religar internet → verificar que a queue processa corretamente (2 passos)
4. Repetir upload com mesma idempotency key → confirmar sem duplicata no banco
5. Verificar AI caption dispara para fotos e OCR para documentos PDF/imagem
