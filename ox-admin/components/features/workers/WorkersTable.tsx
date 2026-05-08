'use client'

import { useTranslations } from 'next-intl'
import { useRouter } from '@/i18n/navigation'
import { Table, Thead, Tbody, Th, Td, Tr } from '@/components/ui/Table'
import { TableSkeleton } from '@/components/ui/Skeleton'
import { Badge } from '@/components/ui/Badge'
import { Button } from '@/components/ui/Button'
import { WorkerRatingStars } from './WorkerRatingStars'
import type { Worker } from '@/lib/queries/useWorkers'

interface WorkersTableProps {
  workers?: Worker[]
  isLoading?: boolean
}

export function WorkersTable({ workers, isLoading }: WorkersTableProps) {
  const t = useTranslations('workers.table')
  const router = useRouter()

  return (
    <Table>
      <Thead>
        <tr>
          <Th>{t('name')}</Th>
          <Th>{t('skills')}</Th>
          <Th>{t('rating')}</Th>
          <Th>{t('activeProjects')}</Th>
          <Th>{t('status')}</Th>
          <Th>{t('actions')}</Th>
        </tr>
      </Thead>
      <Tbody>
        {isLoading ? (
          <TableSkeleton rows={5} cols={6} />
        ) : workers?.length === 0 ? (
          <tr>
            <td colSpan={6} className="text-center py-12 text-text-secondary">
              {t('empty')}
            </td>
          </tr>
        ) : (
          workers?.map((worker) => (
            <Tr key={worker.id} onClick={() => router.push(`/workers/${worker.id}`)}>
              <Td>
                <div>
                  <p className="font-medium">{worker.user.name}</p>
                  <p className="text-xs text-text-secondary">{worker.user.email}</p>
                </div>
              </Td>
              <Td>
                <div className="flex flex-wrap gap-1">
                  {worker.skills.slice(0, 3).map((s) => (
                    <span key={s} className="text-xs bg-surface-hover text-text-secondary px-2 py-0.5 rounded-full border border-border">{s}</span>
                  ))}
                  {worker.skills.length > 3 && (
                    <span className="text-xs text-text-disabled">+{worker.skills.length - 3}</span>
                  )}
                </div>
              </Td>
              <Td><WorkerRatingStars rating={Number(worker.rating)} size="sm" /></Td>
              <Td>
                <span className="text-sm text-text-secondary">
                  {t('activeProjectsCount', {
                    count: worker._count?.assignments ?? 0,
                  })}
                </span>
              </Td>
              <Td><Badge status={worker.available ? 'available' : 'occupied'} /></Td>
              <Td>
                <Button
                  variant="ghost"
                  size="sm"
                  onClick={(e) => { e.stopPropagation(); router.push(`/workers/${worker.id}`) }}
                >
                  {t('viewProfile')}
                </Button>
              </Td>
            </Tr>
          ))
        )}
      </Tbody>
    </Table>
  )
}
