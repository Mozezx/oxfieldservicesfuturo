/**
 * Gera data URL PNG circular para marcador no Google Maps (foto ou iniciais).
 */
function renderInitialsDataUrl(name: string, size: number): string {
  const canvas = document.createElement('canvas')
  canvas.width = size
  canvas.height = size
  const ctx = canvas.getContext('2d')
  if (!ctx) return ''

  const bg = '#4f46e5'
  ctx.fillStyle = bg
  ctx.beginPath()
  ctx.arc(size / 2, size / 2, size / 2 - 1, 0, Math.PI * 2)
  ctx.fill()

  const parts = name.trim().split(/\s+/).filter(Boolean)
  const initials =
    parts.length >= 2
      ? `${parts[0][0] ?? ''}${parts[parts.length - 1][0] ?? ''}`
      : (parts[0]?.slice(0, 2) ?? '?')
  const label = initials.toUpperCase()

  ctx.fillStyle = '#ffffff'
  ctx.font = `bold ${Math.floor(size * 0.36)}px ui-sans-serif, system-ui, sans-serif`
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

function renderImageDataUrl(img: HTMLImageElement, size: number): string {
  const canvas = document.createElement('canvas')
  canvas.width = size
  canvas.height = size
  const ctx = canvas.getContext('2d')
  if (!ctx) return renderInitialsDataUrl('?', size)

  ctx.save()
  ctx.beginPath()
  ctx.arc(size / 2, size / 2, size / 2 - 1, 0, Math.PI * 2)
  ctx.closePath()
  ctx.clip()
  ctx.drawImage(img, 0, 0, size, size)
  ctx.restore()

  ctx.strokeStyle = '#ffffff'
  ctx.lineWidth = 3
  ctx.beginPath()
  ctx.arc(size / 2, size / 2, size / 2 - 1.5, 0, Math.PI * 2)
  ctx.stroke()

  return canvas.toDataURL('image/png')
}

export async function buildWorkerMapMarkerIcon(
  avatarUrl: string | null | undefined,
  displayName: string,
  size = 44,
): Promise<string> {
  const url = avatarUrl?.trim()
  if (url) {
    try {
      const dataUrl = await loadImageAsCircularMarker(url, size)
      if (dataUrl) return dataUrl
    } catch {
      /* fallback below */
    }
  }
  return renderInitialsDataUrl(displayName || '?', size)
}

function loadImageAsCircularMarker(url: string, size: number): Promise<string> {
  return new Promise((resolve, reject) => {
    const img = new Image()
    img.crossOrigin = 'anonymous'
    img.onload = () => {
      try {
        resolve(renderImageDataUrl(img, size))
      } catch (e) {
        reject(e)
      }
    }
    img.onerror = () => reject(new Error('avatar load failed'))
    img.src = url
  })
}
