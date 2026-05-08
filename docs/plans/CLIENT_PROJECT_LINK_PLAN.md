# Plano: Link de Projeto Automático para o Cliente (estilo CompanyCam)

**Objetivo:** O admin cria um projeto e o cliente recebe/acessa o link sem precisar cadastrar nada manualmente no app. O link abre diretamente no app do cliente (deep link) ou no navegador com fallback web.

---

## Como o CompanyCam funciona (referência)

1. Admin cria projeto → link público único gerado automaticamente
2. Admin envia o link por qualquer canal (WhatsApp, email, SMS, cópia)
3. Cliente clica no link:
   - **App instalado** → abre direto na tela do projeto
   - **Sem app** → abre página web com banner "Baixe o app"
4. Cliente vê progresso, fotos, fases — sem login obrigatório
5. Opcionalmente: cliente se "identifica" com email para receber notificações futuras

---

## Estado Atual (o que já existe)

| Recurso | Status | Local |
|---|---|---|
| `Project.publicLinkNonce` (token rotativo) | ✅ Existe | `schema.prisma` |
| `GET /projects/public/:token` | ✅ Existe | `public-projects.controller.ts` |
| Comentários do cliente sem login | ✅ Existe | `public-projects.controller.ts` |
| `ClientProjectPortal` (web view pública) | ✅ Existe | `ox-admin/app/[locale]/project/` |
| WhatsApp share button | ✅ Existe | `InvitePanel.tsx` |
| Deep link infrastructure no Flutter | ✅ Existe | `app_links ^7.0.0` no worker app |
| Geração automática do link ao criar projeto | ✅ Feito (Fase 1–2) | `publicLinkNonce` + `publicUrl`; modal após criar em `CreateProjectForm` |
| Deep link handler no app do cliente | ✅ Feito (Fase 4) | `ox-app-client` — `app_links`, `oxfield://project/…`, `/public-project/:token` |
| Botão "Compartilhar com cliente" proeminente | ✅ Feito (Fase 2) | `ClientShareSection` no detalhe do projeto |
| Banner "Baixe o app" no portal web (mobile) | ❌ Falta | Portal público (Fase 3) |
| QR Code para compartilhamento presencial | ✅ Feito (Fase 2) | `ClientShareSection` + `qrcode.react` |

---

## Arquitetura da Solução

```
Admin cria projeto
       │
       ▼
Backend gera publicLinkNonce automaticamente (já acontece)
       │
       ▼
Admin vê link proeminente na tela do projeto
[Copiar] [WhatsApp] [Email] [QR Code]
       │
       ▼
Cliente recebe link: https://app.oxfieldservices.com/p/{nonce}
       │
       ├─── App instalado ──→ Deep Link ──→ Tela do projeto no app cliente
       │
       └─── Sem app ────────→ Portal Web ──→ Banner "Baixe o app"
                                             + View completa do projeto
```

---

## Fases de Implementação

---

### Fase 1 — Backend (mínimo necessário) ✅ **Concluída**

**Objetivo:** Garantir que o `publicLinkNonce` seja gerado na criação e expor o URL completo.

#### 1.1 — Verificar geração automática do nonce ✅

**Nota:** Implementado com `publicLinkNonce: randomUUID()` em `create()`; o URL partilhável no admin usa **token assinado** (`/project/{token}`), não o nonce em claro — ver `buildClientPortalUrl` e env `CLIENT_PORTAL_URL` / `APP_PUBLIC_URL`.

#### 1.2 — Incluir `publicUrl` na resposta do projeto ✅

**Nota:** `publicUrl` em `formatResponse` + `ProjectResponseDto`; path efetivo alinhado ao portal Next (`/project/...`).

_(Referência original do plano: snippet abaixo usava `/p/{nonce}`; implementação usa token assinado.)_

```typescript
// Histórico do plano (não literal na implementação):
publicUrl: `${process.env.APP_PUBLIC_URL}/p/${project.publicLinkNonce}`,
```

#### 1.3 — Verificar rota pública existente ✅

**Nota:** `GET /projects/public/:token` continua anónimo; resposta inclui `organizationName` e `organizationLogo`. O `:token` é o **token assinado** (`projectId.sig`), não o UUID `publicLinkNonce`.

#### 1.4 — Novo endpoint de identificação do cliente (opcional no link) ✅

**Nota:** `POST /projects/public/:token/identify` + campos `publicPortalEmail`, `publicPortalName`, `publicPortalIdentifiedAt` em `Project`.

```
POST /projects/public/:token/identify
Body: { email: string, name: string }
```

Permite o cliente se identificar para receber notificações sem criar conta completa.

---

### Fase 2 — Admin Web (ox-admin) — Mudanças de UI ✅ **Concluída**

