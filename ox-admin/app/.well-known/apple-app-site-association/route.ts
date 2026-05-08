import { NextResponse } from 'next/server'

export const dynamic = 'force-dynamic'

/**
 * iOS Universal Links — Apple App Site Association.
 * Servido em https://<host>/.well-known/apple-app-site-association
 * (sem extensão e com Content-Type `application/json`, conforme exigido pelo
 * `swcd` da Apple). Habilita os intent-filters HTTPS do `ox-app-client` para
 * `app.oxfieldservices.com/p/*` e `/project/*`.
 *
 * Configuração via env:
 *  - APP_IOS_TEAM_ID    — Team ID Apple (10 chars, ex.: ABCDE12345)
 *  - APP_IOS_BUNDLE_ID  — bundle id (padrão: com.oxservices.oxAppClient)
 *
 * Sem `APP_IOS_TEAM_ID` definido, devolve 503 (Apple não consegue assinar a
 * associação e prefere uma resposta clara a um JSON inválido).
 */
export async function GET() {
  const teamId = (process.env.APP_IOS_TEAM_ID ?? '').trim()
  const bundleId = (process.env.APP_IOS_BUNDLE_ID ?? 'com.oxservices.oxAppClient').trim()

  if (!teamId) {
    return new NextResponse(
      '{}\n',
      {
        status: 503,
        headers: {
          'Content-Type': 'application/json; charset=utf-8',
          'Cache-Control': 'no-store',
          'X-Config-Hint': 'APP_IOS_TEAM_ID not configured',
        },
      },
    )
  }

  const appID = `${teamId}.${bundleId}`

  const body = {
    applinks: {
      apps: [],
      details: [
        {
          appID,
          appIDs: [appID],
          paths: ['/p/*', '/project/*'],
          components: [
            { '/': '/p/*', comment: 'Public client portal (short link)' },
            { '/': '/project/*', comment: 'Public client portal (legacy)' },
          ],
        },
      ],
    },
  }

  return new NextResponse(JSON.stringify(body, null, 2) + '\n', {
    headers: {
      // Apple swcd exige application/json (sem charset extra é mais seguro)
      'Content-Type': 'application/json',
      'Cache-Control': 'public, max-age=3600',
      'Access-Control-Allow-Origin': '*',
    },
  })
}
