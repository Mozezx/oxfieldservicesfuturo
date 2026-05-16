# Plano: Refatoração Completa do Sistema de Notificações

**Data:** 2026-05-16  
**Escopo:** ox-backend · ox-app-worker · ox-app-inspector · ox-app-client

---

## Contexto

O sistema de notificações usa Firebase Cloud Messaging (FCM) com templates i18n no backend (`notification-copy.service.ts`) e recepção via `flutter_local_notifications` nos apps Flutter.

Problemas a corrigir:

1. Termo "evidências" deve virar "atualizações"
2. Frase "avançou no fluxo" deve virar "está em andamento"
3. Aspas (`"`) em volta de nomes de projeto/fase nas mensagens devem ser removidas
4. Notificações verbosas → linguagem objetiva e direta
5. Inspector não recebe notificações FCM (sem `push_notifications_service.dart`)
6. Barra de notificações mostra o logotipo da empresa nos dois lados (ícone pequeno + ícone grande duplicado)

---

## M1 — Corrigir aparência na barra de notificações

**Arquivo:** `ox-app-worker/lib/core/notifications/push_notifications_service.dart`  
**Arquivo:** `ox-app-client/lib/core/notifications/push_notifications_service.dart`

### Problema
`largeIcon: DrawableResourceAndroidBitmap('ic_launcher_foreground')` coloca o logo da empresa no lado direito. O `ic_stat_ox` (bell icon) já aparece no lado esquerdo/topo. Resultado: logo nos dois lados.

### Solução
Remover `largeIcon` do `AndroidNotificationDetails`. O Android mostra o ícone pequeno centralizado quando não há `largeIcon`. Ícone monocromático simples, sem duplicação.

```dart
// ANTES
AndroidNotificationDetails(
  'ox_default',
  'OX Notificações',
  importance: Importance.high,
  priority: Priority.high,
  icon: 'ic_stat_ox',
  largeIcon: DrawableResourceAndroidBitmap('ic_launcher_foreground'),
)

// DEPOIS
AndroidNotificationDetails(
  'ox_default',
  'OX Notificações',
  importance: Importance.high,
  priority: Priority.high,
  icon: 'ic_stat_ox',
  // largeIcon removido — evita logotipo duplicado na barra
)
```

**Tarefa:**
- [x] Remover `largeIcon` em `ox-app-worker`
- [x] Remover `largeIcon` em `ox-app-client`
- [x] Verificar se `ox-app-inspector` (quando implementado em M4) também não usa largeIcon

---

## M2 — Reescrever templates de notificação (backend)

**Arquivo:** `ox-backend/src/modules/notifications/notification-copy.service.ts`

### 2.1 Renomear tipos de evento (sem quebrar o enum)

Os tipos do enum `NotificationType` **não mudam** (compatibilidade com banco/FCM), mas os textos visíveis ao usuário mudam.

| Tipo | Mudança |
|------|---------|
| `phase_evidence_uploaded` | Título: Novas **atualizações** / Body objetivo |
| `evidence_commented` | Título: Comentário em **atualização** |
| `project_matched` | Body: **está em andamento** (remover "avançou no fluxo") |
| `project_activated` | Body: **está em andamento** |
| Todos | Remover aspas em torno de `{projectTitle}` e `{phaseName}` |

### 2.2 Textos revisados (PT-BR) — todos os 27 tipos

**Regras:**
- Sem aspas em nomes de variáveis
- Frases curtas, no máximo 2 linhas
- Sujeito claro: quem fez o quê

#### Projetos

| Tipo | Título | Body |
|------|--------|------|
| `user_welcome` | Bem-vindo à OX | Sua conta está pronta. Explore projetos disponíveis. |
| `project_created` | Projeto criado | {projectTitle} foi registrado e aguarda validação. |
| `project_in_validation` | Em validação | {projectTitle} está sendo analisado. |
| `project_matched` | Projeto em andamento | {projectTitle} está em andamento e aguarda execução. |
| `project_activated` | Projeto ativo | {projectTitle} está em andamento. |
| `project_closing` | Projeto encerrando | {projectTitle} está sendo encerrado. |
| `project_closed` | Projeto encerrado | {projectTitle} foi concluído. |
| `project_rejected` | Projeto recusado | {projectTitle} foi recusado. Veja o motivo no app. |