**Objetivo:** O link do cliente fica visível e fácil de compartilhar em todo o fluxo admin.

#### 2.1 — Banner de compartilhamento na criação do projeto (após sucesso) ✅

#### 2.2 — Seção "Link do Cliente" no detalhe do projeto ✅

Componente: `ox-admin/components/features/projects/ClientShareSection.tsx` — também usado no modal pós-criação.

#### 2.3 — Mensagem pré-formatada para WhatsApp/Email ✅

#### 2.4 — Indicador de acesso no painel do projeto ✅

**Nota:** Sem `viewCount` ainda; mostra **última identificação opcional** via portal (`publicPortalIdentifiedAt`), quando o cliente submete o formulário do endpoint 1.4 (formulário público na Fase 3).

---

### Fase 3 — Portal Web Público (ox-admin) — Melhorias de UX

**Objetivo:** Melhorar a experiência do cliente que acessa pelo navegador (sem app).

#### 3.1 — Rota limpa `/p/[nonce]`

Arquivo novo: `ox-admin/app/[locale]/p/[nonce]/page.tsx`

Rota mais curta e direta (atualmente pode ser `/project/[token]`). Redireciona para a view pública existente ou substitui.

#### 3.2 — Banner "Baixe o app" (apenas em mobile)

Arquivo: `ox-admin/app/[locale]/p/[nonce]/page.tsx` ou componente `AppDownloadBanner.tsx`

```tsx
// Detectar mobile via user-agent ou next/headers
// Mostrar banner fixo no topo somente em dispositivos móveis:

<AppDownloadBanner
  deepLink={`oxfield://project/${nonce}`}
  androidUrl="https://play.google.com/..."
  iosUrl="https://apps.apple.com/..."
/>
```

Aparência:
```
┌────────────────────────────────────────────────────┐
│ 📱  Acompanhe pelo app para uma melhor experiência │
│     [Abrir no app]  [Baixar agora]          [✕]   │
└────────────────────────────────────────────────────┘
```

O botão "Abrir no app" tenta o deep link `oxfield://project/{nonce}`. Se falhar (app não instalado), mostra a loja.

#### 3.3 — Smart App Banner (iOS/Safari nativo)

Adicionar meta tag no `<head>` da página pública:

```html
<meta name="apple-itunes-app" content="app-id=SEU_APP_ID, app-argument=oxfield://project/abc123">
```

iOS exibe automaticamente um banner nativo para baixar/abrir o app.

#### 3.4 — Formulário de identificação do cliente (opcional)

No final da página pública, seção discreta:

```
💬 Quer receber atualizações por WhatsApp?
[Seu nome] [Seu email ou celular] [Quero receber]
```

Chama o endpoint `POST /projects/public/:token/identify`.

#### 3.5 — Melhorias visuais no portal público

- Logo da organização no topo
- Status do projeto como badge colorido
- Timeline de fases com % de conclusão
- Galeria de fotos por fase (com lightbox)
- Seção de comentários funcional
- Footer com informações de contato da empresa

---

### Fase 4 — App do Cliente Flutter (ox-app-client) — Deep Link ✅ **Concluída**

**Objetivo:** Link abre direto na tela do projeto dentro do app, sem login necessário.

**Nota:** O segmento de URL é o **token assinado** (`projectId.sig`), não o UUID `publicLinkNonce` — alinhado com `GET /projects/public/:token`.

#### 4.1 — Registrar scheme de deep link

Arquivo: `ox-app-client/android/app/src/main/AndroidManifest.xml`

```xml
<intent-filter android:autoVerify="true">
    <action android:name="android.intent.action.VIEW" />
    <category android:name="android.intent.category.DEFAULT" />
    <category android:name="android.intent.category.BROWSABLE" />
    <!-- Deep link de app -->
    <data android:scheme="oxfield" android:host="project" />
    <!-- Universal link (HTTPS) -->
    <data android:scheme="https" android:host="app.oxfieldservices.com" android:pathPrefix="/p/" />
</intent-filter>
```

Arquivo: `ox-app-client/ios/Runner/Info.plist`

```xml
<key>CFBundleURLTypes</key>
<array>
    <dict>
        <key>CFBundleURLSchemes</key>
        <array>
            <string>oxfield</string>
        </array>
    </dict>
</array>
```

#### 4.2 — Handler de deep link no app

Arquivo: `ox-app-client/lib/app.dart` (ou `main.dart`)

