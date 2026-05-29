# PHASE TIME TRACKING — Plano de Implementação

> Rastreamento de tempo de fases com pausa/retomada automática por geofence,
> resiliência offline e schema otimizado para ML futuro.

**Status:** rascunho aprovado para execução
**Última atualização:** 2026-05-22
**Stack alvo:** NestJS + Prisma + Supabase + Redis (backend) · Flutter + Riverpod + sqflite (worker app) · Next.js (admin)

---

## 1. Visão geral

### 1.1 Objetivo funcional
1. Worker abre a fase atribuída no app e pressiona **Iniciar execução** → cronômetro começa.
2. Se o worker se afastar **mais de 200 m** da localização da obra, o cronômetro **pausa automaticamente** e o sistema regista o motivo.
3. Se o worker retornar a menos de **150 m** (histerese) e a fase ainda estiver `in_progress`, o cronômetro **retoma** automaticamente.
4. Worker pode pausar/retomar manualmente a qualquer momento. Manual sobrepõe geofence enquanto estiver ativo.
5. Quando a fase muda para `under_review`/`completed`, a sessão é fechada definitivamente.
6. Toda a telemetria GPS, eventos de geofence e segmentos de tempo são persistidos de forma estruturada para alimentar modelos de ML de estimativa de duração.

### 1.2 Princípios arquiteturais
- **Source of truth no servidor.** O app gera eventos; o backend deriva tempo total e segmentos.
- **Idempotência por `clientEventId`.** Cada evento tem UUID gerado no device; o backend faz upsert.
- **Offline-first.** Eventos vão sempre primeiro para fila local SQLite; sync em background.
- **Histerese explícita.** Estado do geofence é distinto da distância pontual (evita flicker).
- **Schema ML-ready desde o início.** Telemetria bruta e features derivadas armazenadas separadamente.

### 1.3 Mapa de impacto no repositório existente
| Componente | Diretório | Tipo de mudança |
|---|---|---|
| Schema | `ox-backend/prisma/schema.prisma` | +5 modelos, +2 enums, +3 campos no `Project` |
| Backend module | `ox-backend/src/modules/time-tracking/` | novo módulo |
| Backend phases | `ox-backend/src/modules/phases/` | hook em `updateStatus` |
| Worker location | `ox-app-worker/lib/core/location/` | refactor + background service |
| Worker timer | `ox-app-worker/lib/features/execution/time/` | nova feature |
| Worker sync | `ox-app-worker/lib/core/sync/` | nova fila `time_events_sync.dart` |
| Admin UI | `ox-admin/components/features/projects/` | novo painel "Tempo da fase" |
| Admin form | `ox-admin/components/features/projects/CreateProject.tsx` | seletor de coordenadas |

---

## 2. Modelos de dados

### 2.1 Novos enums

```prisma
enum PhaseTimeSessionStatus {
  ACTIVE        // criada e ainda não fechada
  CLOSED        // fase passou para under_review/completed
  ABANDONED     // worker desatribuído antes de fechar
}

enum PhaseTimeSegmentReason {
  MANUAL_START          // primeiro segmento da sessão (worker clicou iniciar)
  MANUAL_RESUME         // worker retomou manualmente após pausa manual
  GEOFENCE_ENTER        // retomado por entrar na zona (histerese)
  MANUAL_PAUSE          // worker pausou manualmente
  GEOFENCE_EXIT         // pausa por sair da zona (histerese)
  APP_TERMINATED        // app foi morto pelo SO → encerrado no próximo sync
  PHASE_CLOSED          // fase saiu de in_progress
  ASSIGNMENT_REMOVED    // worker foi desatribuído
}

enum GeofenceEventKind {
  ENTER
  EXIT
  DWELL              // ping enquanto está dentro (cada N segundos)
  OUTSIDE_SAMPLE     // ping enquanto está fora
}
```

### 2.2 Extensão do modelo `Project`

```prisma
model Project {
  // ... campos existentes
  /// Latitude da obra em graus decimais (WGS84). Necessário para geofencing.
  latitude        Float?
  /// Longitude da obra em graus decimais (WGS84).
  longitude       Float?
  /// Raio do geofence em metros. Default 200; admin pode ajustar por obra.
  geofenceRadiusM Int   @default(200)
}
```

> **Decisão:** mantemos `location: String` como rótulo legível para humanos
> (ex.: "Rua das Flores, 12"). `latitude`/`longitude` são opcionais para não
> quebrar projetos existentes — mas o app **não permite iniciar timer** sem
> elas (ver M3).

### 2.3 `PhaseTimeSession` — sessão macro

```prisma
model PhaseTimeSession {
  id              String                 @id @default(uuid())
  phaseId         String
  phase           ProjectPhase           @relation(fields: [phaseId], references: [id], onDelete: Cascade)
  workerId        String
  worker          Worker                 @relation(fields: [workerId], references: [id])
  status          PhaseTimeSessionStatus @default(ACTIVE)

  /// Snapshot da geofence no momento da criação (auditoria + ML).
  anchorLatitude  Float
  anchorLongitude Float
  anchorRadiusM   Int

  /// Soma das durações de todos os segmentos com endedAt != null.
  /// Recalculado pelo backend a cada novo evento; nunca confiar no client.
  totalActiveMs   BigInt @default(0)

  openedAt        DateTime @default(now())
  closedAt        DateTime?

  segments        PhaseTimeSegment[]
  geofenceEvents  GeofenceEvent[]
  locationPings   LocationPing[]

  @@index([phaseId, status])
  @@index([workerId, status])
  @@map("phase_time_sessions")
}
```

### 2.4 `PhaseTimeSegment` — segmentos ativos

```prisma
model PhaseTimeSegment {
  id              String                 @id @default(uuid())
  sessionId       String
  session         PhaseTimeSession       @relation(fields: [sessionId], references: [id], onDelete: Cascade)

  startedAt       DateTime
  startReason     PhaseTimeSegmentReason

  endedAt         DateTime?
  endReason       PhaseTimeSegmentReason?

  /// Duração em ms, calculada quando endedAt é setado. Indexado para queries de ML.
  durationMs      BigInt?

  /// GPS no momento do início (snapshot — pode ser null se ainda offline).
  startLatitude   Float?
  startLongitude  Float?
  startAccuracyM  Float?

  endLatitude     Float?
  endLongitude    Float?
  endAccuracyM    Float?

  /// UUID gerado no device para idempotência.
  clientStartEventId String  @unique
  clientEndEventId   String? @unique

  createdAt       DateTime @default(now())

  @@index([sessionId, startedAt])
  @@map("phase_time_segments")
}
```

### 2.5 `GeofenceEvent` — log de eventos

```prisma
model GeofenceEvent {
  id              String            @id @default(uuid())
  sessionId       String
  session         PhaseTimeSession  @relation(fields: [sessionId], references: [id], onDelete: Cascade)

  kind            GeofenceEventKind
  latitude        Float
  longitude       Float
  accuracyM       Float?
  distanceToAnchorM Float           // calculado no servidor a partir da anchor

  occurredAt      DateTime
  receivedAt      DateTime          @default(now())

  clientEventId   String            @unique

  @@index([sessionId, occurredAt])
  @@map("geofence_events")
}
```

### 2.6 `LocationPing` — telemetria GPS bruta (ML)

