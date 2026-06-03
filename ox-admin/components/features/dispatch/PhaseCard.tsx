'use client'

import { useDraggable } from '@dnd-kit/core'
import { CSS } from '@dnd-kit/utilities'
import { MapPin, Clock, AlertTriangle, CheckCircle2, Loader2, Eye, Crown } from 'lucide-react'
import type { DispatchPhase, DispatchPhaseMember } from '@/lib/queries/useDispatch'
import { format, parseISO } from 'date-fns'
import { cn } from '@/lib/utils/cn'

export type PhaseCardVariant = 'board' | 'timeline'

interface PhaseCardProps {
  phase: DispatchPhase
  variant?: PhaseCardVariant
  /** Timeline row height for vertical sizing */
  rowHeight?: number
  /** Unscheduled phase shown as a grid placeholder block */
  unscheduled?: boolean
  /** For timeline positioning — computed by parent WorkerRow */
  style?: React.CSSProperties
  isDragging?: boolean
  isOverlay?: boolean
  /** Called when user starts dragging the right-edge resize handle (timeline variant only) */
  onResizeStart?: (phase: DispatchPhase, e: React.PointerEvent) => void
  /** Opens the phase detail/edit modal. Fired only on a genuine click (not a drag). */
  onClick?: (phase: DispatchPhase) => void
}

const STATUS_CONFIG = {
  pending: {
    label: 'Pendente',
    border: 'border-l-amber-400',
    badge: 'bg-amber-400/15 text-amber-400',
    icon: Clock,
  },
  in_progress: {
    label: 'Em andamento',
    border: 'border-l-sky-400',
    badge: 'bg-sky-400/15 text-sky-400',
    icon: Loader2,
  },
  under_review: {
    label: 'Em revisão',
    border: 'border-l-indigo-400',
    badge: 'bg-indigo-400/15 text-indigo-400',
    icon: Eye,
  },
  completed: {
    label: 'Concluída',
    border: 'border-l-emerald-400',
    badge: 'bg-emerald-400/15 text-emerald-400',
    icon: CheckCircle2,
  },
} as const

function shortProjectId(id: string) {
  return id.replace(/-/g, '').slice(0, 6).toUpperCase()
}

function formatTime(iso: string | null) {
  if (!iso) return null
  try {
    return format(parseISO(iso), 'HH:mm')
  } catch {
    return null
  }
}

/** Stacked member avatars with crown on the lead */
function MemberAvatarStack({ members, max = 3 }: { members: DispatchPhaseMember[]; max?: number }) {
  const visible = members.slice(0, max)
  const overflow = members.length - max

  function initials(name: string) {
    return name.split(' ').slice(0, 2).map((w) => w[0]).join('').toUpperCase()
  }

  return (
    <div className="flex items-center -space-x-1">
      {visible.map((m) => (
        <div key={m.workerId} title={`${m.name}${m.role === 'lead' ? ' (Líder)' : ''}`} className="relative shrink-0">
          <div className="h-4 w-4 rounded-full ring-1 ring-surface overflow-hidden">
            {m.avatarUrl ? (
              <img src={m.avatarUrl} alt={m.name} className="w-full h-full object-cover rounded-full" />
            ) : (
              <div className="flex items-center justify-center w-full h-full bg-accent/20 text-[6px] font-bold text-accent rounded-full">
                {initials(m.name)}
              </div>
            )}
          </div>
          {m.role === 'lead' && (
            <Crown className="absolute -top-1 -right-0.5 h-2 w-2 text-amber-400 drop-shadow-sm" />
          )}
        </div>
      ))}
      {overflow > 0 && (
        <div className="flex h-4 w-4 shrink-0 items-center justify-center rounded-full bg-surface-hover ring-1 ring-surface text-[6px] font-semibold text-text-muted">
          +{overflow}
        </div>
      )}
    </div>
  )
}

