'use client'

import { useDroppable, useDraggable } from '@dnd-kit/core'
import { CSS } from '@dnd-kit/utilities'
import { Inbox, ChevronDown, ChevronUp, Filter, FolderX, MapPin, AlertTriangle } from 'lucide-react'
import { useCallback, useEffect, useMemo, useRef, useState } from 'react'
import { format, parseISO } from 'date-fns'
import { cn } from '@/lib/utils/cn'
import type { DispatchPhase, DispatchProjectWithoutPhases } from '@/lib/queries/useDispatch'
import { PhaseCard } from './PhaseCard'

const TRAY_HEIGHT_KEY = 'ox-admin-tray-height'
const TRAY_MIN_H = 90
const TRAY_MAX_H = 480
const TRAY_DEFAULT_H = 200

function useTrayHeight() {
  const [height, setHeight] = useState<number>(() => {
    try {
      const stored = localStorage.getItem(TRAY_HEIGHT_KEY)
      if (stored) {
        const n = Number(stored)
        if (n >= TRAY_MIN_H && n <= TRAY_MAX_H) return n
      }
    } catch { /* ignore */ }
    return TRAY_DEFAULT_H
  })

  const persist = useCallback((h: number) => {
    setHeight(h)
    try { localStorage.setItem(TRAY_HEIGHT_KEY, String(h)) } catch { /* ignore */ }
  }, [])

  return [height, persist] as const
}

/** Mesmo formato curto de id usado no PhaseCard (board) para manter consistência. */
function shortProjectId(id: string) {
  return id.replace(/-/g, '').slice(0, 6).toUpperCase()
}

interface UnassignedPhasesPanelProps {
  phases: DispatchPhase[]
  projectsWithoutPhases: DispatchProjectWithoutPhases[]
  onPhaseClick?: (phase: DispatchPhase) => void
  onPhaselessProjectClick?: (project: DispatchProjectWithoutPhases) => void
}

type Tray = 'phases' | 'phaseless'

