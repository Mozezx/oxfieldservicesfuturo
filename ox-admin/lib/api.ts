import axios from 'axios'
import { getBrowserAuthSession } from './supabase/client'

function nodeKeepAliveAgents():
  | { httpAgent: import('http').Agent; httpsAgent: import('https').Agent }
  | Record<string, never> {
  if (typeof window !== 'undefined') return {}
  try {
    // Apenas bundle servidor — evita `http` no cliente
    // eslint-disable-next-line @typescript-eslint/no-require-imports
    const http = require('http') as typeof import('http')
    // eslint-disable-next-line @typescript-eslint/no-require-imports
    const https = require('https') as typeof import('https')
    return {
      httpAgent: new http.Agent({ keepAlive: true }),
      httpsAgent: new https.Agent({ keepAlive: true }),
    }
  } catch {
    return {}
  }
}

const api = axios.create({
  baseURL: process.env.NEXT_PUBLIC_API_URL ?? 'http://localhost:3000',
  timeout: 15_000,
  ...nodeKeepAliveAgents(),
})

api.interceptors.request.use(async (config) => {
  // ngrok free: evita página HTML de aviso em chamadas XHR a partir do browser
  const base = process.env.NEXT_PUBLIC_API_URL ?? ''
  if (/ngrok/i.test(base)) {
    config.headers.set('ngrok-skip-browser-warning', 'true')
  }
  const session = await getBrowserAuthSession()
  if (session?.access_token) {
    config.headers.Authorization = `Bearer ${session.access_token}`
  }
  return config
})

export default api
