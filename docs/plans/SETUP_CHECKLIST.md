# Checklist de Configuração — OX Field Services

Documento de referência para colocar o sistema **inteiro** a funcionar (foco no link público do cliente, mas inclui todo o stack: backend, admin web, app cliente Flutter, app worker Flutter, Universal Links, Stripe, Firebase, Supabase, etc.).

> **Como usar:** marcar cada item à medida que vais preenchendo. Linhas com `⚠️` são as mais críticas — sem elas alguma feature concreta deixa de funcionar. Linhas com `🔒` contêm segredos: nunca comitar com valor real.

---

## Mapa rápido (TL;DR)

| Componente | Onde corre | Ficheiro de config | Status mínimo para "funciona" |
|---|---|---|---|
| `ox-backend` (NestJS) | API HTTP — porta 3000 | `ox-backend/.env` | Supabase + Postgres + JWT + Firebase + Stripe |
| `ox-admin` (Next.js) | Painel web — porta 3001 | `ox-admin/.env` | Supabase + `NEXT_PUBLIC_API_URL` apontando ao backend |
| `ox-app-client` (Flutter) | Android/iOS | `--dart-define=…` no `flutter build` | `API_BASE_URL` + `SUPABASE_*` + `FIREBASE_*` |
| `ox-app-worker` (Flutter) | Android/iOS | `--dart-define=…` | igual ao client |
| Supabase | Externo | dashboard | Project, Postgres, Storage buckets, Service Role JWT |
| Firebase | Externo | console | Projeto, FCM, Web Push VAPID, APNs key (iOS) |
| Stripe | Externo | dashboard | Secret + Publishable + Webhook + Connect |
| Apple Developer | Externo | App Store Connect / Provisioning Portal | Bundle, Team ID, Associated Domains, APNs |
| Google Play | Externo | Play Console | Package, App Signing key (SHA-256) |

---

## 1. Backend — `ox-backend/.env`

Localização: `ox-backend/.env` (produção/staging) e `ox-backend/.env.local` (Prisma migrate / generate, aponta para Postgres local).

### 1.1 — Aplicação

| Variável | Valor | Notas |
|---|---|---|
| `NODE_ENV` | `production` / `development` | — |
| `PORT` | `3000` | Render define automaticamente |
| `APP_URL` | `https://api.exemplo.com` | ⚠️ Base URL **da API** — usado nos redirects do Stripe Connect |
| `APP_PUBLIC_URL` | `https://api.exemplo.com` | URL público para servir mídia (`/uploads`); na LAN usa o IP, não localhost |
| `CLIENT_PORTAL_URL` | `https://app.oxfieldservices.com` | ⚠️ URL base do **ox-admin** — usado no `publicUrl` das respostas de project (portal `/p/{token}`) |
| `CORS_ALLOWED_ORIGINS` | `https://staging.example.com` | Opcional (vírgulas). Localhost/LAN/ngrok/onrender já são permitidos |

### 1.2 — Postgres / Prisma

| Variável | Valor | Notas |
|---|---|---|
| `DATABASE_URL` | `postgresql://postgres.<ref>:<pass>@aws-0-<region>.pooler.supabase.com:6543/postgres?pgbouncer=true` | 🔒 ⚠️ Runtime — usa o **pooler** (porta 6543) com `pgbouncer=true` |
| `DIRECT_URL` | `postgresql://postgres:<pass>@db.<ref>.supabase.co:5432/postgres` | 🔒 ⚠️ Migrations — conexão direta (porta 5432). NÃO usar pooler em `prisma migrate` |

**Como obter:** Supabase → Project → Settings → Database. Copiar **"Transaction pooler"** (DATABASE_URL) e **"Direct connection"** (DIRECT_URL). Trocar a password pela que definiste em "Reset database password".

### 1.3 — JWT

| Variável | Valor | Notas |
|---|---|---|
| `JWT_SECRET` | string aleatória ≥ 64 chars | 🔒 ⚠️ Gerar com `openssl rand -base64 64` |
| `JWT_EXPIRES_IN` | `15m` | — |
| `JWT_REFRESH_SECRET` | string aleatória ≥ 64 chars (diferente da anterior) | 🔒 ⚠️ |
| `JWT_REFRESH_EXPIRES_IN` | `7d` | — |
| `OX_PROJECT_LINK_SECRET` | string aleatória ≥ 32 chars | 🔒 Assina o token público `/p/{token}`. Se omitido, faz fallback para `JWT_SECRET` (aceitável em dev, mau em prod por permitir cross-use) |
| `INVOICE_PUBLIC_TOKEN_SECRET` | string aleatória ≥ 32 chars | 🔒 Mesma lógica que o anterior, mas para invoices `/invoices/:id/public` |

