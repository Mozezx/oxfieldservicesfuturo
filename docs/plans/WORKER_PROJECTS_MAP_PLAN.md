# Mapa de projetos do worker (Google Maps)

## Objetivo

Ao tocar em **Mapa** na home, abrir ecrã full-screen com Google Maps, marcadores (pill + título do projeto) nos endereços dos projetos do worker (`activeJobsProvider` / `JobModel.location`), com geocoding forward (Nominatim + cache + throttle).

## Alternância satélite / mapa (requisito explícito)

- O utilizador deve poder **alternar entre vista satélite e vista de mapa “normal”** (rodoviário / default Google Maps).
- **Implementação**: estado local (`bool` ou enum) que define `GoogleMap.mapType`:
  - **Satélite**: `MapType.satellite`
  - **Mapa**: `MapType.normal` (ruas e etiquetas; não usar só `hybrid` a menos que se prefira labels sobre satélite — aqui o pedido é satélite vs mapa clássico).
- **UX**: FAB circular **canto inferior direito** com ícone de camadas (`LucideIcons.layers` ou similar), igual ao padrão da referência; cada toque alterna entre os dois modos. Opcional: pequeno tooltip ou `SnackBar` discreto na primeira vez (“Satélite” / “Mapa”).
- **Persistência**: não obrigatória na primeira versão (reset ao reabrir o ecrã).

## Restante (resumo)

- Dependência `google_maps_flutter`; API key Google (Maps SDK Android/iOS).
- Rota full-screen (ex. `/worker-map`), `context.push` desde [`home_tab.dart`](../../ox-app-worker/lib/features/home/home_tab.dart).
- Geocoding de `location` texto → `LatLng`; ignorar vazios; marcadores custom com `job.title`.
- FABs: voltar (topo-esquerdo), minha localização (baixo-esquerdo), **camadas satélite/mapa** (baixo-direito). Sem “+ New Project” no app worker.

## Ficheiros principais

- [`ox-app-worker/lib/features/home/home_tab.dart`](../../ox-app-worker/lib/features/home/home_tab.dart)
- [`ox-app-worker/lib/core/router/app_router.dart`](../../ox-app-worker/lib/core/router/app_router.dart)
- Novo: `worker_projects_map_screen.dart` + helper de geocoding
- `pubspec.yaml`, `AndroidManifest.xml`, iOS `AppDelegate` / `Info.plist`

## Testes manuais

- Alternar repetidamente satélite ↔ mapa: marcadores e câmara mantêm-se; sem crash.
- Restantes itens do plano original (bounds, lista vazia, permissões).