```prisma
model LocationPing {
  id              String   @id @default(uuid())
  sessionId       String
  session         PhaseTimeSession @relation(fields: [sessionId], references: [id], onDelete: Cascade)

  capturedAt      DateTime
  latitude        Float
  longitude       Float
  accuracyM       Float?
  altitudeM       Float?
  headingDeg      Float?
  speedMps        Float?
  batteryPct      Int?
  /// Activity hint do SO (still | walking | running | in_vehicle | unknown).
  activity        String?
  /// Se o ping foi capturado em foreground ou background.
  isForeground    Boolean  @default(true)

  clientEventId   String   @unique

  @@index([sessionId, capturedAt])
  @@map("location_pings")
}
```

> **Por que ping separado de geofence event?**
> `LocationPing` é a telemetria bruta de alta frequência (1–5 min). `GeofenceEvent`
> é uma transição de estado (raro). Modelos de ML treinarão sobre pings; dashboards
> agregam eventos. Manter separados evita misturar volumes díspares.

### 2.7 Vistas/agregações úteis

```prisma
model PhaseTimeStats {
  phaseId               String   @id
  phase                 ProjectPhase @relation(fields: [phaseId], references: [id], onDelete: Cascade)

  /// Soma de todas as sessões ativas/fechadas da fase.
  totalActiveMs         BigInt   @default(0)
  /// Quantidade de pausas por geofence (proxy de "ida ao carro/almoço").
  geofencePauseCount    Int      @default(0)
  /// Distância máxima já registada do anchor (debug + ML).
  maxDistanceFromAnchorM Float?
  /// Last update — invalidação para o frontend.
  updatedAt             DateTime @updatedAt

  @@map("phase_time_stats")
}
```

> Atualizada por trigger no service do backend a cada evento processado.
> Alternativa: materialized view PostgreSQL refrescada com cron. Recomendo
> tabela mantida pela aplicação para baixa latência no admin.

---

## 3. Milestones

Os milestones são **ordenados por dependência**. Cada um deve ser mergeado e testado
antes do seguinte. Marcar `✅` neste documento ao concluir.

### Resumo

| # | Milestone | Esforço | Bloqueia | Status |
|---|---|---|---|---|
| M1 | Schema Prisma + migração | 0.5d | M2, M3 | ✅ |
| M2 | Backend: módulo `time-tracking` (REST) | 2d | M6, M9 | ✅ |
| M3 | Coordenadas em Project (admin + DTO) | 1d | M6 | ✅ |
| M4 | Worker app: background location (Android) | 2d | M6 | ✅ |
| M5 | Worker app: background location (iOS) | 1.5d | M6 | ✅ |
| M6 | Worker app: máquina de estados + histerese | 2d | M7, M8 | ✅ |
| M7 | Worker app: fila offline + sync | 1.5d | M8 | ✅ |
| M8 | Worker app: UI do cronômetro | 1d | — | ✅ |
| M9 | Admin web: painel de tempo da fase | 1.5d | — | ✅ |
| M10 | Schema/script de exportação para ML | 1d | — | ✅ |
| **Total** | | **~14d** | | |

---

## M1 — Schema Prisma + migração

**Esforço:** 0.5d
**Depende de:** nada
**Habilita:** M2, M3

### Arquivos a modificar/criar
- `ox-backend/prisma/schema.prisma` — adicionar enums e modelos da seção 2
- `ox-backend/prisma/migrations/<timestamp>_phase_time_tracking/migration.sql` — gerada via `prisma migrate dev --name phase_time_tracking`

### Passos
1. Adicionar enums `PhaseTimeSessionStatus`, `PhaseTimeSegmentReason`, `GeofenceEventKind`.
2. Adicionar campos `latitude`, `longitude`, `geofenceRadiusM` ao `Project`.
3. Adicionar back-relations em `ProjectPhase` e `Worker`:
   ```prisma
   // em ProjectPhase
   timeSessions PhaseTimeSession[]
   timeStats    PhaseTimeStats?

   // em Worker
   timeSessions PhaseTimeSession[]
   ```
4. Rodar `npx prisma migrate dev --name phase_time_tracking` em ambiente local.
5. Conferir migration SQL gerado — em particular se os índices compostos foram criados.

### Edge cases
- **Projetos existentes sem coords:** migração deve manter `latitude`/`longitude` como nullable. M3 trata o backfill via admin manual.
- **BigInt em Prisma:** confirmar que `BigInt` é suportado no client gerado (Node 18+). Caso contrário, usar `Decimal` com escala 0.
- **Cascade vs SetNull:** `onDelete: Cascade` nas sessões; um delete de fase apaga sessões. Documentar isso no contrato.

### Critério de pronto
- [ ] `npx prisma migrate dev` aplica sem warnings.
- [ ] `npx prisma generate` gera tipos sem erro.
- [ ] `npx prisma studio` mostra as novas tabelas vazias.

---

## M2 — Backend: módulo `time-tracking`

**Esforço:** 2d
**Depende de:** M1
**Habilita:** M6 (worker chama os endpoints), M9 (admin lê)

### Estrutura de pastas
```
ox-backend/src/modules/time-tracking/
├── time-tracking.module.ts
├── time-tracking.controller.ts
├── time-tracking.service.ts
├── geofence.service.ts          // cálculo de distância + histerese
├── stats.service.ts             // atualização de PhaseTimeStats
└── dto/
    ├── start-session.dto.ts
    ├── append-segment.dto.ts
    ├── geofence-event.dto.ts
    ├── location-ping-batch.dto.ts
    └── close-session.dto.ts
```

Registrar no `app.module.ts`:
```typescript
imports: [..., TimeTrackingModule]
```

### Endpoints (REST, prefixo `/time-tracking`)

| Método | Rota | Role | Descrição |
|---|---|---|---|
| `POST` | `/phases/:phaseId/sessions` | worker | Abre/recupera sessão ativa da fase para o worker autenticado |
| `POST` | `/sessions/:sessionId/segments` | worker | Cria/encerra segmento (idempotente por `clientStartEventId`/`clientEndEventId`) |
| `POST` | `/sessions/:sessionId/geofence-events` | worker | Registra evento de geofence (em lote opcional) |
| `POST` | `/sessions/:sessionId/location-pings` | worker | Envia batch de pings GPS |
| `POST` | `/sessions/:sessionId/close` | worker, system | Fecha sessão (chamado por hook de phase status) |
| `GET`  | `/phases/:phaseId/time-summary` | client, worker, admin | Retorna `{ totalActiveMs, isRunning, currentSegmentStartedAt, geofencePauseCount }` |
| `GET`  | `/phases/:phaseId/sessions` | admin | Lista sessões + segmentos (para painel) |
| `GET`  | `/sessions/:sessionId/timeline` | admin | Timeline cronológica unificada (segments + geofence events) |

### DTOs principais