### 1.4 — Supabase

| Variável | Valor | Notas |
|---|---|---|
| `SUPABASE_URL` | `https://<ref>.supabase.co` | ⚠️ Project → Settings → API |
| `SUPABASE_SERVICE_KEY` | `eyJ…` JWT longo | 🔒 ⚠️ **Service role** — bypassa RLS. Settings → API → "service_role" |
| `SUPABASE_SERVICE_ROLE_KEY` | igual a `SUPABASE_SERVICE_KEY` | Opcional — alias suportado em `AppSyncService` |
| `AVATARS_STORAGE_BUCKET` | `avatars` | Default ok; criar bucket público |
| `SIGNATURES_STORAGE_BUCKET` | `signatures` | Default ok; criar bucket público |
| `DOCUMENTS_STORAGE_BUCKET` | `documents` | Default ok; criar bucket público |
| `REPORTS_STORAGE_BUCKET` | `project-reports` | Default ok; criar bucket público |

**Buckets a criar no Supabase Storage** (todos públicos):
- [ ] `avatars` — fotos de perfil
- [ ] `signatures` — assinaturas digitais
- [ ] `documents` — documentos de projeto
- [ ] `project-reports` — PDFs de relatório (gerados via Bull worker)
- [ ] `evidences` — fotos/vídeos de fase (hardcoded, **obrigatório**)
- [ ] `tool-images` — imagens do catálogo de ferramentas (hardcoded, **obrigatório**)

### 1.5 — Stripe

| Variável | Valor | Notas |
|---|---|---|
| `STRIPE_SECRET_KEY` | `sk_test_…` (dev) / `sk_live_…` (prod) | 🔒 ⚠️ |
| `STRIPE_PUBLISHABLE_KEY` | `pk_test_…` / `pk_live_…` | Devolvido pelo `GET /payments/config` para os apps Flutter |
| `STRIPE_WEBHOOK_SECRET` | `whsec_…` | 🔒 ⚠️ Stripe Dashboard → Developers → Webhooks → criar endpoint apontando para `<APP_URL>/payments/webhook` |
| `STRIPE_CHARGE_CURRENCY` | `eur` / `brl` / `usd` | ISO 4217 lowercase |
| `STRIPE_MIN_CHARGE_AMOUNT_CENTS` | `50` | Default Stripe |
| `STRIPE_CONNECT_RETURN_URL` | `<APP_URL>/payments/worker-account/onboarding/done` | Default já é este — só sobrescrever em casos especiais |
| `STRIPE_CONNECT_REFRESH_URL` | `<APP_URL>/payments/worker-account/onboarding/refresh` | idem |
| `STRIPE_CONNECT_APP_DEEP_LINK` | `io.oxapp.worker://connect-return` | Deep link de volta ao **app worker** após onboarding |
| `INVOICE_PAYMENT_SUCCESS_URL` | `https://app.oxfieldservices.com/pay/callback` | Para onde o Stripe Checkout redireciona após pagar; default `<APP_URL>/pay/{id}/success` |
| `INVOICE_PAY_PUBLIC_BASE_URL` | `https://app.oxfieldservices.com/pay` | Base do botão "Pagar agora" no e-mail; se omitido o e-mail usa o link do Stripe Payment Link |
| `OX_PLATFORM_FEE_PERCENT` | `2.5` | Default; fee da plataforma em % |
| `OX_FEE_MODEL` | `pass-through` ou `absorbed` | `pass-through` = cliente paga subtotal+fee; `absorbed` = fee deduzida ao contratante |

**No Stripe Dashboard:**
- [ ] Ativar **Stripe Connect** (Standard accounts) — Settings → Connect
- [ ] Criar webhook endpoint: `<APP_URL>/payments/webhook` — eventos: `payment_intent.succeeded`, `payment_intent.payment_failed`, `account.updated`, `checkout.session.completed`, `transfer.created`
- [ ] Verificar moeda da conta Stripe vs `STRIPE_CHARGE_CURRENCY` (têm de ser compatíveis)

