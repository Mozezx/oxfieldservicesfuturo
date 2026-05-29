'use client'

import { useCallback, useState } from 'react'
import { useQuery, useQueryClient } from '@tanstack/react-query'
import api from '../api'

/** Mensagem no formato OpenAI Chat — tratada como opaca pelo cliente (reenviada tal como recebida). */
export interface AgentRawMessage {
  role: 'system' | 'user' | 'assistant' | 'tool'
  content?: string | null
  tool_calls?: Array<{
    id: string
    type?: string
    function?: { name: string; arguments: string }
  }>
  tool_call_id?: string
}

export interface AgentPendingAction {
  toolCallId: string
  tool: string
  args: Record<string, unknown>
  summary: string
}

export interface AgentThreadSummary {
  id: string
  title: string
  createdAt: string
  updatedAt: string
}

type AgentResponse = {
  status: 'completed' | 'awaiting_confirmation'
  reply?: string
  pendingAction?: AgentPendingAction
  messages: AgentRawMessage[]
  threadId: string
  title: string
}

/** Item já pronto para render no chat (deriva-se do array opaco). */
export interface AgentViewMessage {
  id: string
  role: 'user' | 'assistant'
  text: string
  /** Nome da ferramenta em curso, quando a mensagem do assistant é só um tool_call. */
  toolName?: string
}

function toView(messages: AgentRawMessage[]): AgentViewMessage[] {
  const out: AgentViewMessage[] = []
  messages.forEach((m, i) => {
    if (m.role === 'user' && m.content) {
      out.push({ id: `u-${i}`, role: 'user', text: m.content })
    } else if (m.role === 'assistant') {
      const text = (m.content ?? '').trim()
      if (text) {
        out.push({ id: `a-${i}`, role: 'assistant', text })
      } else if (m.tool_calls?.length) {
        const names = m.tool_calls
          .map((c) => c.function?.name)
          .filter(Boolean)
          .join(', ')
        out.push({ id: `t-${i}`, role: 'assistant', text: '', toolName: names })
      }
    }
  })
  return out
}

const THREADS_KEY = ['agentThreads']

export function useAgent() {
  const queryClient = useQueryClient()
  const [convo, setConvo] = useState<AgentRawMessage[]>([])
  const [threadId, setThreadId] = useState<string | null>(null)
  const [pending, setPending] = useState<AgentPendingAction | null>(null)
  const [loading, setLoading] = useState(false)
  const [error, setError] = useState<string | null>(null)

  const threadsQuery = useQuery<AgentThreadSummary[]>({
    queryKey: THREADS_KEY,
    queryFn: async () => {
      const { data } = await api.get<AgentThreadSummary[]>('/admin/agent/threads')
      return data
    },
  })

  const apply = useCallback(
    (res: AgentResponse) => {
      setConvo(res.messages)
      setThreadId(res.threadId)
      if (res.status === 'awaiting_confirmation' && res.pendingAction) {
        setPending(res.pendingAction)
      } else {
        setPending(null)
        // Uma escrita pode ter criado/alterado dados — revalida caches relevantes.
        queryClient.invalidateQueries({ queryKey: ['projects'] })
        queryClient.invalidateQueries({ queryKey: ['clients'] })
      }
      // Atualiza a lista de conversas (título/ordem podem ter mudado).
      queryClient.invalidateQueries({ queryKey: THREADS_KEY })
    },
    [queryClient],
  )

  const post = useCallback(
    async (body: {
      threadId?: string | null
      messages: AgentRawMessage[]
      confirm?: { toolCallId: string }
    }) => {
      setLoading(true)
      setError(null)
      try {
        const { data } = await api.post<AgentResponse>('/admin/agent/chat', {
          ...body,
          threadId: body.threadId ?? undefined,
        })
        apply(data)
      } catch (e: any) {
        const msg =
          e?.response?.data?.message ?? e?.message ?? 'Falha ao contactar o assistente.'
        setError(Array.isArray(msg) ? msg.join(', ') : String(msg))
      } finally {
        setLoading(false)
      }
    },
    [apply],
  )

  const send = useCallback(
    (text: string) => {
      const trimmed = text.trim()
      if (!trimmed || loading) return
      const next: AgentRawMessage[] = [...convo, { role: 'user', content: trimmed }]
      setConvo(next) // otimista
      void post({ threadId, messages: next })
    },
    [convo, loading, post, threadId],
  )

  const confirm = useCallback(() => {
    if (!pending || loading) return
    void post({ threadId, messages: convo, confirm: { toolCallId: pending.toolCallId } })
  }, [convo, loading, pending, post, threadId])

  const cancel = useCallback(() => {
    if (!pending) return
    // Remove o tool_call órfão para que o próximo turno fique consistente.
    setConvo((prev) =>
      prev.filter(
        (m) =>
          !(
            m.role === 'assistant' &&
            m.tool_calls?.some((c) => c.id === pending.toolCallId)
          ),
      ),
    )
    setPending(null)
  }, [pending])

  /** Começa uma conversa nova (em branco). A persistência cria a thread no 1.º envio. */
  const newThread = useCallback(() => {
    setConvo([])
    setThreadId(null)
    setPending(null)
    setError(null)
  }, [])

  /** Carrega uma conversa anterior do backend. */
  const openThread = useCallback(async (id: string) => {
    setLoading(true)
    setError(null)
    try {
      const { data } = await api.get<{ id: string; messages: AgentRawMessage[] }>(
        `/admin/agent/threads/${id}`,
      )
      setConvo(data.messages ?? [])
      setThreadId(data.id)
      setPending(null)
    } catch (e: any) {
      setError(e?.response?.data?.message ?? 'Falha ao abrir a conversa.')
    } finally {
      setLoading(false)
    }
  }, [])

  const deleteThread = useCallback(
    async (id: string) => {
      try {
        await api.delete(`/admin/agent/threads/${id}`)
        queryClient.invalidateQueries({ queryKey: THREADS_KEY })
        if (id === threadId) newThread()
      } catch (e: any) {
        setError(e?.response?.data?.message ?? 'Falha ao apagar a conversa.')
      }
    },
    [newThread, queryClient, threadId],
  )

  return {
    messages: toView(convo),
    pending,
    loading,
    error,
    threadId,
    threads: threadsQuery.data ?? [],
    threadsLoading: threadsQuery.isLoading,
    send,
    confirm,
    cancel,
    newThread,
    openThread,
    deleteThread,
    hasConversation: convo.length > 0,
  }
}
