'use client'

import { useRef } from 'react'
import { format, addDays, subDays, addWeeks, subWeeks, addMonths, subMonths, parseISO } from 'date-fns'
import { ptBR } from 'date-fns/locale'
import {
  ChevronLeft,
  ChevronRight,
  Calendar,
  Filter,
  LayoutGrid,
  Columns,
  AlignJustify,
  RefreshCw,
  Eye,
  EyeOff,
  Magnet,
  Plus,
  Users,
  UsersRound,
} from 'lucide-react'
import { SNAP_OPTIONS, type SnapMinutes } from '@/lib/dispatch/timeline-math'

export type DispatchView = 'day' | 'week' | 'month'
export type EntityFilter = 'all' | 'workers' | 'crews'

interface DispatchToolbarProps {
  date: string
  view: DispatchView
  includeCompleted: boolean
  skillFilter: string
  availableSkills: string[]
  isLoading: boolean
  onDateChange: (date: string) => void
  onViewChange: (view: DispatchView) => void
  onToggleCompleted: () => void
  onSkillFilterChange: (skill: string) => void
  onRefresh: () => void
  snapMinutes?: SnapMinutes
  onSnapMinutesChange?: (snap: SnapMinutes) => void
  /** Opens the "Nova Obra" modal. When omitted the button is hidden. */
  onNewProject?: () => void
  /** Renders inline in the page header (no extra bar). */
  embedded?: boolean
  /** Filter which entity rows to show in the grid */
  entityFilter?: EntityFilter
  onEntityFilterChange?: (f: EntityFilter) => void
}

const VIEW_ICONS = {
  day: AlignJustify,
  week: Columns,
  month: LayoutGrid,
}

const VIEW_LABELS: Record<DispatchView, string> = {
  day: 'Dia',
  week: 'Semana',
  month: 'Mês',
}

const SHOW_VIEW_SWITCHER = false

function navigateDate(date: string, view: DispatchView, dir: 1 | -1): string {
  const d = parseISO(date)
  let next: Date
  switch (view) {
    case 'week':
      next = dir === 1 ? addWeeks(d, 1) : subWeeks(d, 1)
      break
    case 'month':
      next = dir === 1 ? addMonths(d, 1) : subMonths(d, 1)
      break
    default:
      next = dir === 1 ? addDays(d, 1) : subDays(d, 1)
  }
  return format(next, 'yyyy-MM-dd')
}

function formatDateLabel(date: string, view: DispatchView): string {
  const d = parseISO(date)
  switch (view) {
    case 'week':
      return `Semana de ${format(d, 'd MMM yyyy', { locale: ptBR })}`
    case 'month':
      return format(d, 'MMMM yyyy', { locale: ptBR })
    default:
      return format(d, "EEEE, d 'de' MMMM", { locale: ptBR })
  }
}