```typescript
// start-session.dto.ts
export class StartSessionDto {
  @IsUUID() clientEventId: string;
  @IsNumber() @Min(-90) @Max(90) currentLatitude: number;
  @IsNumber() @Min(-180) @Max(180) currentLongitude: number;
  @IsOptional() @IsNumber() currentAccuracyM?: number;
  @IsDateString() occurredAt: string;
}

// append-segment.dto.ts
export class AppendSegmentDto {
  /// Se omitido → criar segmento novo (open). Se presente → fechar segmento existente.
  @IsOptional() @IsUUID() segmentId?: string;

  @IsUUID() clientEventId: string;
  @IsDateString() occurredAt: string;
  @IsEnum(PhaseTimeSegmentReason) reason: PhaseTimeSegmentReason;

  @IsOptional() @IsNumber() latitude?: number;
  @IsOptional() @IsNumber() longitude?: number;
  @IsOptional() @IsNumber() accuracyM?: number;
}

// location-ping-batch.dto.ts
export class LocationPingDto {
  @IsUUID() clientEventId: string;
  @IsDateString() capturedAt: string;
  @IsNumber() latitude: number;
  @IsNumber() longitude: number;
  @IsOptional() @IsNumber() accuracyM?: number;
  @IsOptional() @IsNumber() altitudeM?: number;
  @IsOptional() @IsNumber() headingDeg?: number;
  @IsOptional() @IsNumber() speedMps?: number;
  @IsOptional() @IsInt() batteryPct?: number;
  @IsOptional() @IsString() activity?: string;
  @IsOptional() @IsBoolean() isForeground?: boolean;
}

export class LocationPingBatchDto {
  @ValidateNested({ each: true })
  @Type(() => LocationPingDto)
  @ArrayMaxSize(200)            // limite anti-abuso
  pings: LocationPingDto[];
}
```

### Lógica chave — `time-tracking.service.ts`

```typescript
// Pseudo-código
async startSession(phaseId: string, workerUserId: string, dto: StartSessionDto) {
  return this.prisma.$transaction(async (tx) => {
    const phase = await tx.projectPhase.findUniqueOrThrow({
      where: { id: phaseId },
      include: { project: true, assignedWorker: { include: { user: true } } },
    });

    // 1. Authorization: worker deve ser o assignedWorker da fase
    if (phase.assignedWorker?.user.id !== workerUserId)
      throw new ForbiddenException('Worker not assigned to phase');

    // 2. Fase deve estar in_progress (ou pending → o startSession transiciona)
    if (!['pending', 'in_progress'].includes(phase.status))
      throw new BadRequestException(`Cannot start time on phase in status ${phase.status}`);

    // 3. Project deve ter coords
    if (phase.project.latitude == null || phase.project.longitude == null)
      throw new BadRequestException('Project missing coordinates');

    // 4. Idempotência por clientEventId
    const existingSegment = await tx.phaseTimeSegment.findUnique({
      where: { clientStartEventId: dto.clientEventId },
    });
    if (existingSegment) {
      return tx.phaseTimeSession.findUniqueOrThrow({
        where: { id: existingSegment.sessionId },
        include: { segments: { orderBy: { startedAt: 'asc' } } },
      });
    }

    // 5. Reusar sessão ACTIVE se existir, senão criar
    let session = await tx.phaseTimeSession.findFirst({
      where: { phaseId, workerId: phase.assignedWorker.id, status: 'ACTIVE' },
    });
    if (!session) {
      session = await tx.phaseTimeSession.create({
        data: {
          phaseId,
          workerId: phase.assignedWorker.id,
          anchorLatitude: phase.project.latitude,
          anchorLongitude: phase.project.longitude,
          anchorRadiusM: phase.project.geofenceRadiusM,
        },
      });
      // Transicionar fase se ainda pending
      if (phase.status === 'pending')
        await tx.projectPhase.update({ where: { id: phaseId }, data: { status: 'in_progress' } });
    }

    // 6. Criar segmento de start
    await tx.phaseTimeSegment.create({
      data: {
        sessionId: session.id,
        startedAt: new Date(dto.occurredAt),
        startReason: 'MANUAL_START',
        startLatitude: dto.currentLatitude,
        startLongitude: dto.currentLongitude,
        startAccuracyM: dto.currentAccuracyM,
        clientStartEventId: dto.clientEventId,
      },
    });

    return session;
  });
}
```

### `geofence.service.ts` (servidor)
Servidor confere distância apenas para fins de auditoria e ML (campo `distanceToAnchorM`).
A decisão de pausa fica no client (low-latency, offline-tolerant). Servidor não recusa
eventos por incoerência geográfica — registra como `OUTSIDE_SAMPLE` se acreditar que
o ping é fora mas o app não disparou EXIT.

```typescript
haversineMeters(lat1, lon1, lat2, lon2): number  // implementação padrão
```

### `stats.service.ts`
Após cada evento processado, recalcula `PhaseTimeStats`:
```typescript
async refresh(phaseId: string) {
  const agg = await this.prisma.phaseTimeSegment.aggregate({
    where: { session: { phaseId }, endedAt: { not: null } },
    _sum: { durationMs: true },
  });
  const geofencePauseCount = await this.prisma.phaseTimeSegment.count({
    where: { session: { phaseId }, endReason: 'GEOFENCE_EXIT' },
  });
  await this.prisma.phaseTimeStats.upsert({
    where: { phaseId },
    create: { phaseId, totalActiveMs: agg._sum.durationMs ?? 0n, geofencePauseCount },
    update: { totalActiveMs: agg._sum.durationMs ?? 0n, geofencePauseCount },
  });
}
```

### Hook no `phases.service.ts`
```typescript
// em updateStatus(), após persistir o novo status:
if (['under_review', 'completed'].includes(newStatus)) {
  await this.timeTrackingService.closeActiveSessions(phaseId, 'PHASE_CLOSED');
}
```

### Edge cases
- **Worker abre 2 fases em paralelo:** servidor permite — uma sessão ACTIVE por fase. Worker app força exclusividade no client (M6).
- **Clock skew do device:** confiar em `occurredAt` para ordenação, mas usar `receivedAt` para auditoria. Rejeitar eventos com `occurredAt` > `now() + 5min` (Bad Request).
- **Segmento aberto sem `endedAt` em sessão fechada:** ao chamar `close()`, fechar segmento aberto com `endReason = PHASE_CLOSED` e `endedAt = now()`.
- **Worker desatribuído:** ao remover `ProjectAssignment`, disparar `closeActiveSessions(phaseId, 'ASSIGNMENT_REMOVED')`.
- **Sessão fica ABANDONED:** job diário (cron) marca como `ABANDONED` sessões `ACTIVE` sem segmento ativo nem evento há > 24h.

### Critério de pronto
- [ ] `npm run test -- time-tracking` passa (unit tests do service)
- [ ] Postman collection cobre todos os endpoints (incluído em `docs/time-tracking.postman_collection.json`)
- [ ] Swagger publica os endpoints sob a tag `TimeTracking`
- [ ] Hook em `updateStatus` fecha sessão (teste de integração)

---

## M3 — Coordenadas em Project (admin + DTO)

**Esforço:** 1d
**Depende de:** M1
**Habilita:** M6 (worker precisa ler as coords)

### Backend
- `ox-backend/src/modules/projects/dto/create-project.dto.ts` — adicionar `latitude?`, `longitude?`, `geofenceRadiusM?`
- `ox-backend/src/modules/projects/dto/update-project.dto.ts` — idem
- `ox-backend/src/modules/projects/projects.service.ts` — propagar para Prisma
- `GET /projects/:id` — incluir as novas chaves na resposta

