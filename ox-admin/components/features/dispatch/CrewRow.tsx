'use client'

import { useDroppable } from '@dnd-kit/core'
import { cn } from '@/lib/utils/cn'
import {
  calcTimelineLayout,
  DEFAULT_SNAP_MINUTES,
  HOUR_WIDTH_PCT,
} from '@/lib/dispatch/timeline-math'
import type { DispatchPhase, DispatchCrew } from '@/lib/queries/useDispatch'
import { PhaseCard } from './PhaseCard'
import { TimelineGridLines } from './WorkerRow'
import { useTimelineResize } from './useTimelineResize'

interface CrewRowProps {
  crew: DispatchCrew
  phases: DispatchPhase[]
  view: 'day' | 'week' | 'month'
  rangeStart?: string
  rowHeight?: number
  snapMinutes?: number
  /** Opens the shared phase detail/edit modal (parity with the worker lane). */
  onPhaseClick?: (phase: DispatchPhase) => void
  /** Commits a new `scheduledEndAt` after the user drags the right-edge resize handle. */
  onRescheduleEnd?: (phase: DispatchPhase, newEndAt: string) => void
}

function CrewMemberAvatars({
  members,
  size = 'sm',
}: {
  members: { workerId: string; name: string; avatarUrl?: string | null }[]
  size?: 'sm' | 'xs'
}) {
  const max = 4
  const visible = members.slice(0, max)
  const overflow = members.length - max

  const dim = size === 'sm' ? 'h-5 w-5' : 'h-4 w-4'
  const textSize = size === 'sm' ? 'text-[8px]' : 'text-[7px]'

  function initials(name: string) {
    return name
      .split(' ')
      .slice(0, 2)
      .map((w) => w[0])
      .join('')
      .toUpperCase()
  }

  return (
    <div className="flex items-center -space-x-1">
      {visible.map((m) => (
        <div
          key={m.workerId}
          title={m.name}
          className={cn(
            'shrink-0 rounded-full ring-2 ring-sidebar-bg',
            dim,
          )}
        >
          {m.avatarUrl ? (
            <img
              src={m.avatarUrl}
              alt={m.name}
              className={cn('rounded-full object-cover w-full h-full')}
            />
          ) : (
            <div
              className={cn(
                'flex items-center justify-center rounded-full bg-accent/20 font-bold text-accent w-full h-full',
                textSize,
              )}
            >
              {initials(m.name)}
            </div>
          )}
        </div>
      ))}
      {overflow > 0 && (
        <div
          className={cn(
            'flex shrink-0 items-center justify-center rounded-full bg-surface-hover ring-2 ring-sidebar-bg font-semibold text-text-muted',
            dim,
            textSize,
          )}
        >
          +{overflow}
        </div>
      )}
    </div>
  )
}

export function CrewRow({
  crew,
  phases,
  view,
  rangeStart = '',
  rowHeight = 72,
  snapMinutes = DEFAULT_SNAP_MINUTES,
  onPhaseClick,
  onRescheduleEnd,
}: CrewRowProps) {
  const { setNodeRef, isOver } = useDroppable({
    id: `crew-${crew.id}`,
    data: { crewId: crew.id, type: 'crew-row' },
  })

  if (view === 'day') {
    return (
      <CrewTimelineRow
        crew={crew}
        phases={phases}
        rowHeight={rowHeight}
        snapMinutes={snapMinutes}
        rangeStart={rangeStart}
        droppableRef={setNodeRef}
        isOver={isOver}
        onPhaseClick={onPhaseClick}
        onRescheduleEnd={onRescheduleEnd}
      />
    )
  }

  // Board view
  return (
    <div
      ref={setNodeRef}
      style={{ minHeight: rowHeight }}
      className={cn(
        'flex min-h-[48px] flex-1 flex-col gap-2 rounded-lg border p-2 transition-colors',
        isOver ? 'border-accent/50 bg-accent/5' : 'border-transparent bg-transparent hover:bg-surface-hover/30',
      )}
    >
      {phases.length === 0 ? (
        <div className="flex min-h-[48px] flex-1 items-center justify-center">
          <span className="text-xs italic text-text-disabled">
            {isOver ? 'Soltar aqui' : 'Sem fases'}
          </span>
        </div>
      ) : (
        phases.map((phase) => (
          <PhaseCard key={phase.id} phase={phase} variant="board" onClick={onPhaseClick} />
        ))
      )}
    </div>
  )
}