#### Fases e Atualizações

| Tipo | Título | Body |
|------|--------|------|
| `phase_started` | Fase iniciada | {phaseName} em {projectTitle} foi iniciada. |
| `phase_evidence_uploaded` | Novas atualizações | {workerName} enviou atualizações em {phaseName}. |
| `phase_under_review` | Em revisão | {phaseName} está em revisão. |
| `phase_validated` | Fase aprovada | {phaseName} em {projectTitle} foi aprovada. |
| `phase_rejected` | Fase recusada | {phaseName} foi recusada. Veja o motivo no app. |
| `evidence_commented` | Novo comentário | Comentário adicionado em {phaseName}. |
| `phase_client_commented` | Cliente comentou | O cliente comentou em {phaseName}. |

#### Contratos e Pagamentos

| Tipo | Título | Body |
|------|--------|------|
| `contract_created` | Contrato criado | Contrato de {projectTitle} aguarda sua assinatura. |
| `contract_signed` | Contrato assinado | Contrato de {projectTitle} foi assinado. |
| `escrow_held` | Pagamento retido | Valor de {amount} retido em escrow para {projectTitle}. |
| `escrow_released` | Pagamento liberado | Valor de {amount} liberado para {projectTitle}. |
| `escrow_refunded` | Valor devolvido | {amount} devolvido referente a {projectTitle}. |
| `payment_transferred` | Pagamento enviado | {amount} transferido com sucesso. |
| `payment_failed` | Falha no pagamento | Pagamento de {amount} não processado. Verifique seus dados. |

#### Trabalhadores

| Tipo | Título | Body |
|------|--------|------|
| `worker_invited` | Convite recebido | Você foi convidado para um projeto. |
| `worker_assigned` | Você foi designado | {projectTitle} aguarda sua execução. |
| `worker_assigned_to_project` | Novo trabalhador | {workerName} foi adicionado a {projectTitle}. |
| `worker_removed_from_project` | Trabalhador removido | {workerName} foi removido de {projectTitle}. |
| `worker_rated` | Avaliação recebida | Você recebeu {score} estrelas em {projectTitle}. |
| `invite_redeemed` | Convite aceito | {workerName} aceitou seu convite. |

**Tarefas:**
- [x] Reescrever todos os templates PT em `notification-copy.service.ts`
- [x] Reescrever todos os templates EN (seguindo as mesmas regras)
- [x] Reescrever todos os templates ES
- [x] Reescrever todos os templates NL
- [x] Remover todas as aspas (`"`) das interpolações de variáveis nos templates

---

## M3 — Definir quais notificações o inspector recebe

### Notificações relevantes para o inspector

O inspector revisa fases e valida trabalhos. Ele precisa ser notificado quando:

| Tipo | Por quê |
|------|---------|
| `phase_evidence_uploaded` | Worker enviou atualizações — inspector precisa revisar |
| `phase_under_review` | Fase submetida formalmente para revisão |
| `phase_client_commented` | Cliente comentou — inspector deve estar ciente |
| `project_activated` | Projeto está em andamento — inspector pode ser designado |
| `project_closing` | Projeto encerrando — inspector finaliza pendências |
| `project_closed` | Projeto encerrado — informativo |
| `worker_rated` | Inspector avaliou um worker — confirmação |

### Variante no backend

No `notifications.listeners.ts` e `notifications.service.ts`, adicionar lógica para enviar notificações à variante `inspector` nos tipos acima.

**Tarefas:**
- [x] Adicionar campo `inspectorId` (ou buscar inspectors do projeto) na lógica de disparo
- [x] Enviar notificações para inspectors nos 7 tipos listados acima
- [x] Adicionar templates específicos para inspector (variante `inspector`) nos textos onde necessário