### 1.6 — Firebase Admin (Backend FCM push)

| Variável | Valor | Notas |
|---|---|---|
| `FIREBASE_PROJECT_ID` | `ox-field-services` | Mesmo projeto usado pelos apps Flutter e admin web |
| `FIREBASE_CLIENT_EMAIL` | `firebase-adminsdk-xxxxx@<project>.iam.gserviceaccount.com` | 🔒 De um service account JSON |
| `FIREBASE_PRIVATE_KEY` | `-----BEGIN PRIVATE KEY-----\n…\n-----END PRIVATE KEY-----\n` | 🔒 ⚠️ Manter os `\n` literais (escapados). Em Render/Railway, colar o valor multilinha entre aspas |

**Como obter:** Firebase Console → Project Settings → Service accounts → "Generate new private key" → o JSON descarregado tem `client_email` e `private_key`.

### 1.7 — Resend (e-mails de cobrança)

| Variável | Valor | Notas |
|---|---|---|
| `RESEND_API_KEY` | `re_…` | 🔒 [resend.com](https://resend.com) → API keys |
| `RESEND_FROM_EMAIL` | `OX <billing@dominio.com>` | Domínio tem de estar verificado no Resend; em dev usar `onboarding@resend.dev` |

### 1.8 — Redis / Bull queues

| Variável | Valor | Notas |
|---|---|---|
| `REDIS_URL` | `redis://default:<pass>@<host>.railway.app:6379` | 🔒 ⚠️ **Obrigatório** — sem isto a fila de relatórios (PDF) não roda |
| `REDIS_PASSWORD` | (em docker-compose) | 🔒 Só usado quando subir Redis local com docker-compose |

**Onde:** Railway plug-in `redis` (ou Render add-on, Upstash, etc.).

### 1.9 — DeepSeek (IA — opcional)

| Variável | Valor | Notas |
|---|---|---|
| `DEEPSEEK_API_KEY` | `sk-…` | 🔒 [api-docs.deepseek.com](https://api-docs.deepseek.com). Sem ele as features de IA (legendas, checklists) ficam desligadas |
| `DEEPSEEK_BASE_URL` | `https://api.deepseek.com` | Default ok |
| `DEEPSEEK_MODEL` | `deepseek-v4-flash` | Default sugerido |

### 1.10 — Universal Links / App Links (Fase 5 do plano)

| Variável | Valor | Notas |
|---|---|---|
| `APP_ANDROID_PACKAGE` | `com.oxservices.ox_app_client` | Default ok — coincide com `applicationId` do `ox-app-client/android/app/build.gradle.kts` |
| `APP_ANDROID_SHA256_FINGERPRINTS` | `AA:BB:…,11:22:…` | 🔒 ⚠️ **Sem isto o `/.well-known/assetlinks.json` devolve 503**. Lista separada por vírgulas (debug + release / Play App Signing) |
| `APP_IOS_TEAM_ID` | `ABCDE12345` | ⚠️ 10 chars — Apple Developer → Membership |
| `APP_IOS_BUNDLE_ID` | `com.oxservices.oxAppClient` | Default ok |

> Estas vars vão tanto em `ox-backend/.env` (não estritamente necessário aqui) **como em `ox-admin/.env`** — quem serve os ficheiros é o ox-admin via route handlers.

---

## 2. Admin Web — `ox-admin/.env`

### 2.1 — Supabase (browser + server)

| Variável | Valor | Notas |
|---|---|---|
| `NEXT_PUBLIC_SUPABASE_URL` | `https://<ref>.supabase.co` | ⚠️ Mesma do backend |
| `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY` | `sb_publishable_…` | ⚠️ **Preferida** (formato novo). Settings → API → "publishable" |
| `NEXT_PUBLIC_SUPABASE_ANON_KEY` | `eyJ…` | Fallback p/ projetos legacy. Define só se ainda não tens publishable key |

### 2.2 — Backend API

| Variável | Valor | Notas |
|---|---|---|
| `NEXT_PUBLIC_API_URL` | `http://localhost:3000` (dev) / `https://api.exemplo.com` (prod) | ⚠️ **Sem barra final**. Em ngrok/tunnel: `https://xxxx.ngrok-free.dev` |

### 2.3 — Google Maps

| Variável | Valor | Notas |
|---|---|---|
| `NEXT_PUBLIC_GOOGLE_MAPS_API_KEY` | `AIza…` | 🔒 Necessário para a tela de mapa. Google Cloud Console → APIs & Services → Maps JavaScript API + Places + Geocoding |

### 2.4 — Firebase Web (FCM)

| Variável | Valor | Notas |
|---|---|---|
| `NEXT_PUBLIC_FIREBASE_API_KEY` | `AIza…` | Firebase Console → Project Settings → "Web app" |
| `NEXT_PUBLIC_FIREBASE_AUTH_DOMAIN` | `<project>.firebaseapp.com` | — |
| `NEXT_PUBLIC_FIREBASE_PROJECT_ID` | `ox-field-services` | — |
| `NEXT_PUBLIC_FIREBASE_STORAGE_BUCKET` | `<project>.firebasestorage.app` | — |
| `NEXT_PUBLIC_FIREBASE_MESSAGING_SENDER_ID` | `420140898358` | — |
| `NEXT_PUBLIC_FIREBASE_APP_ID` | `1:…:web:…` | — |
| `NEXT_PUBLIC_FIREBASE_VAPID_KEY` | string base64 | ⚠️ Cloud Messaging → Web Push certificates → "Generate key pair". Sem isto, push web (`firebase-messaging-sw.js`) não funciona |

### 2.5 — Invoices preview (opcional)

| Variável | Valor | Notas |
|---|---|---|
| `NEXT_PUBLIC_OX_PLATFORM_FEE_PERCENT` | `2.5` | Manter alinhado com o backend |
| `NEXT_PUBLIC_OX_FEE_MODEL` | `pass-through` | idem |
| `NEXT_PUBLIC_STRIPE_DISPLAY_CURRENCY` | `EUR` | ISO 4217 — só para preview antes de criar PaymentIntent |

### 2.6 — Portal público + Smart App Banner (Fase 3 do plano)

| Variável | Valor | Notas |
|---|---|---|
| `NEXT_PUBLIC_IOS_APP_STORE_ID` | `1234567890` | ID numérico do app na App Store. Necessário para o Smart App Banner iOS (`<meta name="apple-itunes-app">`) |
| `NEXT_PUBLIC_IOS_APP_URL` | `https://apps.apple.com/app/id1234567890` | Para o `AppDownloadBanner` mobile |
| `NEXT_PUBLIC_ANDROID_APP_URL` | `https://play.google.com/store/apps/details?id=com.oxservices.ox_app_client` | idem |

### 2.7 — Universal Links / App Links (Fase 5 — servidos pelo admin)

| Variável | Valor | Notas |
|---|---|---|
| `APP_ANDROID_PACKAGE` | `com.oxservices.ox_app_client` | ⚠️ Lido pelo route handler `/.well-known/assetlinks.json` |
| `APP_ANDROID_SHA256_FINGERPRINTS` | `AA:BB:…,11:22:…` | 🔒 ⚠️ **Crítico**. Sem isto, o Android não verifica e os links HTTPS abrem no browser em vez do app |
| `APP_IOS_TEAM_ID` | `ABCDE12345` | ⚠️ Crítico para iOS Universal Links |
| `APP_IOS_BUNDLE_ID` | `com.oxservices.oxAppClient` | Default ok |

---

## 3. App Cliente — `ox-app-client` (Flutter)

Não usa `.env` — Flutter usa `--dart-define` em build/run.

### 3.1 — Variáveis `--dart-define`

| Variável | Default | Notas |
|---|---|---|
| `API_BASE_URL` | `http://192.168.1.18:3000` | ⚠️ **Tem de coincidir com `NEXT_PUBLIC_API_URL` do admin**. Em release, apontar ao backend público (HTTPS) |
| `SUPABASE_URL` | `https://pmsccdvhhhokormlvxww.supabase.co` | Substituir pelo URL do teu projeto Supabase em produção |
| `SUPABASE_ANON_KEY` | `YOUR_SUPABASE_ANON_KEY` | ⚠️ **Tem de ser substituído** — usar a `anon` key (não service_role) |
| `FIREBASE_ANDROID_API_KEY` | (default OX) | Sobrescrever só se mudares de projeto Firebase |
| `FIREBASE_ANDROID_APP_ID` | (default OX) | idem |
| `FIREBASE_IOS_API_KEY` | (default OX) | idem |
| `FIREBASE_IOS_APP_ID` | (default OX) | idem |
| `FIREBASE_IOS_BUNDLE_ID` | `com.oxservices.oxAppClient` | Tem de coincidir com Xcode `PRODUCT_BUNDLE_IDENTIFIER` |
| `FIREBASE_MESSAGING_SENDER_ID` | `420140898358` | — |
| `FIREBASE_PROJECT_ID` | `ox-field-services` | — |
| `FIREBASE_STORAGE_BUCKET` | `ox-field-services.firebasestorage.app` | — |

**Exemplo build release:**

```bash
flutter build apk --release \
  --dart-define=API_BASE_URL=https://api.oxfieldservices.com \
  --dart-define=SUPABASE_URL=https://pmsccdvhhhokormlvxww.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=eyJxxxxx
```

### 3.2 — Ficheiros nativos

#### Android

- [ ] `android/app/google-services.json` — descarregar do Firebase Console (app `com.oxservices.ox_app_client`)
- [ ] **Keystore release** em `android/key.properties` (não comitar) e referenciar no `build.gradle.kts`. Atualmente está a usar a debug key (linha 38–39 do `build.gradle.kts`)
- [ ] Extrair SHA-256 da release key:
  ```bash
  keytool -list -v -keystore <keystore.jks> -alias <alias>
  ```
  Adicionar a `APP_ANDROID_SHA256_FINGERPRINTS` no admin

#### iOS

- [ ] `ios/Runner/GoogleService-Info.plist` — descarregar do Firebase Console (app `com.oxservices.oxAppClient`)
- [ ] **Associated Domains capability** no Xcode → Runner → Signing & Capabilities → adicionar:
  - `applinks:app.oxfieldservices.com`
- [ ] **Push Notifications capability** no Xcode (para FCM)
- [ ] **APNs Authentication Key** (.p8) carregada no Firebase Console → Project Settings → Cloud Messaging → Apple app configuration
- [ ] **Provisioning profile** com Push Notifications + Associated Domains
- [ ] **Team ID** do Apple Developer → Membership → adicionar a `APP_IOS_TEAM_ID` no admin

---

## 4. App Worker — `ox-app-worker` (Flutter)

Mesmas variáveis `--dart-define` do client. Bundle/package diferente:

- Android package: `com.oxservices.ox_app_worker` (verificar)
- iOS bundle: `com.oxfieldservices.oxAppWorker`
- Default Stripe Connect deep link: `io.oxapp.worker://connect-return`

Configuração nativa similar ao client (`google-services.json`, `GoogleService-Info.plist`, APNs key, etc.).

---

## 5. Provedores externos — onde criar conta / configurar

### 5.1 — Supabase

- [ ] Criar projeto em [supabase.com](https://supabase.com)
- [ ] Ativar **Database password** + copiar `DATABASE_URL` (pooler) e `DIRECT_URL` (direct)
- [ ] Settings → API → copiar:
  - `URL` → `SUPABASE_URL` / `NEXT_PUBLIC_SUPABASE_URL`
  - `service_role` JWT → `SUPABASE_SERVICE_KEY` 🔒
  - `publishable` (formato `sb_publishable_…`) → `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY`
- [ ] Storage → criar buckets (ver §1.4)
- [ ] Rodar migrations: `cd ox-backend && npm run db:migrate`
- [ ] Validar: `npm run db:post-schema`

### 5.2 — Firebase

- [ ] Criar projeto Firebase (`ox-field-services` ou outro)
- [ ] Adicionar **3 apps**:
  - Android `com.oxservices.ox_app_client` → descarregar `google-services.json`
  - Android `com.oxservices.ox_app_worker` → idem (separar projects ou apps)
  - iOS `com.oxservices.oxAppClient` → descarregar `GoogleService-Info.plist`
  - iOS `com.oxfieldservices.oxAppWorker` → idem
  - Web → copiar config para `NEXT_PUBLIC_FIREBASE_*` no admin
- [ ] Cloud Messaging → habilitar
- [ ] **Apple app config** → carregar **APNs Authentication Key (.p8)** + Key ID + Team ID
- [ ] Web Push → "Generate key pair" → `NEXT_PUBLIC_FIREBASE_VAPID_KEY`
- [ ] Service accounts → "Generate new private key" → JSON com `client_email` + `private_key` (vão para o backend)

### 5.3 — Stripe

- [ ] Criar conta em [stripe.com](https://stripe.com)
- [ ] Developers → API keys → copiar **Secret** (`sk_…`) e **Publishable** (`pk_…`)
- [ ] Settings → Connect → ativar (modelo **Standard**)
- [ ] Developers → Webhooks → "Add endpoint" → URL = `<APP_URL>/payments/webhook`
- [ ] Selecionar eventos:
  - `payment_intent.succeeded`
  - `payment_intent.payment_failed`
  - `checkout.session.completed`
  - `account.updated`
  - `transfer.created`
- [ ] Copiar **Signing secret** (`whsec_…`) → `STRIPE_WEBHOOK_SECRET`

### 5.4 — Apple Developer (US$ 99/ano)

- [ ] Membership → copiar **Team ID** (10 chars) → `APP_IOS_TEAM_ID`
- [ ] Certificates → criar **APNs Authentication Key** (.p8) + guardar Key ID
- [ ] Identifiers → criar bundle IDs:
  - `com.oxservices.oxAppClient` (com **Push Notifications** + **Associated Domains**)
  - `com.oxfieldservices.oxAppWorker` (idem)
- [ ] Provisioning profiles → criar perfis distribution para ambos

### 5.5 — Google Play Console (US$ 25 one-time)

- [ ] Criar app `com.oxservices.ox_app_client` (e o do worker)
- [ ] Setup → **App integrity** → ativar **Play App Signing** (default)
- [ ] Copiar SHA-256 do **App signing key** → `APP_ANDROID_SHA256_FINGERPRINTS` (junto com o do upload key e do debug key)

### 5.6 — Resend (e-mails)

- [ ] Criar conta em [resend.com](https://resend.com)
- [ ] Verificar domínio (records DNS SPF + DKIM)
- [ ] API keys → copiar → `RESEND_API_KEY`

### 5.7 — Redis (Railway/Upstash/Render)

- [ ] Provisionar Redis (Railway é o atualmente referenciado no `.env.example`)
- [ ] Copiar URL completa com password embutida → `REDIS_URL`

### 5.8 — DeepSeek (opcional — IA)

- [ ] Criar conta em [platform.deepseek.com](https://platform.deepseek.com)
- [ ] Top-up de créditos
- [ ] API keys → criar → `DEEPSEEK_API_KEY`

### 5.9 — Google Maps (admin)

- [ ] Google Cloud Console → New project (ou reutilizar Firebase project)
- [ ] APIs & Services → ativar:
  - Maps JavaScript API
  - Places API
  - Geocoding API
- [ ] Credentials → "API key" → restringir a domínios HTTP do admin → `NEXT_PUBLIC_GOOGLE_MAPS_API_KEY`

---

## 6. Domínios / DNS

> Para Universal Links / App Links funcionarem, **o domínio público do ox-admin TEM DE coincidir** com o `android:host` em `ox-app-client/android/app/src/main/AndroidManifest.xml` (atualmente `app.oxfieldservices.com`) e com o entitlement `applinks:app.oxfieldservices.com` no Xcode.

### 6.1 — Domínios mínimos sugeridos

| Domínio | Aponta para | Notas |
|---|---|---|
| `api.oxfieldservices.com` (ou `.org`) | Backend NestJS (Render/Railway/VPS) | Define `APP_URL` aqui |
| `app.oxfieldservices.com` | Admin Next.js | ⚠️ Define `CLIENT_PORTAL_URL` aqui. Tem de servir `/.well-known/*` por HTTPS sem redirect |

### 6.2 — Validação dos `.well-known`

Depois do deploy, validar:

```bash
curl -I https://app.oxfieldservices.com/.well-known/assetlinks.json
# Esperado: 200 OK, Content-Type: application/json

curl -I https://app.oxfieldservices.com/.well-known/apple-app-site-association
# Esperado: 200 OK, Content-Type: application/json (sem charset)
```

**Validador Google (Android):**
```
https://digitalassetlinks.googleapis.com/v1/statements:list?source.web.site=https://app.oxfieldservices.com&relation=delegate_permission/common.handle_all_urls
```

**Validador Apple (iOS) num Mac:**
```bash
xcrun swcutil dl -d app.oxfieldservices.com
```

Ou via cache CDN:
```
https://app-site-association.cdn-apple.com/a/v1/app.oxfieldservices.com
```

---

## 7. Quick-start dev local

```bash
# 1. Postgres local via Supabase CLI
supabase start            # porta 54322

# 2. Backend
cd ox-backend
cp .env.example .env
# preencher pelo menos: DATABASE_URL/DIRECT_URL (local), SUPABASE_URL/SERVICE_KEY (cloud),
#                       JWT_SECRET, JWT_REFRESH_SECRET, STRIPE_*, FIREBASE_*, REDIS_URL
npm install
npm run db:migrate
npm run db:post-schema
npm run start:dev          # http://localhost:3000

# 3. Admin web
cd ../ox-admin
cp .env.example .env
# preencher: NEXT_PUBLIC_API_URL=http://localhost:3000, SUPABASE_URL/PUBLISHABLE_KEY,
#            FIREBASE_*, GOOGLE_MAPS
npm install
npm run dev                # http://localhost:3001

# 4. App cliente
cd ../ox-app-client
flutter pub get
flutter run \
  --dart-define=API_BASE_URL=http://192.168.1.18:3000 \
  --dart-define=SUPABASE_URL=https://<ref>.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=eyJxxxxx
```

> Em LAN (telemóvel físico), `API_BASE_URL` tem de ser o **IP do PC** (não `localhost`). Para `http://` em release, o iOS exige `NSAllowsArbitraryLoads` no Info.plist (já configurado para `NSAllowsLocalNetworking`).

---

## 8. Quick-start production

### 8.1 — Backend (Render Web Service ou similar)

- [ ] Build command: `npm install && npm run build && npm run db:deploy`
- [ ] Start command: `npm run start:prod`
- [ ] Environment variables: TODAS as de `ox-backend/.env` (§1)
- [ ] Health check path: `/health` (se existir) ou `/`
- [ ] Custom domain: `api.oxfieldservices.com` (com cert)

### 8.2 — Admin (Vercel ou Render Web Service)

- [ ] Build command: `npm install && npm run build`
- [ ] Start command: `npm start`
- [ ] Environment variables: TODAS as de `ox-admin/.env` (§2)
- [ ] Custom domain: `app.oxfieldservices.com` (com cert)
- [ ] **Importante:** `output: 'standalone'` já está em `next.config.mjs` — Render serve isso bem; em Vercel é nativo

### 8.3 — Apps Flutter

- [ ] **Android:** assinar com release keystore, `flutter build appbundle --release --dart-define=...` → upload para Play Console (internal testing primeiro)
- [ ] **iOS:** `flutter build ipa --release --dart-define=...` → upload via Transporter ou `xcrun altool` para App Store Connect (TestFlight primeiro)

---

## 9. Checklist final (pré-launch)

### Bloqueantes para **link público funcionar de ponta a ponta**

- [ ] Backend deployado em HTTPS com `APP_URL`, `CLIENT_PORTAL_URL` corretos
- [ ] Admin deployado em `app.oxfieldservices.com` (HTTPS)
- [ ] `OX_PROJECT_LINK_SECRET` definido no backend
- [ ] `/.well-known/assetlinks.json` retorna 200 com fingerprint correto
- [ ] `/.well-known/apple-app-site-association` retorna 200 com Team ID + bundle correto
- [ ] App cliente Android instalado abre `https://app.oxfieldservices.com/p/...` direto no app (Android 12+ pode levar até 24h após install para `autoVerify` ativar)
- [ ] App cliente iOS instalado abre o mesmo link via Universal Link (depois do swcd consultar a CDN da Apple)
- [ ] Smart App Banner aparece no Safari mobile (precisa `NEXT_PUBLIC_IOS_APP_STORE_ID` definido)
- [ ] WhatsApp share button gera link partilhável (já funciona, validar `publicUrl` na resposta da API)

### Bloqueantes adicionais para **pagamentos** funcionarem

- [ ] Stripe Connect ativo
- [ ] Webhook recebendo eventos (testar com Stripe CLI: `stripe listen --forward-to localhost:3000/payments/webhook`)
- [ ] `STRIPE_CHARGE_CURRENCY` compatível com país da conta Stripe
- [ ] Worker tem onboarding completo (Connect Standard) antes de receber transfers
- [ ] Resend a enviar e-mails (validar com endpoint de teste)

### Bloqueantes adicionais para **push notifications**

- [ ] FCM ativo no Firebase Console
- [ ] APNs key carregada no Firebase
- [ ] Service account JSON copiado para `FIREBASE_*` do backend
- [ ] Web Push VAPID key no admin
- [ ] Permission "POST_NOTIFICATIONS" pedida nos apps (Android 13+)

---

## 10. Referência — comandos para extrair fingerprints/IDs

### SHA-256 do keystore Android

```bash
# Debug (mesma para todos os devs num PC):
keytool -list -v -keystore "%USERPROFILE%\.android\debug.keystore" -alias androiddebugkey -storepass android -keypass android

# Release (a tua):
keytool -list -v -keystore release.keystore -alias <alias>

# Procurar a linha "SHA256:"
```

### SHA-256 do Play App Signing key

Play Console → o teu app → **Setup** → **App integrity** → tab **App signing** → copiar **SHA-256 certificate fingerprint** do "App signing key".

### Apple Team ID

[developer.apple.com/account](https://developer.apple.com/account) → **Membership** → "Team ID" (10 chars uppercase).

### iOS App Store ID (após app submetido)

App Store Connect → My Apps → o teu app → tab **App Information** → "Apple ID" (número, ex.: `1234567890`).

### Android — gerar nova keystore release

```bash
keytool -genkey -v -keystore release.keystore -alias ox-app-client -keyalg RSA -keysize 2048 -validity 10000
```

Guardar **fora do repo**, nunca comitar. Adicionar ao `android/key.properties`:

```properties
storePassword=...
keyPassword=...
keyAlias=ox-app-client
storeFile=../release.keystore
```

---

## Apêndice — Tabela consolidada de segredos

| Onde | Segredo | Como obter |
|---|---|---|
| `ox-backend/.env` | `DATABASE_URL` | Supabase Settings → Database → Pooler |
| `ox-backend/.env` | `DIRECT_URL` | Supabase Settings → Database → Direct |
| `ox-backend/.env` | `SUPABASE_SERVICE_KEY` | Supabase Settings → API → service_role |
| `ox-backend/.env` | `JWT_SECRET` / `JWT_REFRESH_SECRET` | `openssl rand -base64 64` |
| `ox-backend/.env` | `OX_PROJECT_LINK_SECRET` | `openssl rand -base64 32` |
| `ox-backend/.env` | `INVOICE_PUBLIC_TOKEN_SECRET` | `openssl rand -base64 32` |
| `ox-backend/.env` | `STRIPE_SECRET_KEY` | Stripe Dashboard → Developers → API keys |
| `ox-backend/.env` | `STRIPE_WEBHOOK_SECRET` | Stripe Dashboard → Webhooks → endpoint |
| `ox-backend/.env` | `FIREBASE_PRIVATE_KEY` | Firebase → Service accounts → Generate new key |
| `ox-backend/.env` | `RESEND_API_KEY` | Resend → API keys |
| `ox-backend/.env` | `REDIS_URL` | Railway/Upstash/Render Redis add-on |
| `ox-backend/.env` | `DEEPSEEK_API_KEY` | DeepSeek platform → API keys |
| `ox-admin/.env` | `NEXT_PUBLIC_GOOGLE_MAPS_API_KEY` | Google Cloud Console → Credentials |
| `ox-admin/.env` | `APP_ANDROID_SHA256_FINGERPRINTS` | `keytool -list -v` + Play Console App Signing |
| `ox-admin/.env` | `APP_IOS_TEAM_ID` | Apple Developer → Membership |
| `ox-app-client` (`--dart-define`) | `SUPABASE_ANON_KEY` | Supabase Settings → API → anon |
| `ox-app-client/android/app/google-services.json` | _ficheiro_ | Firebase Console → Android app |
| `ox-app-client/ios/Runner/GoogleService-Info.plist` | _ficheiro_ | Firebase Console → iOS app |
| `ox-app-client/android/release.keystore` | _ficheiro_ | `keytool -genkey -v -keystore …` |

---

**Última revisão:** 2026-05-07. Manter sincronizado quando novas envs forem adicionadas — toda env nova deve aparecer nos `.env.example` correspondentes E neste documento.