interface CrewTimelineRowProps {
  crew: DispatchCrew
  phases: DispatchPhase[]
  rowHeight: number
  snapMinutes: number
  rangeStart: string
  droppableRef: (node: HTMLElement | null) => void
  isOver: boolean
  onPhaseClick?: (phase: DispatchPhase) => void
  onRescheduleEnd?: (phase: DispatchPhase, newEndAt: string) => void
}

function CrewTimelineRow({
  crew,
  phases,
  rowHeight,
  snapMinutes,
  rangeStart,
  droppableRef,
  isOver,
  onPhaseClick,
  onRescheduleEnd,
}: CrewTimelineRowProps) {
  const { rowRef, resizing, handleResizeStart } = useTimelineResize({
    snapMinutes,
    rangeStart,
    onRescheduleEnd,
  })

  const scheduled = phases.filter((p) => p.scheduledStartAt)
  const unscheduled = phases.filter((p) => !p.scheduledStartAt && !p.record)

  return (
    <div
      id={`timeline-row-crew-${crew.id}`}
      ref={(node) => {
        rowRef.current = node
        droppableRef(node)
      }}
      style={{ height: rowHeight, cursor: resizing ? 'col-resize' : undefined }}
      className={cn(
        'relative w-full flex-1 border-b border-border transition-colors',
        isOver ? 'bg-accent/8 ring-inset ring-1 ring-accent/30' : 'hover:bg-accent/3',
      )}
    >
      <TimelineGridLines snapMinutes={snapMinutes} />

      {isOver && (
        <div className="pointer-events-none absolute inset-0 flex items-center justify-center gap-1.5">
          <span className="rounded-full bg-accent/20 px-3 py-1 text-xs font-semibold text-accent ring-1 ring-accent/30">
            Atribuir a {crew.name}
          </span>
        </div>
      )}

      {unscheduled.map((p, index) => (
        <PhaseCard
          key={p.id}
          phase={p}
          variant="timeline"
          rowHeight={rowHeight}
          unscheduled
          onClick={onPhaseClick}
          style={{
            left: `${Math.min(index * HOUR_WIDTH_PCT, 100 - HOUR_WIDTH_PCT)}%`,
            width: `${HOUR_WIDTH_PCT}%`,
          }}
        />
      ))}

      {scheduled.map((phase) => {
        const layout = calcTimelineLayout(phase.scheduledStartAt!, phase.scheduledEndAt)
        if (!layout) return null
        const isResizing = resizing?.phase.id === phase.id
        return (
          <PhaseCard
            key={phase.id}
            phase={phase}
            variant="timeline"
            rowHeight={rowHeight}
            style={{
              left: `${layout.leftPct}%`,
              width: isResizing ? `${resizing!.previewWidthPct}%` : `${layout.widthPct}%`,
              transition: isResizing ? 'none' : undefined,
              zIndex: isResizing ? 20 : undefined,
            }}
            onClick={onPhaseClick}
            onResizeStart={onRescheduleEnd ? handleResizeStart : undefined}
          />
        )
      })}
    </div>
  )
}

/** Sidebar label for a crew row — mirrors WorkersSidebar row style */
export function CrewSidebarRow({
  crew,
  phaseCount,
  rowHeight,
  collapsed,
}: {
  crew: DispatchCrew
  phaseCount: number
  rowHeight: number
  collapsed: boolean
}) {
  return (
    <div
      className={cn(
        'relative flex w-full items-center border-b border-border bg-accent/5 transition-colors',
        collapsed ? 'justify-center' : 'gap-3 px-3 text-left',
      )}
      style={{ height: rowHeight }}
      title={collapsed ? crew.name : undefined}
    >
      {/* Crew icon / avatar stack */}
      <div className="shrink-0">
        {collapsed ? (
          <div className="h-8 w-8 flex items-center justify-center rounded-full bg-accent/20">
            <span className="text-[9px] font-bold text-accent">
              {crew.name.slice(0, 2).toUpperCase()}
            </span>
          </div>
        ) : (
          <CrewMemberAvatars members={crew.members} size="sm" />
        )}
      </div>

      {!collapsed && (
        <>
          <div className="min-w-0 flex-1">
            <p className="truncate text-xs font-semibold text-accent">{crew.name}</p>
            <p className="text-[10px] text-text-muted">
              {crew.members.length} membro{crew.members.length !== 1 ? 's' : ''}
            </p>
          </div>
          {phaseCount > 0 && (
            <span className="flex h-[18px] min-w-[18px] shrink-0 items-center justify-center rounded-full bg-accent/20 text-[10px] font-semibold text-accent">
              {phaseCount}
            </span>
          )}
        </>
      )}
    </div>
  )
}
