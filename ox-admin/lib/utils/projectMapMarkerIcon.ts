/** Ícone circular para obras/projetos no mapa. */
export function buildProjectMapMarkerIcon(title: string, size = 44): string {
  const canvas = document.createElement('canvas')
  canvas.width = size
  canvas.height = size
  const ctx = canvas.getContext('2d')
  if (!ctx) return ''

  const bg = '#d97706'
  ctx.fillStyle = bg
  ctx.beginPath()
  ctx.arc(size / 2, size / 2, size / 2 - 1, 0, Math.PI * 2)
  ctx.fill()

  const parts = title.trim().split(/\s+/).filter(Boolean)
  const initials =
    parts.length >= 2
      ? `${parts[0][0] ?? ''}${parts[1][0] ?? ''}`
      : (parts[0]?.slice(0, 2) ?? 'OB')
  const label = initials.toUpperCase()

  ctx.fillStyle = '#ffffff'
  ctx.font = `bold ${Math.floor(size * 0.34)}px ui-sans-serif, system-ui, sans-serif`
  ctx.textAlign = 'center'
  ctx.textBaseline = 'middle'
  ctx.fillText(label, size / 2, size / 2)

  ctx.strokeStyle = '#ffffff'
  ctx.lineWidth = 3
  ctx.beginPath()
  ctx.arc(size / 2, size / 2, size / 2 - 1.5, 0, Math.PI * 2)
  ctx.stroke()

  return canvas.toDataURL('image/png')
}
