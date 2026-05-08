import axios from 'axios'
import { getBrowserAuthSession } from './supabase/client'

const api = axios.create({
  baseURL: process.env.NEXT_PUBLIC_API_URL ?? 'http://localhost:3000',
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