---

## M4 — Integrar FCM no ox-app-inspector

**Baseado em:** `ox-app-worker/lib/core/notifications/push_notifications_service.dart`

### Arquivos a criar/modificar

```
ox-app-inspector/
  lib/
    core/
      notifications/
        push_notifications_service.dart   ← CRIAR (baseado no worker)
    features/
      notifications/
        notifications_screen.dart         ← JÁ EXISTE (só display)
```

### Funcionalidades do push_notifications_service.dart

- Inicializar Firebase Messaging
- Registrar token FCM via `POST /users/device-tokens`
- Handler em background (`firebaseMessagingBackgroundHandler`)
- Handler em foreground (mostrar local notification)
- Handler de tap (navegar para tela relevante)
- Invalidação de cache Supabase Realtime

### Roteamento de notificações no inspector

| entityType | Destino |
|------------|---------|
| `phase` | `/reviews/{entityId}` (tela de revisão de fase) |
| `project` | `/home` (aba de projetos ativos) |
| sem entityId | `/notifications` |

### pubspec.yaml

Verificar se `firebase_messaging` e `flutter_local_notifications` já estão no `ox-app-inspector/pubspec.yaml`. Se não, adicionar.

**Tarefas:**
- [x] Verificar dependências em `ox-app-inspector/pubspec.yaml`
- [x] Criar `push_notifications_service.dart` no inspector
- [x] Registrar o serviço em `lib/app.dart` (no `initState` ou `main`)
- [x] Adicionar roteamento por entityType
- [x] Configurar `ic_stat_ox` no Android do inspector (sem largeIcon)
- [x] Configurar `AndroidManifest.xml` do inspector com permissão `POST_NOTIFICATIONS`

---

## M5 — Atualizar textos nos apps Flutter (l10n)

**Arquivos:** `lib/l10n/app_pt.arb` e equivalentes nos 3 apps

Qualquer string de l10n que mencione "evidência", "evidências", "avançou" ou "fluxo" deve ser atualizada para "atualização", "atualizações", "está em andamento".

**Tarefas:**
- [x] Buscar "evidenci" em todos os `.arb` dos 3 apps e substituir
- [x] Buscar "avançou" e "fluxo" em todos os `.arb` e substituir
- [ ] Rodar `flutter gen-l10n` em cada app após as mudanças
- [ ] Verificar strings hardcoded nas telas de notificações (não só nos `.arb`)

---

## M6 — Testes e validação

**Tarefas:**
- [ ] Testar envio de notificação manual via `POST /notifications` (admin)
- [ ] Confirmar que inspector recebe notificação ao fazer upload de atualização
- [ ] Confirmar que na barra de notificações só aparece 1 ícone (sem duplicação)
- [ ] Confirmar ausência de aspas nos textos
- [ ] Testar tap na notificação do inspector → navega para tela correta
- [ ] Testar em background e foreground nos 3 apps

---

## Ordem de implementação recomendada

```
M1 → M2 → M3 → M4 → M5 → M6
```

M1 e M2 são independentes e podem ser feitos em paralelo.  
M4 depende de M3 (para saber quais tipos disparar para o inspector).  
M5 pode ser feito junto com M2.  
M6 é sempre o último.

---

## Arquivos-chave de referência

| Arquivo | Conteúdo |
|---------|----------|
| `ox-backend/src/modules/notifications/notification-copy.service.ts` | Templates i18n de todos os 27 tipos |
| `ox-backend/src/modules/notifications/notifications.listeners.ts` | Disparo de notificações por evento |
| `ox-backend/src/modules/notifications/notifications.service.ts` | Envio FCM e persistência |
| `ox-app-worker/lib/core/notifications/push_notifications_service.dart` | Modelo para o inspector |
| `ox-app-worker/lib/features/notifications/notifications_screen.dart` | Display de notificações (worker) |
| `ox-app-inspector/lib/features/notifications/notifications_screen.dart` | Display de notificações (inspector) |