export function DispatchToolbar({
  date,
  view,
  includeCompleted,
  skillFilter,
  availableSkills,
  isLoading,
  onDateChange,
  onViewChange,
  onToggleCompleted,
  onSkillFilterChange,
  onRefresh,
  snapMinutes,
  onSnapMinutesChange,
  onNewProject,
  embedded = false,
  entityFilter = 'all',
  onEntityFilterChange,
}: DispatchToolbarProps) {
  const today = format(new Date(), 'yyyy-MM-dd')
  const isToday = date === today
  const dateInputRef = useRef<HTMLInputElement>(null)

  function openDatePicker() {
    const el = dateInputRef.current
    if (!el) return
    // showPicker() abre o calendário nativo em qualquer ponto do bloco; fallback
    // para focus() em browsers que ainda não o suportam.
    if (typeof el.showPicker === 'function') {
      try {
        el.showPicker()
        return
      } catch {
        /* alguns browsers exigem gesto direto no input — cai no focus */
      }
    }
    el.focus()
  }

  return (
    <div
      className={
        embedded
          ? 'flex flex-wrap items-center justify-end gap-1.5 sm:gap-2'
          : 'flex shrink-0 flex-wrap items-center gap-2 border-b border-border bg-surface px-4 py-2.5'
      }
    >
      {/* Today button */}
      <button
        onClick={() => onDateChange(today)}
        disabled={isToday}
        className={`
          px-3 py-1.5 text-xs font-medium rounded-btn border transition-colors
          ${isToday
            ? 'border-accent text-accent bg-accent/10 cursor-default'
            : 'border-border text-text-secondary hover:bg-surface-hover'
          }
        `}
      >
        Hoje
      </button>

      {/* Date navigation */}
      <div className="flex items-center gap-1">
        <button
          onClick={() => onDateChange(navigateDate(date, view, -1))}
          className="w-7 h-7 flex items-center justify-center rounded-md hover:bg-surface-hover text-text-secondary border border-border"
        >
          <ChevronLeft className="w-4 h-4" />
        </button>

        <div
          onClick={openDatePicker}
          title="Escolher data"
          className="relative flex items-center gap-1.5 rounded-md border border-transparent px-1.5 py-1 transition-colors hover:border-border hover:bg-surface-hover focus-within:ring-1 focus-within:ring-accent sm:px-2"
        >
          <Calendar className="hidden h-3.5 w-3.5 text-text-disabled sm:block" />
          <span className="max-w-[140px] truncate text-xs font-medium capitalize text-text-primary sm:max-w-none sm:whitespace-nowrap">
            {formatDateLabel(date, view)}
          </span>
          {/* Input nativo sobreposto e transparente: foco/teclado acessível e
              garante abertura do calendário ao clicar em qualquer ponto do bloco. */}
          <input
            ref={dateInputRef}
            type="date"
            value={date}
            onChange={(e) => { if (e.target.value) onDateChange(e.target.value) }}
            aria-label="Selecionar data"
            className="absolute inset-0 h-full w-full cursor-pointer opacity-0"
          />
        </div>

        <button
          onClick={() => onDateChange(navigateDate(date, view, 1))}
          className="w-7 h-7 flex items-center justify-center rounded-md hover:bg-surface-hover text-text-secondary border border-border"
        >
          <ChevronRight className="w-4 h-4" />
        </button>
      </div>

      {SHOW_VIEW_SWITCHER && (
        <>
          <div className="w-px h-5 bg-border mx-1" />

          {/* View switcher */}
          <div className="flex items-center gap-0.5 bg-surface-hover rounded-btn p-0.5 border border-border">
            {(['day', 'week', 'month'] as DispatchView[]).map((v) => {
              const Icon = VIEW_ICONS[v]
              return (
                <button
                  key={v}
                  onClick={() => onViewChange(v)}
                  className={`
                    flex items-center gap-1 px-2 py-1 text-xs rounded transition-colors font-medium
                    ${view === v
                      ? 'bg-surface text-text-primary shadow-sm'
                      : 'text-text-secondary hover:text-text-primary'
                    }
                  `}
                >
                  <Icon className="w-3 h-3" />
                  {VIEW_LABELS[v]}
                </button>
              )
            })}
          </div>

          <div className="w-px h-5 bg-border mx-1" />
        </>
      )}

      {/* Skill filter */}
      {availableSkills.length > 0 && (
        <div className="hidden items-center gap-1.5 sm:flex">
          <Filter className="w-3.5 h-3.5 text-text-disabled" />
          <select
            value={skillFilter}
            onChange={(e) => onSkillFilterChange(e.target.value)}
            className="text-xs bg-surface border border-border rounded-input px-2 py-1 text-text-secondary focus:outline-none focus:ring-1 focus:ring-accent"
          >
            <option value="">Todas as skills</option>
            {availableSkills.map((s) => (
              <option key={s} value={s}>{s}</option>
            ))}
          </select>
        </div>
      )}

      {/* Toggle completed */}
      <button
        onClick={onToggleCompleted}
        title={includeCompleted ? 'Ocultar concluídas' : 'Mostrar concluídas'}
        className={`
          flex items-center gap-1.5 px-2.5 py-1 text-xs rounded-btn border transition-colors
          ${includeCompleted
            ? 'border-emerald-500/40 bg-emerald-500/10 text-emerald-500'
            : 'border-border text-text-secondary hover:bg-surface-hover'
          }
        `}
      >
        {includeCompleted ? <Eye className="w-3.5 h-3.5" /> : <EyeOff className="w-3.5 h-3.5" />}
        <span className="hidden sm:inline">Concluídas</span>
      </button>

      {/* Entity filter: All | Workers | Crews */}
      {onEntityFilterChange && (
        <div className="flex items-center gap-0.5 rounded-btn border border-border bg-surface-hover p-0.5">
          {([
            { id: 'all' as EntityFilter, label: 'Todos', icon: null },
            { id: 'workers' as EntityFilter, label: 'Workers', icon: Users },
            { id: 'crews' as EntityFilter, label: 'Equipes', icon: UsersRound },
          ] as const).map(({ id, label, icon: Icon }) => (
            <button
              key={id}
              onClick={() => onEntityFilterChange(id)}
              className={`flex items-center gap-1 rounded px-2 py-0.5 text-[10px] font-medium transition-colors ${
                entityFilter === id
                  ? 'bg-surface text-text-primary shadow-sm'
                  : 'text-text-secondary hover:text-text-primary'
              }`}
            >
              {Icon && <Icon className="h-3 w-3" />}
              <span className="hidden sm:inline">{label}</span>
            </button>
          ))}
        </div>
      )}

      {/* Snap / quantizer (day view only) */}
      {view === 'day' && onSnapMinutesChange && snapMinutes !== undefined && (
        <div className="hidden items-center gap-1.5 lg:flex" title="Sensibilidade do grid (snap)">
          <Magnet className="h-3.5 w-3.5 text-text-disabled" aria-hidden />
          <div className="flex items-center gap-0.5 rounded-btn border border-border bg-surface-hover p-0.5">
            {SNAP_OPTIONS.map((opt) => (
              <button
                key={opt}
                onClick={() => onSnapMinutesChange(opt)}
                className={`
                  rounded px-1.5 py-0.5 text-[10px] font-medium transition-colors
                  ${snapMinutes === opt
                    ? 'bg-surface text-text-primary shadow-sm'
                    : 'text-text-secondary hover:text-text-primary'
                  }
                `}
              >
                {opt === 60 ? '1h' : `${opt}m`}
              </button>
            ))}
          </div>
        </div>
      )}

      {/* Refresh */}
      <button
        onClick={onRefresh}
        disabled={isLoading}
        className={`${embedded ? '' : 'ml-auto '}flex h-7 w-7 items-center justify-center rounded-md border border-border text-text-secondary hover:bg-surface-hover disabled:opacity-50`}
        title="Atualizar"
      >
        <RefreshCw className={`w-3.5 h-3.5 ${isLoading ? 'animate-spin' : ''}`} />
      </button>

      {/* New project — last in embedded header (top-right) */}
      {onNewProject && (
        <button
          onClick={onNewProject}
          className="flex items-center gap-1.5 rounded-btn bg-accent px-3 py-1.5 text-xs font-medium text-white transition-colors hover:bg-accent-hover"
        >
          <Plus className="h-3.5 w-3.5" />
          <span className="hidden sm:inline">Nova Obra</span>
        </button>
      )}
    </div>
  )
}
