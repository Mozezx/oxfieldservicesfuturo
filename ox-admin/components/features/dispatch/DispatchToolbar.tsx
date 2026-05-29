'use client'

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
  Rows3,
  Magnet,
} from 'lucide-react'
import { MAX_ROW_HEIGHT, MIN_ROW_HEIGHT, SNAP_OPTIONS, type SnapMinutes } from '@/lib/dispatch/timeline-math'

export type DispatchView = 'day' | 'week' | 'month'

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
  rowHeight?: number
  onRowHeightChange?: (height: number) => void
  snapMinutes?: SnapMinutes
  onSnapMinutesChange?: (snap: SnapMinutes) => void
  /** Renders inline in the page header (no extra bar). */
  embedded?: boolean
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
  rowHeight,
  onRowHeightChange,
  snapMinutes,
  onSnapMinutesChange,
  embedded = false,
}: DispatchToolbarProps) {
  const today = format(new Date(), 'yyyy-MM-dd')
  const isToday = date === today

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

        <div className="flex items-center gap-1.5 px-1 sm:px-2">
          <Calendar className="hidden h-3.5 w-3.5 text-text-disabled sm:block" />
          <span className="max-w-[140px] truncate text-xs font-medium capitalize text-text-primary sm:max-w-none sm:whitespace-nowrap">
            {formatDateLabel(date, view)}
          </span>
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
        <div className="flex items-center gap-1.5">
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
        className={`
          flex items-center gap-1.5 px-2.5 py-1 text-xs rounded-btn border transition-colors
          ${includeCompleted
            ? 'border-emerald-500/40 bg-emerald-500/10 text-emerald-500'
            : 'border-border text-text-secondary hover:bg-surface-hover'
          }
        `}
      >
        {includeCompleted ? <Eye className="w-3.5 h-3.5" /> : <EyeOff className="w-3.5 h-3.5" />}
        Concluídas
      </button>

      {/* Row height (day view) */}
      {onRowHeightChange && rowHeight !== undefined && view === 'day' && (
        <div className="hidden items-center gap-1.5 lg:flex" title="Altura das linhas">
          <Rows3 className="h-3.5 w-3.5 text-text-disabled" aria-hidden />
          <input
            type="range"
            min={MIN_ROW_HEIGHT}
            max={MAX_ROW_HEIGHT}
            step={4}
            value={rowHeight}
            onChange={(e) => onRowHeightChange(Number(e.target.value))}
            className="h-1 w-16 cursor-pointer accent-accent"
            aria-label="Altura das linhas do worker"
          />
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
    </div>
  )
}