export function PhaseCard({
  phase,
  variant = 'board',
  rowHeight = 72,
  unscheduled = false,
  style,
  isOverlay,
  onResizeStart,
  onClick,
}: PhaseCardProps) {
  const { attributes, listeners, setNodeRef, transform, isDragging } = useDraggable({
    id: phase.id,
    data: { phase, type: 'phase' },
    // Record phases and completed phases are not draggable
    disabled: phase.status === 'completed' || phase.record === true,
  })

  const cfg = STATUS_CONFIG[phase.status] ?? STATUS_CONFIG.pending
  const StatusIcon = cfg.icon

  const dragStyle: React.CSSProperties = {
    transform: CSS.Translate.toString(transform),
    opacity: isDragging ? 0.4 : 1,
    ...style,
  }

  const startTime = formatTime(phase.scheduledStartAt)
  const endTime = formatTime(phase.scheduledEndAt)

  if (variant === 'timeline') {
    const cfgUnscheduled = unscheduled
      ? {
          label: 'Sem horário',
          border: 'border-l-warning',
          badge: 'bg-warning/20 text-warning',
          icon: Clock,
        }
      : null
    const timelineCfg = cfgUnscheduled ?? cfg
    const TimelineIcon = timelineCfg.icon

    return (
      <div
        ref={setNodeRef}
        style={{
          ...dragStyle,
          ...(isOverlay
            ? { position: 'relative', width: style?.width ?? '25%', height: rowHeight }
            : { top: 0, height: rowHeight, boxSizing: 'border-box' }),
          ...style,
        }}
        {...listeners}
        {...attributes}
        onClick={onClick && !isOverlay ? () => onClick(phase) : undefined}
        className={cn(
          'box-border select-none overflow-hidden border-y border-r border-border bg-surface',
          'border-l-[4px] transition-shadow group hover:z-10',
          onClick && 'hover:ring-1 hover:ring-accent/40',
          !isOverlay && 'absolute z-[1]',
          timelineCfg.border,
          unscheduled && 'border-dashed bg-warning/5',
          (isDragging || isOverlay) && 'z-20 shadow-lg ring-2 ring-accent/30',
          phase.status === 'completed' && 'cursor-default opacity-60',
          phase.record ? 'cursor-default border-dashed opacity-50' : 'cursor-grab',
        )}
      >
        <div className="flex h-full flex-col justify-center gap-0.5 overflow-hidden px-1.5 py-1">
          <div className="flex items-center justify-between gap-0.5">
            <span
              className={cn(
                'inline-flex max-w-full shrink items-center gap-0.5 truncate rounded px-1 py-px text-[8px] font-semibold leading-none',
                timelineCfg.badge,
              )}
            >
              <TimelineIcon className="h-2 w-2 shrink-0" />
              <span className="truncate">{timelineCfg.label}</span>
            </span>
            {/* record badge */}
            {phase.record && (
              <span className="shrink-0 rounded bg-text-disabled/20 px-1 py-px text-[7px] font-semibold uppercase tracking-wide text-text-disabled">
                Reg.
              </span>
            )}
            {startTime && !unscheduled && !phase.record && (
              <span className="shrink-0 font-mono text-[8px] font-medium leading-none text-text-secondary">
                {startTime}
                {endTime ? `-${endTime}` : ''}
              </span>
            )}
          </div>
          <p className="truncate text-[10px] font-semibold leading-tight text-text-primary">
            F{phase.order} - {phase.name}
          </p>
          {/* team member avatars — only in crew lane (crewId set) */}
          {phase.crewId && phase.members && phase.members.length > 0 && (
            <div className="mt-0.5">
              <MemberAvatarStack members={phase.members} max={3} />
            </div>
          )}
          {!phase.crewId && (
            <p className="truncate text-[9px] leading-tight text-text-secondary">{phase.project.title}</p>
          )}
        </div>

        {onResizeStart && !unscheduled && phase.status !== 'completed' && !phase.record && (
          <div
            className="absolute bottom-0 right-0 top-0 z-10 w-2 cursor-col-resize opacity-0 transition-opacity group-hover:opacity-100"
            style={{ background: 'linear-gradient(to right, transparent, rgba(255,255,255,0.35))' }}
            onPointerDown={(e) => {
              e.stopPropagation()
              e.preventDefault()
              onResizeStart(phase, e)
            }}
          />
        )}
      </div>
    )
  }

  return (
    <div
      ref={setNodeRef}
      style={dragStyle}
      {...listeners}
      {...attributes}
      onClick={onClick && !isOverlay ? () => onClick(phase) : undefined}
      className={cn(
        'rounded-md border-l-[3px] border border-border bg-surface p-3 select-none group transition-all',
        onClick ? 'hover:ring-1 hover:ring-accent/40' : '',
        cfg.border,
        isDragging || isOverlay ? 'shadow-xl ring-1 ring-accent/40 opacity-90' : 'hover:border-border/80 hover:shadow-md',
        phase.status === 'completed' ? 'opacity-60 cursor-default' : '',
        phase.record ? 'cursor-default border-dashed opacity-50' : 'cursor-grab',
      )}
    >
      <div className="flex items-start justify-between gap-2 mb-1.5">
        <span className="text-[10px] font-mono text-text-muted">
          #{shortProjectId(phase.projectId)} · Fase {phase.order}
        </span>
        <div className="flex items-center gap-1">
          {phase.record && (
            <span className="rounded bg-text-disabled/20 px-1.5 py-0.5 text-[9px] font-semibold uppercase tracking-wide text-text-disabled">
              Registro
            </span>
          )}
          <span className={`inline-flex items-center gap-1 text-[10px] font-medium px-1.5 py-0.5 rounded-full ${cfg.badge}`}>
            <StatusIcon className="w-3 h-3" />
            {cfg.label}
          </span>
        </div>
      </div>

      <p className="text-sm font-semibold text-text-primary leading-snug line-clamp-1 mb-1">
        {phase.name}
      </p>
      <p className="text-xs text-text-secondary line-clamp-1 mb-2">
        {phase.project.title}
      </p>

      {/* Team member avatars — only in crew lane (crewId set) */}
      {phase.crewId && phase.members && phase.members.length > 0 && (
        <div className="mb-2">
          <MemberAvatarStack members={phase.members} max={3} />
        </div>
      )}

      <div className="flex items-center gap-3 text-xs text-text-secondary">
        {phase.project.location && (
          <span className="flex items-center gap-1 min-w-0">
            <MapPin className="w-3 h-3 shrink-0 text-text-disabled" />
            <span className="truncate">{phase.project.location}</span>
          </span>
        )}
        {phase.project.deadline && (
          <span className="flex items-center gap-1 shrink-0 ml-auto">
            <AlertTriangle className="w-3 h-3 text-text-disabled" />
            {format(parseISO(phase.project.deadline), 'dd/MM')}
          </span>
        )}
      </div>

      {(startTime || endTime) && (
        <div className="mt-2 pt-2 border-t border-border flex items-center gap-1 text-[11px] text-text-secondary">
          <Clock className="w-3 h-3 text-text-disabled" />
          {startTime}{endTime ? ` - ${endTime}` : ''}
        </div>
      )}
    </div>
  )
}