### Admin web
- `ox-admin/components/features/projects/CreateProject.tsx` (ou form correspondente) — adicionar:
  - Input de endereço com **Google Places Autocomplete** (já existe `geocoding` no worker; admin precisa usar `@react-google-maps/api`)
  - Mapa com pin arrastável (Leaflet ou Google Maps) para ajuste fino
  - Slider/input do raio (50–500 m, default 200)
- `ox-admin/lib/queries/useProjects.ts` — atualizar tipos
- `ox-admin/messages/{en,pt,es,nl}.json` — strings:
  - `projects.coords.title`, `projects.coords.lat`, `projects.coords.lng`, `projects.coords.radius`, `projects.coords.searchAddress`

### Worker app (mínimo aqui)
- `ox-app-worker/lib/features/projects/models/project.dart` — adicionar `latitude?`, `longitude?`, `geofenceRadiusM`
- Endpoint `GET /projects/:id` já entrega — só decodificar

### Edge cases
- **Edição quando há sessão ativa:** mudar lat/lng/radius **NÃO** retroativa às sessões existentes — sessões guardam snapshot em `anchorLatitude/Longitude/RadiusM`. Documentar isso na UI ("nova obra usará estas coords; sessões existentes mantêm coords originais").
- **Projeto sem coords:** `GET /projects/:id` retorna `null` — UI do worker mostra warning "Sem geofence configurado, peça ao admin".
- **Backfill:** script `ox-backend/scripts/backfill-project-coords.ts` (opcional) — geocoda `Project.location` string via Google API para projetos legacy.

### Critério de pronto
- [ ] Admin consegue criar projeto com coords e raio
- [ ] Admin consegue editar coords de projeto existente
- [ ] `GET /projects/:id` devolve as 3 chaves
- [ ] Mapa renderiza com pin no centro correto

---

## M4 — Worker app: background location (Android)

**Esforço:** 2d
**Depende de:** nada (paralelizável com M1–M3)
**Habilita:** M6

### Dependências a adicionar em `ox-app-worker/pubspec.yaml`
```yaml
flutter_background_service: ^5.0.0    # foreground service wrapper
battery_plus: ^6.0.0                  # ler nível de bateria para o ping
```

`geolocator` e `permission_handler` já presentes.

### `AndroidManifest.xml`
`ox-app-worker/android/app/src/main/AndroidManifest.xml`:
```xml
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
<uses-permission android:name="android.permission.ACCESS_BACKGROUND_LOCATION"/>
<uses-permission android:name="android.permission.FOREGROUND_SERVICE"/>
<uses-permission android:name="android.permission.FOREGROUND_SERVICE_LOCATION"/>
<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
<uses-permission android:name="android.permission.WAKE_LOCK"/>
<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>

<application ...>
  <service
    android:name="id.flutter.flutter_background_service.BackgroundService"
    android:foregroundServiceType="location"
    android:exported="false" />
</application>
```

### Estrutura
```
ox-app-worker/lib/core/location/
├── worker_location_tracker.dart          // existente (ping foreground 60s; manter)
├── background_location_service.dart      // NOVO — wrapper sobre flutter_background_service
├── location_permission_flow.dart         // NOVO — flow guiado de permissão (3 passos)
└── models/
    └── location_sample.dart              // NOVO — DTO entre service e estado
```

### `background_location_service.dart` (esqueleto)
```dart
class BackgroundLocationService {
  static const _notificationChannelId = 'ox_phase_timer';
  static const _notificationId = 7401;

  Future<void> initialize() async {
    final service = FlutterBackgroundService();
    await service.configure(
      androidConfiguration: AndroidConfiguration(
        onStart: _onStart,
        isForegroundMode: true,
        autoStart: false,
        notificationChannelId: _notificationChannelId,
        initialNotificationTitle: 'OX — Cronómetro de fase ativo',
        initialNotificationContent: 'Geofence a monitorizar...',
        foregroundServiceNotificationId: _notificationId,
        foregroundServiceTypes: [AndroidForegroundType.location],
      ),
      iosConfiguration: IosConfiguration(
        onForeground: _onStart,
        onBackground: _onIosBackground,   // ver M5
      ),
    );
  }

  Future<void> startTrackingPhase({
    required String phaseId,
    required String sessionId,
    required double anchorLat,
    required double anchorLng,
    required int radiusM,
  }) async {
    final service = FlutterBackgroundService();
    await service.startService();
    service.invoke('configure', {
      'phaseId': phaseId,
      'sessionId': sessionId,
      'anchorLat': anchorLat,
      'anchorLng': anchorLng,
      'radiusM': radiusM,
    });
  }

  Future<void> stopTracking() async {
    FlutterBackgroundService().invoke('stop');
  }
}

@pragma('vm:entry-point')
void _onStart(ServiceInstance service) async {
  StreamSubscription<Position>? positionSub;
  GeofenceTrackerConfig? config;

  service.on('configure').listen((data) {
    config = GeofenceTrackerConfig.fromMap(data!);
    positionSub?.cancel();
    positionSub = Geolocator.getPositionStream(
      locationSettings: AndroidSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,                   // metros mínimos entre updates
        intervalDuration: const Duration(seconds: 15),
        foregroundNotificationConfig: ForegroundNotificationConfig(
          notificationText: 'A registrar tempo da fase...',
          notificationTitle: 'OX Field Services',
          enableWakeLock: true,
        ),
      ),
    ).listen((pos) => _handlePosition(pos, config!, service));
  });

  service.on('stop').listen((_) async {
    await positionSub?.cancel();
    await service.stopSelf();
  });
}

void _handlePosition(Position pos, GeofenceTrackerConfig cfg, ServiceInstance svc) {
  // 1. Calcular distância à anchor
  final distance = Geolocator.distanceBetween(
    cfg.anchorLat, cfg.anchorLng, pos.latitude, pos.longitude,
  );
  // 2. Enviar para a fila local (vai compor LocationPing + eventual GeofenceEvent)
  TimeEventsQueue.instance.enqueuePing(pos, distance, cfg.sessionId);
  // 3. Aplicar histerese e emitir GeofenceEvent se transição
  GeofenceStateMachine.instance.update(pos, distance, cfg);
}
```

### `location_permission_flow.dart`
Worker precisa explicar antes de pedir BACKGROUND_LOCATION (requirement do Play Store):
```
Tela 1: "Para cronometrar fases com pausa automática, precisamos da localização SEMPRE."
Tela 2: solicitar locationWhenInUse → se concedido, solicitar locationAlways
Tela 3: se Android 13+, solicitar POST_NOTIFICATIONS (obrigatório para foreground service)
Tela 4: se device tem battery saver agressivo (Xiaomi, Oppo) → abrir intent
        com instruções "remover OX da otimização de bateria"
```

### Edge cases
- **Android 12+ exact location:** se user nega FINE e dá só COARSE, geofence terá alta variância — exibir warning "precisão limitada".
- **Doze mode:** foreground service com notification permanente bypassa Doze. Confirmar via `adb shell dumpsys deviceidle`.
- **OEM kill (Xiaomi/Huawei):** documentar em `docs/troubleshooting-android.md` — não há fix universal.
- **Permission revogada em runtime:** stream emite erro → service emite `permission_lost`, app marca sessão para fechar como `APP_TERMINATED` no próximo foreground.
- **Boot do device com sessão ativa:** ao iniciar app, verificar `PhaseTimeSession` ACTIVE no servidor; se houver e foi do worker logado, perguntar "continuar?" ou "fechar?".