export function UnassignedPhasesPanel({
  phases,
  projectsWithoutPhases,
  onPhaseClick,
  onPhaselessProjectClick,
}: UnassignedPhasesPanelProps) {
  const [collapsed, setCollapsed] = useState(false)
  const [tray, setTray] = useState<Tray>('phases')
  const [projectFilter, setProjectFilter] = useState('')
  const [trayHeight, setTrayHeight] = useTrayHeight()
  const dragStartY = useRef<number | null>(null)
  const dragStartH = useRef<number>(trayHeight)
  const { setNodeRef, isOver } = useDroppable({
    id: 'unassigned',
    data: { type: 'unassigned' },
  })

  // Pointer events (not mouse) so the handle also works on touch / mobile-web.
  const handleResizePointerDown = useCallback((e: React.PointerEvent) => {
    e.preventDefault()
    dragStartY.current = e.clientY
    dragStartH.current = trayHeight

    const onMove = (ev: PointerEvent) => {
      if (dragStartY.current === null) return
      const delta = dragStartY.current - ev.clientY
      const next = Math.min(TRAY_MAX_H, Math.max(TRAY_MIN_H, dragStartH.current + delta))
      setTrayHeight(next)
    }
    const onUp = () => {
      dragStartY.current = null
      window.removeEventListener('pointermove', onMove)
      window.removeEventListener('pointerup', onUp)
    }
    window.addEventListener('pointermove', onMove)
    window.addEventListener('pointerup', onUp)
  }, [trayHeight, setTrayHeight])

  const showPhaseless = tray === 'phaseless'

  const availableProjects = useMemo(() => {
    const map = new Map<string, string>()
    for (const phase of phases) {
      map.set(phase.projectId, phase.project.title)
    }
    return Array.from(map.entries())
      .map(([id, title]) => ({ id, title }))
      .sort((a, b) => a.title.localeCompare(b.title, 'pt-BR'))
  }, [phases])

  const filteredPhases = useMemo(() => {
    if (showPhaseless || !projectFilter) return phases
    return phases.filter((phase) => phase.projectId === projectFilter)
  }, [phases, projectFilter, showPhaseless])

  const showProjectFilter = tray === 'phases' && availableProjects.length > 0

  function selectTray(next: Tray) {
    setTray(next)
    setCollapsed(false)
  }

  return (
    <div
      className={`
        border-t border-border transition-colors
        ${isOver && !showPhaseless ? 'bg-warning-muted/30' : 'bg-surface'}
      `}
    >
      {/* Resize handle — sits on the grid/tray divider. Generous hit area, an
          always-visible grip pill, and z-10 so it stays grabbable above the
          grid's horizontal scrollbar (the M2 regression). */}
      <div
        onPointerDown={handleResizePointerDown}
        role="separator"
        aria-orientation="horizontal"
        aria-label="Redimensionar bandeja"
        title="Arraste para redimensionar a bandeja"
        className="group relative z-10 -mt-1 flex h-5 w-full touch-none select-none cursor-row-resize items-center justify-center hover:bg-accent/10 active:bg-accent/20"
      >
        <span className="h-1 w-10 rounded-full bg-border transition-colors group-hover:bg-accent/60 group-active:bg-accent" />
      </div>

      {/* Header */}
      <div className="flex items-center justify-between gap-2 px-4 py-2">
        {/* Tray segmented control */}
        <div className="flex items-center gap-0.5 rounded-btn border border-border bg-surface-hover p-0.5">
          <TrayTab
            active={tray === 'phases'}
            onClick={() => selectTray('phases')}
            icon={<Inbox className="w-3.5 h-3.5" />}
            label="Fases sem worker"
            count={phases.length}
            tone={phases.length > 0 ? 'warning' : 'muted'}
            highlight={isOver}
          />
          <TrayTab
            active={tray === 'phaseless'}
            onClick={() => selectTray('phaseless')}
            icon={<FolderX className="w-3.5 h-3.5" />}
            label="Obras sem fases"
            count={projectsWithoutPhases.length}
            tone={projectsWithoutPhases.length > 0 ? 'error' : 'muted'}
          />
        </div>

        {isOver && !showPhaseless && (
          <span className="text-xs text-warning font-medium animate-pulse">
            Solte aqui para desatribuir
          </span>
        )}

        <div className="ml-auto flex items-center gap-2">
          {showProjectFilter && (
            <div className="flex items-center gap-1.5">
              <Filter className="w-3.5 h-3.5 text-text-disabled" />
              <select
                value={projectFilter}
                onChange={(e) => setProjectFilter(e.target.value)}
                className="max-w-[180px] truncate text-xs bg-surface border border-border rounded-input px-2 py-1 text-text-secondary focus:outline-none focus:ring-1 focus:ring-accent"
                aria-label="Filtrar por obra"
              >
                <option value="">Todas as obras</option>
                {availableProjects.map((project) => (
                  <option key={project.id} value={project.id}>
                    {project.title}
                  </option>
                ))}
              </select>
            </div>
          )}
          <button
            onClick={() => setCollapsed((v) => !v)}
            className="text-text-secondary hover:text-text-primary"
            aria-label={collapsed ? 'Expandir bandeja' : 'Recolher bandeja'}
          >
            {collapsed ? <ChevronDown className="w-4 h-4" /> : <ChevronUp className="w-4 h-4" />}
          </button>
        </div>
      </div>

      {/* Content */}
      {!collapsed && (
        showPhaseless ? (
          <div className="overflow-y-auto px-4 pb-4" style={{ maxHeight: trayHeight }}>
            {projectsWithoutPhases.length === 0 ? (
              <div className="flex flex-col items-center justify-center py-6 text-center">
                <FolderX className="w-8 h-8 text-text-disabled mb-2" />
                <p className="text-sm text-text-secondary font-medium">Nenhuma obra sem fases</p>
                <p className="text-xs text-text-disabled mt-1">Todas as obras ativas têm fases configuradas</p>
              </div>
            ) : (
              <div className="grid grid-cols-2 sm:grid-cols-3 md:grid-cols-4 lg:grid-cols-5 xl:grid-cols-6 gap-2 mt-2 items-stretch">
                {projectsWithoutPhases.map((project) => (
                  <PhaselessProjectCard
                    key={project.id}
                    project={project}
                    onClick={onPhaselessProjectClick}
                  />
                ))}
              </div>
            )}
          </div>
        ) : (
          <div
            ref={setNodeRef}
            className={`overflow-y-auto px-4 pb-4 transition-colors ${isOver ? 'bg-warning/5' : ''}`}
            style={{ height: trayHeight }}
          >
            {filteredPhases.length === 0 ? (
              <div className="flex flex-col items-center justify-center py-6 text-center">
                <Inbox className="w-8 h-8 text-text-disabled mb-2" />
                <p className="text-sm text-text-secondary font-medium">
                  {projectFilter && phases.length > 0
                    ? 'Nenhuma fase sem worker nesta obra'
                    : 'Nenhuma fase sem worker'}
                </p>
                <p className="text-xs text-text-disabled mt-1">
                  {projectFilter && phases.length > 0
                    ? 'Selecione outra obra ou limpe o filtro'
                    : 'Arraste fases para cá para remover o responsável'}
                </p>
              </div>
            ) : (
              <div className="grid grid-cols-2 sm:grid-cols-3 md:grid-cols-4 lg:grid-cols-5 xl:grid-cols-6 gap-2 mt-2">
                {filteredPhases.map((phase) => (
                  <PhaseCard key={phase.id} phase={phase} variant="board" onClick={onPhaseClick} />
                ))}
              </div>
            )}
          </div>
        )
      )}
    </div>
  )
}

