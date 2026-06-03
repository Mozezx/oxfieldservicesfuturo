'use client'

import { useState } from 'react'
import { ChevronLeft, ChevronRight, Users, Wifi, WifiOff } from 'lucide-react'
import { cn } from '@/lib/utils/cn'
import type { DispatchWorker, DispatchCrew } from '@/lib/queries/useDispatch'

const WIDTH_EXPANDED = 240
const WIDTH_COLLAPSED = 56

interface WorkersSidebarProps {
  workers: DispatchWorker[]
  phasesByWorker: Record<string, unknown[]>
  selectedWorkerId: string | null
  rowHeight?: number
  /** Sticky on horizontal scroll inside shared overflow container */
  stickyScroll?: boolean
  onSelect: (id: string | null) => void
  /** Crews to render in the Teams section above workers */
  crews?: DispatchCrew[]
  /** Phase count per crew id */
  phasesByCrew?: Record<string, unknown[]>
  /** Hide worker-only chrome (availability legend) when the board shows crews only. */
  hideWorkerLegend?: boolean
}

function initials(name: string) {
  return name
    .split(' ')
    .slice(0, 2)
    .map((w) => w[0])
    .join('')
    .toUpperCase()
}

export function WorkersSidebar({
  workers,
  phasesByWorker,
  selectedWorkerId,
  rowHeight = 72,
  stickyScroll = false,
  onSelect,
  crews,
  phasesByCrew,
  hideWorkerLegend = false,
}: WorkersSidebarProps) {
  const [collapsed, setCollapsed] = useState(false)

  return (
    <aside
      className={cn(
        'shrink-0 self-start border-r border-sidebar-border bg-sidebar-bg transition-[width] duration-200 ease-in-out',
        stickyScroll && 'sticky left-0 z-10',
        collapsed ? 'w-14' : 'w-[240px]',
      )}
      style={{ width: collapsed ? WIDTH_COLLAPSED : WIDTH_EXPANDED }}
    >
      <div
        className={cn(
          'flex h-7 shrink-0 items-center border-b-2 border-border bg-surface',
          collapsed ? 'justify-center' : 'gap-0.5 px-1.5',
        )}
      >
        {collapsed ? (
          <div className="group relative flex h-full w-full items-center justify-center">
            <button
              type="button"
              title="Todos os workers"
              onClick={() => onSelect(null)}
              className={cn(
                'flex h-full w-full items-center justify-center transition-opacity group-hover:pointer-events-none group-hover:opacity-0',
                selectedWorkerId === null ? 'text-accent' : 'text-text-muted',
              )}
            >
              <Users className="h-3.5 w-3.5" aria-hidden />
            </button>
            <button
              type="button"
              aria-label="Expandir lista de workers"
              onClick={() => setCollapsed(false)}
              className="absolute inset-0 flex items-center justify-center text-text-muted opacity-0 transition-opacity hover:text-text-secondary group-hover:opacity-100"
            >
              <ChevronRight className="h-3.5 w-3.5" strokeWidth={1.5} aria-hidden />
            </button>
          </div>
        ) : (
          <>
            <button
              type="button"
              onClick={() => onSelect(null)}
              className={cn(
                'flex h-full min-w-0 flex-1 items-center gap-1.5 rounded px-1 text-left transition-colors',
                selectedWorkerId === null
                  ? 'text-accent'
                  : 'text-text-secondary hover:text-text-primary',
              )}
            >
              <span className="flex h-4 w-4 shrink-0 items-center justify-center rounded-full border border-border bg-surface text-[8px] font-bold leading-none">
                All
              </span>
              <span className="truncate text-[10px] font-medium leading-none">Todos os workers</span>
            </button>
            <button
              type="button"
              aria-expanded
              aria-label="Recolher lista de workers"
              onClick={() => setCollapsed(true)}
              className="flex h-5 w-5 shrink-0 items-center justify-center rounded text-text-muted transition-colors hover:bg-surface-hover hover:text-text-secondary"
            >
              <ChevronLeft className="h-3 w-3" strokeWidth={1.5} aria-hidden />
            </button>
          </>
        )}
      </div>

      <div className="bg-surface">
        {workers.length === 0 && (!crews || crews.length === 0) && !collapsed && (
          <div className="px-3 py-8 text-center text-xs italic text-text-disabled">
            Nenhum worker encontrado
          </div>
        )}

        {workers.map((worker, rowIndex) => {
          const phaseCount = phasesByWorker[worker.id]?.length ?? 0
          const isSelected = selectedWorkerId === worker.id

          return (
            <button
              key={worker.id}
              type="button"
              title={collapsed ? worker.user.name : undefined}
              onClick={() => onSelect(isSelected ? null : worker.id)}
              className={cn(
                'relative flex w-full items-center border-b border-border transition-colors',
                collapsed ? 'justify-center' : 'gap-3 px-3 text-left',
                rowIndex % 2 === 1 && 'bg-surface-hover/35',
                isSelected ? 'bg-accent/10' : 'hover:bg-surface-hover',
              )}
              style={{ height: rowHeight }}
            >
              <div className="relative shrink-0">
                {worker.user.avatarUrl ? (
                  <img
                    src={worker.user.avatarUrl}
                    alt=""
                    className={cn('rounded-full object-cover', collapsed ? 'h-8 w-8' : 'h-7 w-7')}
                  />
                ) : (
                  <div
                    className={cn(
                      'flex items-center justify-center rounded-full bg-accent/20 font-bold text-accent',
                      collapsed ? 'h-8 w-8 text-[10px]' : 'h-7 w-7 text-[10px]',
                    )}
                  >
                    {initials(worker.user.name)}
                  </div>
                )}
                <span
                  className={cn(
                    'absolute -bottom-0.5 -right-0.5 rounded-full border-2 border-surface',
                    collapsed ? 'h-2 w-2' : 'h-2.5 w-2.5',
                    worker.available ? 'bg-success' : 'bg-text-disabled',
                  )}
                />
                {collapsed && phaseCount > 0 && (
                  <span className="absolute -right-1 -top-1 flex h-3.5 min-w-[14px] items-center justify-center rounded-full bg-accent px-0.5 text-[8px] font-bold text-white">
                    {phaseCount > 9 ? '9+' : phaseCount}
                  </span>
                )}
              </div>

              {!collapsed && (
                <>
                  <div className="min-w-0 flex-1">
                    <p
                      className={cn(
                        'truncate text-xs font-medium',
                        isSelected ? 'text-accent' : 'text-text-primary',
                      )}
                    >
                      {worker.user.name}
                    </p>
                    {worker.skills.length > 0 && (
                      <p className="truncate text-[10px] text-text-muted">
                        {worker.skills.slice(0, 2).join(', ')}
                        {worker.skills.length > 2 ? ` +${worker.skills.length - 2}` : ''}
                      </p>
                    )}
                  </div>
                  {phaseCount > 0 && (
                    <span className="flex h-[18px] min-w-[18px] shrink-0 items-center justify-center rounded-full bg-accent/20 text-[10px] font-semibold text-accent">
                      {phaseCount}
                    </span>
                  )}
                </>
              )}
            </button>
          )
        })}

        {/* Crew rows — rendered after workers to match timeline grid order */}
        {crews && crews.map((crew, rowIndex) => {
          const phaseCount = phasesByCrew?.[crew.id]?.length ?? 0
          return (
            <div
              key={crew.id}
              className={cn(
                'relative flex w-full items-center border-b border-border bg-accent/5 transition-colors',
                collapsed ? 'justify-center' : 'gap-3 px-3',
                rowIndex % 2 === 1 && 'bg-accent/10',
              )}
              style={{ height: rowHeight }}
              title={collapsed ? crew.name : undefined}
            >
              <div className="relative shrink-0">
                <div
                  className={cn(
                    'flex items-center justify-center rounded-full bg-accent/20 font-bold text-accent',
                    collapsed ? 'h-8 w-8 text-[10px]' : 'h-7 w-7 text-[10px]',
                  )}
                >
                  {crew.name.slice(0, 2).toUpperCase()}
                </div>
                {collapsed && phaseCount > 0 && (
                  <span className="absolute -right-1 -top-1 flex h-3.5 min-w-[14px] items-center justify-center rounded-full bg-accent px-0.5 text-[8px] font-bold text-white">
                    {phaseCount > 9 ? '9+' : phaseCount}
                  </span>
                )}
              </div>

              {!collapsed && (
                <>
                  <div className="min-w-0 flex-1">
                    <p className="truncate text-xs font-semibold text-accent">{crew.name}</p>
                    <p className="truncate text-[10px] text-text-muted">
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
        })}

        {!hideWorkerLegend && (
          <div
            className={cn(
              'border-t border-border bg-surface',
              collapsed ? 'flex flex-col items-center gap-2 py-2' : 'space-y-1 p-3',
            )}
          >
            <div title={collapsed ? 'Disponível' : undefined} className="flex items-center gap-2">
              <Wifi className="h-3 w-3 text-success" />
              <span className={cn('text-[10px] text-text-muted', collapsed && 'sr-only')}>Disponível</span>
            </div>
            <div title={collapsed ? 'Indisponível' : undefined} className="flex items-center gap-2">
              <WifiOff className="h-3 w-3 text-text-disabled" />
              <span className={cn('text-[10px] text-text-muted', collapsed && 'sr-only')}>Indisponível</span>
            </div>
          </div>
        )}
      </div>
    </aside>
  )
}