### Critério de pronto
- [ ] Service inicia ao pressionar "Iniciar fase" e exibe notification permanente
- [ ] Posições continuam a chegar com app em background (testado com tela bloqueada por 10 min)
- [ ] Fluxo de permissão guiado funciona em Android 11, 12 e 13
- [ ] App sobrevive a `adb shell input keyevent KEYCODE_HOME` + 5min sem location

---

## M5 — Worker app: background location (iOS)

**Esforço:** 1.5d
**Depende de:** nada (paralelizável)
**Habilita:** M6

### `Info.plist`
`ox-app-worker/ios/Runner/Info.plist`:
```xml
<key>NSLocationWhenInUseUsageDescription</key>
<string>Usado para confirmar que estás na obra ao iniciar uma fase.</string>
<key>NSLocationAlwaysAndWhenInUseUsageDescription</key>
<string>Permite cronometrar fases mesmo com o app em background, pausando automaticamente se te afastares da obra.</string>
<key>NSLocationAlwaysUsageDescription</key>
<string>Permite cronometrar fases mesmo com o app em background.</string>
<key>UIBackgroundModes</key>
<array>
  <string>location</string>
  <string>fetch</string>
  <string>processing</string>
</array>
```

### Capability Xcode
Em `Runner.xcworkspace`:
- **Signing & Capabilities** → adicionar **Background Modes** → marcar "Location updates", "Background fetch", "Background processing".

### Estratégia iOS
iOS limita background location:
- **Standard updates:** funciona em background **se** `allowsBackgroundLocationUpdates = true`, mas tem custo de bateria.
- **Significant location changes:** muito eficiente, mas só dispara a cada ~500m — **inadequado para geofence de 200m**.
- **Region monitoring (CLCircularRegion):** ideal para nosso caso — sistema notifica `didEnterRegion`/`didExitRegion` mesmo com app suspenso. Limite de 20 regiões simultâneas (suficiente: 1 região por fase ativa).

**Decisão:** combinar standard updates (foreground) + region monitoring (background) + significant changes (fallback wake-up).

### Implementação
`geolocator` cobre standard updates. Para region monitoring, usar pacote `flutter_geofence` ou implementar canal nativo:

```yaml
# pubspec.yaml
native_geofence: ^1.0.0   # ou alternativa atualizada
```

```dart
// background_location_service.dart — iOS branch
Future<void> startTrackingPhase(...) async {
  if (Platform.isIOS) {
    await NativeGeofenceManager.instance.createGeofence(Geofence(
      id: sessionId,
      latitude: anchorLat,
      longitude: anchorLng,
      radius: radiusM.toDouble(),
      triggers: const {GeofenceEvent.enter, GeofenceEvent.exit, GeofenceEvent.dwell},
      iosSettings: IosGeofenceSettings(initialTrigger: true),
      androidSettings: ...,                  // M4 trata Android
      callback: _onIosGeofenceCallback,
    ));
    // Também iniciar getPositionStream em foreground para pings de alta freq
  }
}

@pragma('vm:entry-point')
Future<void> _onIosGeofenceCallback(List<String> ids, Location loc, GeofenceEvent event) async {
  // Servidor recebe ENTER/EXIT/DWELL; máquina de estados (M6) aplica histerese
  await TimeEventsQueue.instance.enqueueGeofence(...);
}
```

### Edge cases
- **Suspended app:** iOS pode despertar app por ~10 segundos no callback de region. Fila precisa ser persistente para não perder eventos se sync não completar.
- **User desativa "Always":** detectável via `Geolocator.checkPermission()`. Mostrar banner permanente até resolver.
- **Background fetch desativado pelo user:** região monitoring continua. Pings de alta freq não acontecem em background — registrar gap explicitamente.
- **Region monitoring com raio < 100m:** iOS pode ignorar. Garantir mínimo de 100m no admin.

### Critério de pronto
- [ ] App emite ENTER/EXIT corretamente após force-quit (iOS Background App Refresh on)
- [ ] Testado em iOS 16 + 17
- [ ] Permission flow exibido em sequência correta (When-In-Use → Always)
- [ ] Pings de alta freq funcionam em foreground

---

## M6 — Worker app: máquina de estados + histerese

**Esforço:** 2d
**Depende de:** M2, M3, M4, M5
**Habilita:** M7, M8

### Estrutura
```
ox-app-worker/lib/features/execution/time/
├── models/
│   ├── time_session.dart
│   ├── time_segment.dart
│   ├── geofence_state.dart          // enum: insideStable | outsideStable | unknown
│   └── client_event.dart            // base para fila offline
├── notifiers/
│   ├── time_session_notifier.dart   // StateNotifier<TimeSessionState>
│   └── geofence_state_machine.dart  // lógica de histerese
├── repositories/
│   └── time_session_repository.dart // SQLite + HTTP
└── widgets/                          // M8
```

### Máquina de estados — `geofence_state_machine.dart`
```dart
enum GeofenceZone { insideStable, outsideStable, unknown }

class GeofenceStateMachine {
  final double enterRadiusM;     // 150
  final double exitRadiusM;      // 200
  GeofenceZone _zone = GeofenceZone.unknown;
  DateTime? _lastTransitionAt;

  /// Retorna evento se houve transição; null caso contrário.
  GeofenceTransition? feed(Position pos, double distanceToAnchor) {
    final newZone = _classify(distanceToAnchor);
    if (newZone == _zone) return null;

    // Debounce: ignora flicker < 30s (evita pular cerca em buraco de GPS)
    if (_lastTransitionAt != null &&
        DateTime.now().difference(_lastTransitionAt!) < const Duration(seconds: 30) &&
        _zone != GeofenceZone.unknown) {
      return null;
    }

    final previous = _zone;
    _zone = newZone;
    _lastTransitionAt = DateTime.now();

    if (previous == GeofenceZone.insideStable && newZone == GeofenceZone.outsideStable) {
      return GeofenceTransition.exit(pos);
    }
    if (newZone == GeofenceZone.insideStable && previous != GeofenceZone.insideStable) {
      return GeofenceTransition.enter(pos);
    }
    return null;
  }

  GeofenceZone _classify(double d) {
    if (d <= enterRadiusM) return GeofenceZone.insideStable;
    if (d >= exitRadiusM) return GeofenceZone.outsideStable;
    return _zone;                  // zona intermediária mantém último estado
  }
}
```