```dart
// Usando app_links (já presente no worker app)
final _appLinks = AppLinks();

void _initDeepLinks() {
  _appLinks.uriLinkStream.listen((uri) {
    _handleDeepLink(uri);
  });
}

void _handleDeepLink(Uri uri) {
  // oxfield://project/abc123
  // https://app.oxfieldservices.com/p/abc123
  if (uri.pathSegments.contains('project') || uri.path.startsWith('/p/')) {
    final nonce = uri.pathSegments.last;
    router.go('/public-project/$nonce');
  }
}
```

#### 4.3 — Rota e tela de projeto público no app

Arquivo: `ox-app-client/lib/router.dart`

```dart
GoRoute(
  path: '/public-project/:nonce',
  builder: (context, state) => PublicProjectScreen(
    nonce: state.pathParameters['nonce']!,
  ),
),
```

Arquivo novo: `ox-app-client/lib/features/public_project/public_project_screen.dart`

**A tela mostra (sem login):**
- Nome e status do projeto
- Progresso geral (% das fases)
- Timeline de fases com fotos
- Botão "Comentar" (abre modal com campo de texto)
- Banner "Criar conta para mais funcionalidades" (CTA suave)

#### 4.4 — Provider/Repository para projeto público

Arquivo: `ox-app-client/lib/features/public_project/public_project_repository.dart`

```dart
// Chama GET /projects/public/:token (não autenticado)
Future<PublicProjectDto> getPublicProject(String nonce) async {
  final response = await dio.get('/projects/public/$nonce');
  return PublicProjectDto.fromJson(response.data);
}
```

---

### Fase 5 — Universal Links / App Links (verificação de domínio) ✅ **Concluída**

**Objetivo:** Links `https://app.oxfieldservices.com/p/...` abrem no app sem mostrar o navegador.

**Implementação:** servida via **route handlers** do Next.js (não estática em `public/`) para garantir `Content-Type` correto, permitir configuração por env e responder com `503` claro quando faltam segredos. O middleware (`ox-admin/middleware.ts`) tem bypass explícito para `/.well-known/*`, evitando redirects do `next-intl`.

#### 5.1 — Android App Links (`.well-known/assetlinks.json`) ✅

Arquivo: `ox-admin/app/.well-known/assetlinks.json/route.ts` (servido em `GET /.well-known/assetlinks.json`).

Env (em `ox-admin/.env`):

```bash
APP_ANDROID_PACKAGE=com.oxservices.ox_app_client            # já é o default
APP_ANDROID_SHA256_FINGERPRINTS=AA:BB:CC:...,11:22:33:...   # debug + release / Play App Signing
```

Resposta gerada (formato):

```json
[
  {
    "relation": ["delegate_permission/common.handle_all_urls"],
    "target": {
      "namespace": "android_app",
      "package_name": "com.oxservices.ox_app_client",
      "sha256_cert_fingerprints": ["AA:BB:CC:..."]
    }
  }
]
```

> **Onde ir buscar o fingerprint:** `keytool -list -v -keystore <keystore> -alias <alias>` para a release key local. Se usar **Play App Signing**, copiar o SHA-256 do **App signing key** em Play Console → Setup → App integrity (não o "Upload key", que muda quando assinas pela Play).

#### 5.2 — iOS Universal Links (`apple-app-site-association`) ✅

Arquivo: `ox-admin/app/.well-known/apple-app-site-association/route.ts` (servido em `GET /.well-known/apple-app-site-association`, **sem extensão**, com `Content-Type: application/json`).

Env (em `ox-admin/.env`):

```bash
APP_IOS_TEAM_ID=ABCDE12345                  # 10 chars — Apple Developer → Membership
APP_IOS_BUNDLE_ID=com.oxservices.oxAppClient # já é o default
```

Resposta gerada (formato):

```json
{
  "applinks": {
    "apps": [],
    "details": [{
      "appID": "ABCDE12345.com.oxservices.oxAppClient",
      "appIDs": ["ABCDE12345.com.oxservices.oxAppClient"],
      "paths": ["/p/*", "/project/*"],
      "components": [
        { "/": "/p/*",       "comment": "Public client portal (short link)" },
        { "/": "/project/*", "comment": "Public client portal (legacy)" }
      ]
    }]
  }
}
```

#### 5.3 — Requisitos de deployment

Para a verificação correr no primeiro install do app:

1. O domínio onde o `ox-admin` está exposto **tem de coincidir** com o `android:host` em `ox-app-client/android/app/src/main/AndroidManifest.xml` (atualmente `app.oxfieldservices.com`) e com a *Associated Domains capability* do Runner.app no Xcode (`applinks:app.oxfieldservices.com`).
2. Os endpoints `/.well-known/assetlinks.json` e `/.well-known/apple-app-site-association` têm de responder por **HTTPS sem redirect**, com **status 200** e o `Content-Type` `application/json` (já garantido pelos route handlers).
3. Validação:
   - Android: `https://digitalassetlinks.googleapis.com/v1/statements:list?source.web.site=https://app.oxfieldservices.com&relation=delegate_permission/common.handle_all_urls`
   - iOS: `https://app-site-association.cdn-apple.com/a/v1/app.oxfieldservices.com` (cache do swcd) ou `xcrun swcutil dl -d app.oxfieldservices.com` num Mac.

