'use client'

import { useState } from 'react'
import { useTranslations } from 'next-intl'
import { MapPin, AlertTriangle } from 'lucide-react'
import { Modal } from '@/components/ui/Modal'
import { Button } from '@/components/ui/Button'
import {
  AddressAutocompleteInput,
  AddressMap,
  type AddressMapValue,
} from '@/components/features/maps/AddressMapPicker'
import { useUpdateProject, type Project } from '@/lib/queries/useProjects'

interface Props {
  isOpen: boolean
  onClose: () => void
  project: Project
}

export function EditLocationModal({ isOpen, onClose, project }: Props) {
  const t = useTranslations('editLocation')
  const updateMut = useUpdateProject(project.id)

  const [location, setLocation] = useState<AddressMapValue>({
    address: project.location ?? '',
    latitude: project.latitude ?? undefined,
    longitude: project.longitude ?? undefined,
  })
  const [geofenceRadiusM, setGeofenceRadiusM] = useState(
    String(project.geofenceRadiusM ?? 200),
  )

  async function handleSave() {
    await updateMut.mutateAsync({
      location: location.address,
      ...(location.latitude != null
        ? {
            latitude: location.latitude,
            longitude: location.longitude,
            geofenceRadiusM: parseInt(geofenceRadiusM) || 200,
          }
        : {}),
    })
    onClose()
  }

  const hasCoords = location.latitude != null

  return (
    <Modal isOpen={isOpen} onClose={onClose} title={t('title')} className="max-w-4xl w-full">
      <div className="space-y-4">
        {!hasCoords && (
          <div className="flex items-start gap-2 rounded-lg bg-warning-muted border border-warning/30 px-3 py-2.5 text-sm text-warning">
            <AlertTriangle className="w-4 h-4 mt-0.5 shrink-0" />
            <span>{t('noCoordinatesWarning')}</span>
          </div>
        )}

        <div className="grid lg:grid-cols-[minmax(0,340px)_minmax(0,1fr)] gap-4">
          <div className="space-y-4">
            <div>
              <label className="block text-xs text-text-secondary mb-1">
                <MapPin className="w-3 h-3 inline mr-1" />
                {t('addressLabel')}
              </label>
              <AddressAutocompleteInput
                value={location}
                onChange={setLocation}
                placeholder={t('addressPlaceholder')}
              />
              {hasCoords && (
                <p className="text-[11px] text-text-disabled mt-1">
                  {location.latitude!.toFixed(5)}, {location.longitude!.toFixed(5)}
                </p>
              )}
            </div>

            <div>
              <label className="block text-xs text-text-secondary mb-1">
                {t('geofenceRadiusLabel')}
                {!hasCoords && (
                  <span className="ml-1 text-text-disabled">({t('geofenceNoCoordsHint')})</span>
                )}
              </label>
              <div className="flex items-center gap-2">
                <input
                  type="range"
                  min="50"
                  max="500"
                  step="25"
                  value={geofenceRadiusM}
                  onChange={(e) => setGeofenceRadiusM(e.target.value)}
                  disabled={!hasCoords}
                  className="flex-1 accent-accent disabled:opacity-40"
                />
                <span className="text-sm text-text-primary w-16 text-right">
                  {geofenceRadiusM} m
                </span>
              </div>
              <p className="text-[11px] text-text-disabled mt-1">{t('geofenceHint')}</p>
            </div>
          </div>

          <AddressMap
            value={location}
            onChange={setLocation}
            className="min-h-[340px] lg:min-h-[380px] rounded-lg overflow-hidden"
          />
        </div>

        <div className="flex justify-end gap-2 pt-2 border-t border-border">
          <Button variant="secondary" onClick={onClose} disabled={updateMut.isPending}>
            {t('cancel')}
          </Button>
          <Button
            variant="primary"
            onClick={handleSave}
            disabled={!location.address || updateMut.isPending}
            isLoading={updateMut.isPending}
          >
            {t('save')}
          </Button>
        </div>
      </div>
    </Modal>
  )
}