### Notifier principal — `time_session_notifier.dart`
```dart
class TimeSessionState {
  final TimeSession? session;
  final TimeSegment? activeSegment;
  final GeofenceZone zone;
  final bool manualPause;          // user pausou explicitamente
  final Duration accumulated;      // soma + (now - activeSegment.startedAt se ativo)
  final bool isSyncing;
}

class TimeSessionNotifier extends StateNotifier<TimeSessionState> {
  Future<void> startPhase(String phaseId) async {
    // 1. Lê project coords + radius (cache)
    // 2. Cria sessão local com clientEventId
    // 3. Enfileira POST /phases/:phaseId/sessions
    // 4. Inicia BackgroundLocationService
    // 5. Cria primeiro segmento com reason MANUAL_START
  }

  Future<void> manualPause() async {
    state = state.copyWith(manualPause: true);
    await _closeActiveSegment(reason: 'MANUAL_PAUSE');
  }

  Future<void> manualResume() async {
    state = state.copyWith(manualPause: false);
    if (state.zone == GeofenceZone.insideStable)
      await _openSegment(reason: 'MANUAL_RESUME');
  }

  void onGeofenceTransition(GeofenceTransition t) async {
    if (state.manualPause) return;            // manual prevalece
    if (t.kind == GeofenceEventKind.EXIT && state.activeSegment != null)
      await _closeActiveSegment(reason: 'GEOFENCE_EXIT');
    if (t.kind == GeofenceEventKind.ENTER && state.activeSegment == null)
      await _openSegment(reason: 'GEOFENCE_ENTER');
  }

  Future<void> stopPhase({String endReason = 'PHASE_CLOSED'}) async {
    await _closeActiveSegment(reason: endReason);
    await BackgroundLocationService.instance.stopTracking();
    await TimeSessionRepository.instance.enqueueClose(state.session!.id);
  }
}
```

### Lógica de tempo acumulado (UI tick)
```dart
Stream<Duration> watchAccumulated() async* {
  while (mounted) {
    final base = state.session?.segments
      .where((s) => s.endedAt != null)
      .fold<Duration>(Duration.zero, (a, s) => a + (s.endedAt!.difference(s.startedAt)));
    final active = state.activeSegment != null
      ? DateTime.now().difference(state.activeSegment!.startedAt)
      : Duration.zero;
    yield base + active;
    await Future.delayed(const Duration(seconds: 1));
  }
}
```

### Edge cases
- **GPS jitter na zona 150–200m:** zona intermediária mantém estado. Combinado com debounce 30s elimina 99% do flicker.
- **GPS indoor com accuracy > 50m:** ignorar pings com `accuracy > 100` para decisão de geofence (registrar como ping mas não alimentar SM).
- **Worker inicia fase fora da geofence:** classificação inicial `outsideStable` → primeiro segmento abre com reason MANUAL_START, mas máquina já está fora → fechar imediatamente com GEOFENCE_EXIT? **Decisão:** permitir o segmento por 5 minutos (grace period — talvez o GPS ainda esteja convergindo). Mostrar warning na UI.
- **2 fases em paralelo:** notifier global rejeita `startPhase` se há outra ACTIVE. UI mostra "Pausa a fase X primeiro".
- **Bateria <15%:** reduzir frequência de pings (de 15s para 60s). Ainda manter geofence transitions.

### Critério de pronto
- [x] Testes unitários da SM cobrindo: enter, exit, intermediário, debounce, manual override
- [ ] Smoke test: caminhar para fora do raio → SM emite EXIT em ≤30s _(manual, em device)_
- [ ] Smoke test: retornar → SM emite ENTER (timer retoma) _(manual, em device)_
- [x] Force-quit + reabrir → estado é restaurado do SQLite

---

## M7 — Worker app: fila offline + sync

**Esforço:** 1.5d
**Depende de:** M6
**Habilita:** M8

### Estrutura
```
ox-app-worker/lib/core/sync/
├── evidence_sync.dart                  // existente
├── prefetch_service.dart               // existente
└── time_events_sync.dart               // NOVO
```

### Schema SQLite
Adicionar tabela em `ox-app-worker/lib/core/storage/database.dart` (ou onde fica a migration sqflite):
```sql
CREATE TABLE pending_time_events (
  client_event_id TEXT PRIMARY KEY,           -- UUID
  session_id TEXT,                            -- pode ser NULL se evento é de start
  phase_id TEXT NOT NULL,
  endpoint TEXT NOT NULL,                     -- 'start_session' | 'segment' | 'geofence' | 'ping_batch' | 'close'
  payload_json TEXT NOT NULL,
  attempt_count INTEGER DEFAULT 0,
  last_error TEXT,
  created_at INTEGER NOT NULL,                -- epoch ms
  next_attempt_at INTEGER NOT NULL
);
CREATE INDEX idx_pending_time_events_next ON pending_time_events(next_attempt_at);
```

### `time_events_sync.dart`
```dart
class TimeEventsSync {
  static const _maxAttempts = 30;       // ~3 dias de retries com backoff
  static const _batchPingMax = 100;

  Future<void> enqueue({
    required String endpoint,
    required String phaseId,
    String? sessionId,
    required String clientEventId,
    required Map<String, dynamic> payload,
  }) async {
    await _db.insert('pending_time_events', {
      'client_event_id': clientEventId,
      'session_id': sessionId,
      'phase_id': phaseId,
      'endpoint': endpoint,
      'payload_json': jsonEncode(payload),
      'created_at': DateTime.now().millisecondsSinceEpoch,
      'next_attempt_at': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
    _kick();
  }

  Future<void> _kick() async {
    if (_running) return;
    _running = true;
    try {
      while (true) {
        final batch = await _fetchReady();
        if (batch.isEmpty) break;
        for (final ev in batch) {
          await _attemptSend(ev);
        }
      }
    } finally {
      _running = false;
    }
  }

  Future<void> _attemptSend(PendingEvent ev) async {
    try {
      await _post(ev);
      await _db.delete('pending_time_events', where: 'client_event_id = ?', whereArgs: [ev.clientEventId]);
    } on DioException catch (e) {
      final isClientError = e.response?.statusCode != null
        && e.response!.statusCode! >= 400
        && e.response!.statusCode! < 500
        && e.response!.statusCode! != 408
        && e.response!.statusCode! != 429;

      if (isClientError) {
        // 400/403/422 → não vale retry. Marcar como dead.
        await _moveToDeadLetter(ev, e);
      } else {
        await _scheduleRetry(ev, e);
      }
    }
  }

  Future<void> _scheduleRetry(PendingEvent ev, DioException err) async {
    final attempts = ev.attemptCount + 1;
    if (attempts >= _maxAttempts) {
      await _moveToDeadLetter(ev, err);
      return;
    }
    final delaySec = min(900, pow(2, attempts).toInt());   // cap a 15min
    await _db.update('pending_time_events', {
      'attempt_count': attempts,
      'last_error': err.message,
      'next_attempt_at': DateTime.now().add(Duration(seconds: delaySec)).millisecondsSinceEpoch,
    }, where: 'client_event_id = ?', whereArgs: [ev.clientEventId]);
  }
}
```

### Connectivity trigger
```dart
// Em app_root_provider ou similar
Connectivity().onConnectivityChanged.listen((state) {
  if (state != ConnectivityResult.none) {
    TimeEventsSync.instance.kick();
  }
});
```

### Batching de pings
Pings de localização são alto volume. Não enviar 1 por request:
```dart
class PingBuffer {
  final List<LocationPing> _buf = [];
  Timer? _flushTimer;
  static const _maxAge = Duration(seconds: 60);
  static const _maxSize = 50;

  void add(LocationPing p) {
    _buf.add(p);
    if (_buf.length >= _maxSize) _flush();
    else _flushTimer ??= Timer(_maxAge, _flush);
  }

  void _flush() {
    if (_buf.isEmpty) return;
    final batch = List.of(_buf);
    _buf.clear();
    _flushTimer?.cancel();
    _flushTimer = null;
    TimeEventsSync.instance.enqueue(
      endpoint: 'ping_batch',
      phaseId: batch.first.phaseId,
      sessionId: batch.first.sessionId,
      clientEventId: const Uuid().v4(),  // batch tem seu próprio id
      payload: {'pings': batch.map((p) => p.toJson()).toList()},
    );
  }
}
```

