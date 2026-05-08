# OX Field Services 🏗️

Ecossistema completo para serviços de campo com escrow, matching de trabalhadores e gestão de projetos.

## Estrutura do Monorepo

```
ox-field-services/
  ├── ox-backend/        # NestJS API (REST + Swagger)
  ├── ox-admin/          # React Admin Panel (Next.js)
  ├── ox-app-client/     # Flutter App — Cliente
  ├── ox-app-worker/     # Flutter App — Trabalhador
  ├── docs/plans/        # Roadmaps e planos (Markdown)
  ├── docs/diagrams/     # Diagramas HTML
  ├── docs/assets/       # Imagens de documentação
  ├── dev/ngrok/         # Scripts e configs ngrok (túneis, APK de teste)
  └── deploy/            # nginx (VPS) + env.compose.example para Docker Compose
```

## Tecnologias

| Camada | Stack |
|--------|-------|
| **Backend** | NestJS, Prisma, PostgreSQL (Supabase), Redis, Stripe |
| **Admin Web** | Next.js, React Query, TailwindCSS |
| **App Cliente** | Flutter, Riverpod, GoRouter |
| **App Worker** | Flutter, Riverpod, GoRouter |
| **Infra** | Railway, Vercel, GitHub Actions |

## Fases do Projeto

Consulte o arquivo [`docs/plans/ox-passo-a-passo.md`](./docs/plans/ox-passo-a-passo.md) para o roadmap completo.

Scripts de túnel ngrok e build de APK para testes: pasta [`dev/ngrok/`](./dev/ngrok/).

## Mapa de Workers (Admin)

Para ativar a aba `Map` no painel admin com Google Maps, configure:

- `NEXT_PUBLIC_GOOGLE_MAPS_API_KEY` em `ox-admin/.env`
- Endpoint backend ativo (`/workers/locations`) para fornecer a última localização dos workers