---

## Componentes a Criar/Modificar

### ox-admin (Next.js)

| Arquivo | Ação | Descrição |
|---|---|---|
| `components/features/projects/ClientShareSection.tsx` | ✅ CRIADO | Seção com link + botões de compartilhamento + QR (modal interno) |
| `components/features/projects/QRCodeModal.tsx` | N/A | QR integrado em `ClientShareSection` |
| `components/features/projects/AppDownloadBanner.tsx` | PENDENTE (Fase 3) | Banner mobile para download do app |
| `components/features/projects/CreateProjectForm.tsx` | ✅ MODIFICADO | Modal com link após criação bem-sucedida |
| `app/[locale]/(dashboard)/projects/[id]/page.tsx` | ✅ MODIFICADO | Inclui `ClientShareSection` |
| `app/[locale]/p/[nonce]/page.tsx` | PENDENTE (Fase 3) | Rota curta `/p/{nonce}` |
| `app/.well-known/assetlinks.json/route.ts` | ✅ CRIADO (Fase 5.1) | Route handler dinâmico (env-driven) |
| `app/.well-known/apple-app-site-association/route.ts` | ✅ CRIADO (Fase 5.2) | Route handler com `Content-Type: application/json` |
| `middleware.ts` | ✅ MODIFICADO (Fase 5) | Bypass de `/.well-known/*` no next-intl |

### ox-backend (NestJS)

| Arquivo | Ação | Descrição |
|---|---|---|
| `modules/projects/projects.service.ts` | ✅ | `publicLinkNonce`, `publicUrl`, `organization` em respostas |
| `modules/projects/public-projects.controller.ts` | ✅ | `organizationName` / `organizationLogo`; `POST .../identify` |
| `modules/projects/dto/` | ✅ | `publicUrl`; migração `publicPortal*` para identify |

### ox-app-client (Flutter)

| Arquivo | Ação | Descrição |
|---|---|---|
| `android/app/src/main/AndroidManifest.xml` | ✅ | intent filters `oxfield`, HTTPS `/p/`, `/project/` |
| `ios/Runner/Info.plist` | ✅ | scheme `oxfield` junto a `io.oxapp.client` |
| `lib/app.dart` | ✅ | `AppLinks` + `parsePublicProjectTokenFromUri` |
| `lib/core/router/app_router.dart` | ✅ | Rota `/public-project/:token` (pública) |
| `lib/features/public_project/public_project_screen.dart` | ✅ | Tela portal sem login |
| `lib/features/public_project/public_project_repository.dart` | ✅ | GET/POST públicos |

---

## Ordem de Implementação Sugerida

```
Semana 1: Backend + Admin UI básica
  ├── ✅ 1.1 Verificar/garantir publicLinkNonce automático
  ├── ✅ 1.2 publicUrl no DTO de resposta
  ├── ✅ 2.1 Mostrar link após criação do projeto
  └── ✅ 2.2 ClientShareSection no detalhe do projeto

Semana 2: Portal web público melhorado
  ├── 3.1 Rota /p/[nonce]
  ├── 3.2 Banner "Baixe o app" mobile
  └── 3.5 Melhorias visuais no portal

Semana 3: Deep link no app do cliente
  ├── ✅ 4.1 Registrar schemes no Android/iOS
  ├── ✅ 4.2 Handler de deep link
  ├── ✅ 4.3 Rota e tela de projeto público
  └── ✅ 4.4 Repository para API pública

Semana 4: Polish + Universal Links
  ├── ✅ 5.1 assetlinks.json (Android) — route handler env-driven
  ├── ✅ 5.2 apple-app-site-association (iOS) — route handler env-driven
  ├── ✅ 1.4 Identificação opcional do cliente (backend + armazenamento; UI portal na Fase 3)
  └── 3.4 Formulário de identificação no portal web
```

---

## Dependências a Instalar

### ox-admin
```bash
npm install qrcode.react  # QR Code — ✅ instalado (Fase 2)
```

### ox-app-client
```yaml
# pubspec.yaml
app_links: ^7.0.0  # já está no worker, replicar no client
```

---

## Métricas de Sucesso

- Cliente consegue acessar projeto clicando no link sem nenhuma ação prévia no app
- Taxa de clique no link > abertura no app (Universal Links funcionando)
- Redução no suporte por "como acesso meu projeto?"
- View count do portal público auditável pelo admin
