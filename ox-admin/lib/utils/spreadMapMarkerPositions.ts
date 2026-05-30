export interface MapPoint {
  latitude: number
  longitude: number
}

/** ~1 m — workers dentro deste raio são tratados como mesma posição. */
const COORD_PRECISION = 5

function groupKey(lat: number, lng: number): string {
  return `${lat.toFixed(COORD_PRECISION)},${lng.toFixed(COORD_PRECISION)}`
}

/** Distribui pontos sobrepostos em círculo (metros). */
function spreadPoint(lat: number, lng: number, index: number, total: number): MapPoint {
  if (total <= 1) return { latitude: lat, longitude: lng }

  const radiusMeters = 10 + total * 2
  const angle = (2 * Math.PI * index) / total - Math.PI / 2
  const latOffset = (radiusMeters / 111_320) * Math.cos(angle)
  const lngScale = Math.cos((lat * Math.PI) / 180) || 1e-6
  const lngOffset = (radiusMeters / (111_320 * lngScale)) * Math.sin(angle)

  return {
    latitude: lat + latOffset,
    longitude: lng + lngOffset,
  }
}

/** Separa workers com a mesma coordenada para evitar marcadores empilhados. */
export function spreadMapMarkerPositions<T extends { location: MapPoint }>(
  items: T[],
): Array<T & { displayLocation: MapPoint }> {
  const groups = new Map<string, T[]>()

  for (const item of items) {
    const { latitude, longitude } = item.location
    const key = groupKey(latitude, longitude)
    const group = groups.get(key) ?? []
    group.push(item)
    groups.set(key, group)
  }

  const result: Array<T & { displayLocation: MapPoint }> = []

  for (const group of Array.from(groups.values())) {
    const total = group.length
    group.forEach((item, index) => {
      const { latitude, longitude } = item.location
      result.push({
        ...item,
        displayLocation: spreadPoint(latitude, longitude, index, total),
      })
    })
  }

  return result
}