interface TrayTabProps {
  active: boolean
  onClick: () => void
  icon: React.ReactNode
  label: string
  count: number
  tone: 'warning' | 'error' | 'muted'
  highlight?: boolean
}

function TrayTab({ active, onClick, icon, label, count, tone, highlight }: TrayTabProps) {
  const toneBadge =
    tone === 'error'
      ? 'bg-error/15 text-error'
      : tone === 'warning'
        ? 'bg-warning/15 text-warning'
        : 'bg-surface-hover text-text-disabled'

  return (
    <button
      type="button"
      onClick={onClick}
      aria-pressed={active}
      className={`
        flex items-center gap-1.5 rounded px-2.5 py-1 text-xs font-medium transition-colors
        ${
          active
            ? 'bg-surface text-text-primary shadow-sm'
            : highlight
              ? 'text-warning'
              : 'text-text-secondary hover:text-text-primary'
        }
      `}
    >
      {icon}
      <span className="hidden truncate sm:inline">{label}</span>
      <span className={`rounded-full px-1.5 py-0.5 text-[10px] font-bold leading-none ${toneBadge}`}>
        {count}
      </span>
    </button>
  )
}

const CLICK_DRAG_THRESHOLD = 8

function PhaselessProjectCard({
  project,
  onClick,
}: {
  project: DispatchProjectWithoutPhases
  onClick?: (project: DispatchProjectWithoutPhases) => void
}) {
  const { attributes, listeners, setNodeRef, transform, isDragging } = useDraggable({
    id: `phaseless-${project.id}`,
    data: { project, type: 'phaseless-project' },
  })

  const pointerDown = useRef<{ x: number; y: number } | null>(null)
  const handlePointerDownCapture = (e: React.PointerEvent) => {
    pointerDown.current = { x: e.clientX, y: e.clientY }
  }
  const handleClick = (e: React.MouseEvent) => {
    if (!onClick) return
    const start = pointerDown.current
    if (
      start &&
      (Math.abs(e.clientX - start.x) > CLICK_DRAG_THRESHOLD ||
        Math.abs(e.clientY - start.y) > CLICK_DRAG_THRESHOLD)
    ) {
      return
    }
    onClick(project)
  }

  // Mesmo "casco" do PhaseCard (variant board): rounded-md, borda lateral colorida
  // (aqui em tom de erro, pois é uma obra sem fases), header com badge à direita,
  // título + cliente e rodapé com local/prazo. Mantém o estado arrastável.
  return (
    <div
      ref={setNodeRef}
      style={{ transform: CSS.Translate.toString(transform), opacity: isDragging ? 0.4 : 1 }}
      {...listeners}
      {...attributes}
      onPointerDownCapture={handlePointerDownCapture}
      onClick={handleClick}
      className={cn(
        'group flex h-full flex-col rounded-md border border-border border-l-[3px] border-l-error bg-surface p-3',
        'cursor-grab select-none touch-none transition-all hover:border-border/80 hover:shadow-md',
        onClick && 'hover:ring-1 hover:ring-accent/40',
        isDragging && 'opacity-90 shadow-xl ring-1 ring-accent/40',
      )}
    >
      <div className="mb-1.5 flex items-start justify-between gap-2">
        <span className="font-mono text-[10px] text-text-muted">
          #{shortProjectId(project.id)} · Obra
        </span>
        <span className="inline-flex shrink-0 items-center gap-1 rounded-full bg-error/15 px-1.5 py-0.5 text-[10px] font-medium text-error">
          <FolderX className="h-3 w-3" />
          Sem fases
        </span>
      </div>

      <p className="mb-1 line-clamp-1 text-sm font-semibold leading-snug text-text-primary">
        {project.title}
      </p>
      <p className="mb-2 line-clamp-1 text-xs text-text-secondary">{project.client.name}</p>

      {(project.location || project.deadline) && (
        <div className="mt-auto flex items-center gap-3 text-xs text-text-secondary">
          {project.location && (
            <span className="flex min-w-0 items-center gap-1">
              <MapPin className="h-3 w-3 shrink-0 text-text-disabled" />
              <span className="truncate">{project.location}</span>
            </span>
          )}
          {project.deadline && (
            <span className="ml-auto flex shrink-0 items-center gap-1">
              <AlertTriangle className="h-3 w-3 text-text-disabled" />
              {format(parseISO(project.deadline), 'dd/MM')}
            </span>
          )}
        </div>
      )}
    </div>
  )
}