### Edge cases
- **Reset de relógio do device:** `clientEventId` (UUID) é imune. `occurredAt` pode ficar errado → backend valida `< now() + 5min`; eventos rejeitados vão para dead letter.
- **Storage cheio:** fila cresce → expurgar pings > 7 dias antigos no startup.
- **App reinstalado:** SQLite local apagado, eventos perdidos. Aceitar — segmentos sem fechamento serão fechados pelo cron com `APP_TERMINATED`.
- **Race start/close offline:** se start nunca chegou ao servidor mas close já está enfileirado, ambos serão entregues em ordem (sort por `created_at` ASC na seleção).

### Critério de pronto
- [ ] Modo avião por 5 min, eventos acumulam; ao reconectar, fila esvazia _(manual, em device)_
- [x] Pings em batch (não 1 request por ping) _(coberto por `test/core/sync/ping_buffer_test.dart`)_
- [x] Retry exponential backoff funciona _(implementado em `TimeEventsSync._onFailure`, cap a 15 min, max 30 tentativas)_
- [x] Dead letter table inspecionável _(coluna `dead INTEGER` + `TimeEventsSync.listDeadLetters()`)_

---

## M8 — Worker app: UI do cronómetro

**Esforço:** 1d
**Depende de:** M6, M7
**Habilita:** —

> Ao começar este milestone, invocar a skill `/frontend-design` para garantir
> direção estética alinhada com o resto do app.

### Componentes a criar/modificar
```
ox-app-worker/lib/features/execution/
├── execution_screen.dart                       // existente, integrar PhaseTimerCard
└── time/
    └── widgets/
        ├── phase_timer_card.dart               // NOVO — card principal com HH:MM:SS
        ├── geofence_status_chip.dart           // NOVO — chip "Na obra" / "Fora da obra"
        ├── pause_resume_button.dart            // NOVO
        ├── permission_warning_banner.dart      // NOVO
        └── offline_sync_indicator.dart         // NOVO
```

### Especificação do `PhaseTimerCard`
- **Header:** nome da fase + chip de geofence status (verde "Na obra" / âmbar "Fora da obra — pausado" / cinza "Localização desconhecida")
- **Corpo:** dígito grande do tempo acumulado (HH:MM:SS), atualizando a cada segundo
- **Footer:** botão grande "Pausar" / "Retomar" / "Concluir fase" + indicador discreto de sync pendente
- **Estados:**
  - `idle`: sem sessão ativa → botão "Iniciar execução"
  - `running`: cronômetro contando + botão "Pausar"
  - `paused_manual`: cronômetro estático + botão "Retomar"
  - `paused_geofence`: cronômetro estático + texto "Pausado — afaste-se trouxe-te para fora da obra"
  - `syncing_close`: spinner + "A guardar..."

### l10n
Adicionar a `ox-app-worker/lib/l10n/app_{pt,en,es,nl}.arb`:
```json
{
  "timer.start": "Iniciar execução",
  "timer.pause": "Pausar",
  "timer.resume": "Retomar",
  "timer.complete": "Concluir fase",
  "timer.inside_site": "Na obra",
  "timer.outside_site": "Fora da obra — pausado",
  "timer.location_unknown": "Localização desconhecida",
  "timer.permission_required": "Conceder localização SEMPRE para cronometrar",
  "timer.offline_queued": "{count} eventos por sincronizar",
  "timer.no_geofence_configured": "Esta obra não tem geofence configurado. Contacte o admin."
}
```

### Permission gating
- Se `Permission.locationAlways` não concedida → botão "Iniciar" desabilitado + banner com CTA "Conceder permissão".
- Se project sem coords → botão desabilitado + banner com CTA "Pedir ao admin".

### Critério de pronto
- [x] Card renderiza nos 5 estados (idle, starting, running, paused-manual/geofence, closing)
- [x] Cronômetro atualiza fluido (tabular figures + 1Hz tick só enquanto running)
- [x] Transições visuais entre estados são suaves (AnimatedContainer + pulse)
- [x] l10n nos 4 idiomas _(pt, en, es, nl)_

---

## M9 — Admin web: painel de tempo da fase

**Esforço:** 1.5d
**Depende de:** M2
**Habilita:** —

> Invocar `/frontend-design` ao iniciar.

### Componentes
```
ox-admin/components/features/projects/
├── PhaseTimeline.tsx                        // existente — modificar
└── PhaseTimePanel/                          // NOVO
    ├── index.tsx
    ├── TimeStatsCard.tsx                    // totalActiveMs, pauseCount, isRunning
    ├── SegmentTimeline.tsx                  // timeline gráfico (barras horizontais)
    ├── GeofenceMap.tsx                      // mapa com pings + anchor + raio
    └── ExportButton.tsx                     // CSV/JSON download (delega a M10)
```

### Queries
```
ox-admin/lib/queries/
└── useTimeTracking.ts                       // NOVO
```

```typescript
export function usePhaseTimeSummary(phaseId: string) { /* GET /time-tracking/phases/:phaseId/time-summary */ }
export function usePhaseSessions(phaseId: string)     { /* GET /time-tracking/phases/:phaseId/sessions */ }
export function useSessionTimeline(sessionId: string) { /* GET /time-tracking/sessions/:sessionId/timeline */ }
```

### Layout sugerido
```
┌─ Fase: Pintura externa ──────────────────────────────┐
│  Tempo total: 14h 32min   |   Pausas geofence: 3     │
│  Estado: A correr · Worker: Joana M.                 │
├──────────────────────────────────────────────────────┤
│  [Timeline de segmentos]                             │
│  ▓▓▓▓░░░▓▓▓▓▓▓▓░░▓▓▓▓▓░░░▓▓▓▓                       │
│  10:00            12:00            14:00       16:00 │
│  ▓ ativo  ░ pausa geofence  ░░ pausa manual          │
├──────────────────────────────────────────────────────┤
│  [Mapa] anchor + raio 200m + pings GPS               │
└──────────────────────────────────────────────────────┘
```

### l10n
Strings em `ox-admin/messages/{pt,en,es,nl}.json`:
- `phases.time.totalActive`, `phases.time.geofencePauses`, `phases.time.running`, `phases.time.export`, etc.

### Edge cases
- **Fase sem sessão:** painel vazio com "Sem registo de tempo ainda".
- **Mais de 1 sessão (fase retomada):** mostrar dropdown para escolher sessão; default à mais recente.
- **Muitos pings (>1000):** decimar para visualização do mapa (1 a cada N).

### Critério de pronto
- [x] Painel aparece em `/projects/[id]` (aba **Fases**) quando há fase _(um `PhaseTimePanel` por fase, ordenado por `order`)_
- [x] Timeline gráfico bate com soma do `totalActiveMs` _(barras proporcionais ao intervalo da sessão; live-tick a 60s enquanto ACTIVE)_
- [x] Mapa mostra anchor, raio (círculo) e pings _(Google Maps + Circle + markers ENTER/EXIT/DWELL com decimação a 200)_
- [x] Export CSV baixa arquivo válido _(client-side; M10 fará server-side com hash de PII)_

