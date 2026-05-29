'use client'

import { useDroppable, useDraggable } from '@dnd-kit/core'
import { CSS } from '@dnd-kit/utilities'
import { Inbox, ChevronDown, ChevronUp, Filter, FolderX, MapPin, User } from 'lucide-react'
import { useMemo, useState } from 'react'
import type { DispatchPhase, DispatchProjectWithoutPhases } from '@/lib/queries/useDispatch'
import { PhaseCard } from './PhaseCard'

interface UnassignedPhasesPanelProps {
  phases: DispatchPhase[]
  projectsWithoutPhases: DispatchProjectWithoutPhases[]
}

const PHASELESS_FILTER = '__phaseless__'

export function UnassignedPhasesPanel({ phases, projectsWithoutPhases }: UnassignedPhasesPanelProps) {
  const [collapsed, setCollapsed] = useState(false)
  const [projectFilter, setProjectFilter] = useState('')
  const { setNodeRef, isOver } = useDroppable({
    id: 'unassigned',
    data: { type: 'unassigned' },
  })

  const showPhaseless = projectFilter === PHASELESS_FILTER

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

  const showProjectFilter = availableProjects.length > 0 || projectsWithoutPhases.length > 0

  const headerCount = showPhaseless
    ? projectsWithoutPhases.length
    : projectFilter
      ? `${filteredPhases.length}/${phases.length}`
      : phases.length

  return (
    <div
      className={`
        border-t border-border transition-colors
        ${isOver && !showPhaseless ? 'bg-warning-muted/30' : 'bg-surface'}
      `}
    >
      {/* Header */}
      <div
        className="flex items-center justify-between px-4 py-2 cursor-pointer hover:bg-surface-hover"
        onClick={() => setCollapsed((v) => !v)}
      >
        <div className="flex items-center gap-2">
          {showPhaseless ? (
            <FolderX className="w-4 h-4 text-text-secondary" />
          ) : (
            <Inbox className={`w-4 h-4 ${isOver ? 'text-warning' : 'text-text-secondary'}`} />
          )}
          <span className="text-xs font-semibold text-text-primary uppercase tracking-wide">
            {showPhaseless ? 'Obras sem fases' : 'Fases sem worker'}
          </span>
          <span className={`
            text-[11px] font-bold px-2 py-0.5 rounded-full
            ${
              showPhaseless
                ? projectsWithoutPhases.length > 0
                  ? 'bg-error/15 text-error'
                  : 'bg-surface-hover text-text-disabled'
                : filteredPhases.length > 0
                  ? 'bg-warning/15 text-warning'
                  : 'bg-surface-hover text-text-disabled'
            }
          `}>
            {headerCount}
          </span>
          {isOver && !showPhaseless && (
            <span className="text-xs text-warning font-medium animate-pulse">
              Solte aqui para desatribuir
            </span>
          )}
        </div>
        <div className="flex items-center gap-2">
          {showProjectFilter && (
            <div
              className="flex items-center gap-1.5"
              onClick={(e) => e.stopPropagation()}
            >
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
                {projectsWithoutPhases.length > 0 && (
                  <option value={PHASELESS_FILTER}>
                    Obras sem fases ({projectsWithoutPhases.length})
                  </option>
                )}
              </select>
            </div>
          )}
          <button className="text-text-secondary hover:text-text-primary">
            {collapsed ? <ChevronDown className="w-4 h-4" /> : <ChevronUp className="w-4 h-4" />}
          </button>
        </div>
      </div>

      {/* Content */}
      {!collapsed && (
        showPhaseless ? (
          <div className="px-4 pb-4">
            {projectsWithoutPhases.length === 0 ? (
              <div className="flex flex-col items-center justify-center py-6 text-center">
                <FolderX className="w-8 h-8 text-text-disabled mb-2" />
                <p className="text-sm text-text-secondary font-medium">Nenhuma obra sem fases</p>
                <p className="text-xs text-text-disabled mt-1">Todas as obras ativas têm fases configuradas</p>
              </div>
            ) : (
              <div className="grid grid-cols-2 sm:grid-cols-3 md:grid-cols-4 lg:grid-cols-5 xl:grid-cols-6 gap-2 mt-2">
                {projectsWithoutPhases.map((project) => (
                  <PhaselessProjectCard key={project.id} project={project} />
                ))}
              </div>
            )}
          </div>
        ) : (
          <div
            ref={setNodeRef}
            className={`
              px-4 pb-4 transition-colors
              ${isOver ? 'bg-warning/5' : ''}
            `}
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
                  <PhaseCard key={phase.id} phase={phase} variant="board" />
                ))}
              </div>
            )}
          </div>
        )
      )}
    </div>
  )
}

function PhaselessProjectCard({ project }: { project: DispatchProjectWithoutPhases }) {
  const { attributes, listeners, setNodeRef, transform, isDragging } = useDraggable({
    id: `phaseless-${project.id}`,
    data: { project, type: 'phaseless-project' },
  })

  return (
    <div
      ref={setNodeRef}
      style={{ transform: CSS.Translate.toString(transform), opacity: isDragging ? 0.4 : 1 }}
      {...listeners}
      {...attributes}
      className="flex flex-col gap-1.5 rounded-card border border-error/30 bg-error/5 p-2.5 text-left cursor-grab active:cursor-grabbing select-none touch-none"
    >
      <div className="flex items-start justify-between gap-1">
        <span className="text-[11px] font-semibold text-text-primary leading-tight line-clamp-2">
          {project.title}
        </span>
        <span className="shrink-0 rounded-full bg-error/15 px-1.5 py-0.5 text-[9px] font-bold uppercase tracking-wide text-error">
          Sem fases
        </span>
      </div>
      {project.location && (
        <div className="flex items-center gap-1 text-[10px] text-text-disabled">
          <MapPin className="w-2.5 h-2.5 shrink-0" />
          <span className="truncate">{project.location}</span>
        </div>
      )}
      <div className="flex items-center gap-1 text-[10px] text-text-disabled">
        <User className="w-2.5 h-2.5 shrink-0" />
        <span className="truncate">{project.client.name}</span>
      </div>
    </div>
  )
}
