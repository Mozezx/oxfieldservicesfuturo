import { NextResponse } from 'next/server'

export const dynamic = 'force-dynamic'

/**
 * Android App Links — Digital Asset Links statement.
 * Servido em https://<host>/.well-known/assetlinks.json para que o Android
 * verifique o intent-filter `android:autoVerify="true"` no `AndroidManifest.xml`
 * do app cliente (`ox-app-client`).
 *
 * Configuração via env:
 *  - APP_ANDROID_PACKAGE        (padrão: com.oxservices.ox_app_client)
 *  - APP_ANDROID_SHA256_FINGERPRINTS — lista separada por vírgulas com os
 *    fingerprints SHA-256 dos certificados de assinatura do app
 *    (debug + release; em Play App Signing, usar o "App signing key"
 *    que aparece em Play Console → Setup → App integrity).
 *
 * Sem `APP_ANDROID_SHA256_FINGERPRINTS` definido, devolve 503 (em vez de um
 * JSON inválido), para o Android registar a falha de verificação claramente.
 */
export async function GET() {
  const packageName = (process.env.APP_ANDROID_PACKAGE ?? 'com.oxservices.ox_app_client').trim()
  const fingerprintsRaw = (process.env.APP_ANDROID_SHA256_FINGERPRINTS ?? '').trim()

  if (!fingerprintsRaw) {
    return new NextResponse(
      '[]\n',
      {
        status: 503,
        headers: {
          'Content-Type': 'application/json; charset=utf-8',
          'Cache-Control': 'no-store',
          'X-Config-Hint': 'APP_ANDROID_SHA256_FINGERPRINTS not configured',
        },
      },
    )
  }

  const fingerprints = fingerprintsRaw
    .split(',')
    .map((f) => f.trim().toUpperCase())
    .filter(Boolean)

  const body = [
    {
      relation: ['delegate_permission/common.handle_all_urls'],
      target: {
        namespace: 'android_app',
        package_name: packageName,
        sha256_cert_fingerprints: fingerprints,
      },
    },
  ]

  return new NextResponse(JSON.stringify(body, null, 2) + '\n', {
    headers: {
      'Content-Type': 'application/json; charset=utf-8',
      'Cache-Control': 'public, max-age=3600',
      'Access-Control-Allow-Origin': '*',
    },
  })
}