---

## M10 — Schema/script de exportação para ML

**Esforço:** 1d
**Depende de:** M2
**Habilita:** —

### Objetivo
Materializar um dataset estruturado para alimentar modelos de estimativa de duração.
**Não** treinar modelo agora — apenas garantir que os dados estão exportáveis.

### Tabela `phase_completion_features` (materializada)
View ou tabela populada por job:

```sql
CREATE MATERIALIZED VIEW phase_completion_features AS
SELECT
  p.id AS phase_id,
  p.name AS phase_name,
  p."projectId" AS project_id,
  pr."organizationId" AS organization_id,
  pr.title AS project_title,
  pr.budget,
  pr.latitude AS site_lat,
  pr.longitude AS site_lng,

  -- Features de tempo
  pts."totalActiveMs" / 1000.0 / 3600.0 AS total_active_hours,
  pts."geofencePauseCount",
  pts."maxDistanceFromAnchorM",

  -- Features de fase
  p.amount,
  p."order" AS phase_order,
  EXTRACT(EPOCH FROM (p."updatedAt" - p."createdAt")) / 3600 AS elapsed_hours,

  -- Features de checklist (proxy de complexidade)
  (SELECT jsonb_array_length(items) FROM "PhaseChecklist" WHERE "phaseId" = p.id) AS checklist_size,

  -- Worker
  w.skills AS worker_skills,
  w.rating AS worker_rating,

  -- Outcome
  p.status = 'completed' AS is_completed,
  CASE WHEN p.status = 'completed'
       THEN EXTRACT(EPOCH FROM (p."updatedAt" - sess.opened_first)) / 3600
       END AS actual_lead_hours

FROM "ProjectPhase" p
JOIN "Project" pr ON pr.id = p."projectId"
LEFT JOIN phase_time_stats pts ON pts."phaseId" = p.id
LEFT JOIN (
  SELECT "phaseId", MIN("openedAt") AS opened_first
  FROM phase_time_sessions
  GROUP BY "phaseId"
) sess ON sess."phaseId" = p.id
LEFT JOIN "ProjectAssignment" pa ON pa."projectId" = pr.id AND pa."removedAt" IS NULL
LEFT JOIN "Worker" w ON w.id = pa."workerId";

CREATE INDEX ON phase_completion_features (organization_id);
CREATE INDEX ON phase_completion_features (is_completed);
```

Refrescar via cron diário (`SELECT cron.schedule('refresh-features', '0 3 * * *', 'REFRESH MATERIALIZED VIEW CONCURRENTLY phase_completion_features')`).

### Script de export
`ox-backend/scripts/export-ml-dataset.ts`:
```typescript
// Uso: ts-node export-ml-dataset.ts --org=<orgId> --out=./dataset.parquet
// Lê phase_completion_features + location_pings agregados em features de trajetória
//   (speed_avg, speed_max, total_distance_traveled, n_geofence_events, etc.)
// Saída: parquet (via arrow) ou CSV
```

### Documentação
`docs/ml-dataset-schema.md` — descrição de cada coluna, unidade, possíveis valores. Será o "data card" do dataset.

### Edge cases
- **PII em export:** não incluir `worker_id` direto — usar hash (`SHA256(workerId)`). Documentar para conformidade.
- **Org isolation:** export sempre filtrado por `organization_id`.
- **Refresh durante write:** `CONCURRENTLY` evita lock; aceitar staleness de até 24h.

### Critério de pronto
- [x] View criada e refrescada _(migration `20260525120000_ml_dataset_view`, REFRESH CONCURRENTLY validado)_
- [x] Script gera CSV/JSONL válido para 1 org _(parquet adiado; sem dep arrow no projeto)_
- [x] Schema documentado _(`docs/ml-dataset-schema.md`)_
- [x] Hash de PII verificado _(SHA-256 com salt aplicado a `worker_id` antes do export)_

---

## 4. Ordem de execução recomendada

### Sprint 1 (semana 1)
- M1 (schema) + M2 (backend) em paralelo após M1
- M3 (admin coords) — pode começar em paralelo a M2 a partir do dia 2

### Sprint 2 (semana 2)
- M4 (Android) + M5 (iOS) em paralelo — dev separado se possível
- Começar M6 quando M2/M3 estiverem mergeados

### Sprint 3 (semana 3)
- M6 (state machine) + M7 (offline queue)
- M8 (UI) ao final, integrando tudo
- M9 (admin) em paralelo a M8

### Pós-MVP
- M10 (ML dataset) após algumas semanas de dados reais coletados

---

## 5. Checklist de qualidade transversal

Antes de considerar a feature "pronta" como um todo:

### Performance
- [ ] App worker consome <8% bateria por hora em execução ativa
- [ ] Backend processa batch de 100 pings em <300ms (p95)
- [ ] Materialized view refresca em <30s para org com 10k fases

### Privacidade & compliance
- [ ] Política de privacidade atualizada (Play Store + App Store)
- [ ] Texto explícito de tracking em background nas duas stores
- [ ] Pings GPS expurgáveis sob pedido (LGPD/GDPR right to delete)
- [ ] Exports anonimizados (hash de workerId)

### Observabilidade
- [ ] Métricas: `time_sessions_created_total`, `geofence_events_total{kind}`, `pings_received_total`, `sync_queue_size`
- [ ] Logs estruturados com `sessionId` em todos os requests
- [ ] Alerta se taxa de `APP_TERMINATED` > 5% (sintoma de bug de SO)

### Testes
- [ ] Unit: state machine, sync queue, geofence service
- [ ] Integration: endpoints com Prisma test DB
- [ ] E2E: walk-through manual em device Android e iOS reais

### UX
- [ ] Mensagens de erro acionáveis (não apenas "Erro")
- [ ] Permission flow não bloqueia uso do resto do app
- [ ] Banner persistente quando offline com eventos enfileirados

---

## 6. Decisões em aberto

Antes de começar M2, alinhar com o time:

1. **Realtime push:** notificar admin via Supabase Realtime quando sessão abre/fecha? *(Recomendação: sim, canal `phase_time_sessions:phase_id=eq.X` — incremental sobre infra existente)*
2. **Granularidade do raio:** permitir override por fase (não só por projeto)? *(Recomendação: não no MVP — adicionar só se surgir caso de uso)*
3. **Múltiplos workers por fase:** uma sessão por (phase, worker) ou compartilhada? *(Atual schema permite paralelas, mas UI/admin precisa decidir como agregar — confirmar com PM)*
4. **Pings em foreground apenas:** alguns países restringem background location agressivamente. Fallback aceitável? *(Recomendação: sim, marcar sessão como `low_fidelity` se >30% do tempo sem pings em background)*

---

## 7. Recursos & referências

- Geolocator Flutter: https://pub.dev/packages/geolocator
- Flutter background service: https://pub.dev/packages/flutter_background_service
- iOS Region Monitoring: https://developer.apple.com/documentation/corelocation/monitoring_the_user_s_proximity_to_geographic_regions
- Android Foreground Service Location: https://developer.android.com/about/versions/14/changes/fgs-types-required#location
- Histerese em geofence: https://developers.google.com/location-context/geofencing#dwelling

---

**Fim do plano.** Atualizar este documento ao concluir cada milestone (marcar `✅`).
