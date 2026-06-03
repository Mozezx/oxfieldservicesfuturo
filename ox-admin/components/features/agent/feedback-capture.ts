import * as htmlToImage from 'html-to-image'

export interface CaptureRegion {
  x: number
  y: number
  width: number
  height: number
}

/** UI do próprio modo feedback / chat — nunca entra no screenshot. */
const SKIP_SELECTOR = '[data-ox-feedback-ui],[data-ox-agent-panel]'

/** Cor da caneta (accent do tema), com fallback legível. */
export function accentColor(): string {
  if (typeof window === 'undefined') return '#ef4444'
  const v = getComputedStyle(document.documentElement)
    .getPropertyValue('--color-accent')
    .trim()
  if (!v) return '#ef4444'
  if (v.startsWith('#') || v.startsWith('rgb')) return v
  const n = v.split(/[\s,]+/).map(Number)
  if (n.length >= 3 && n.every((x) => !Number.isNaN(x))) return `rgb(${n[0]}, ${n[1]}, ${n[2]})`
  return '#ef4444'
}

function rectsIntersect(a: DOMRect, b: CaptureRegion): boolean {
  return (
    a.left < b.x + b.width &&
    a.left + a.width > b.x &&
    a.top < b.y + b.height &&
    a.top + a.height > b.y
  )
}

/**
 * Mapas / canvas / iframes / vídeos não rasterizam bem com html-to-image (pixels
 * cross-origin) → sinal para usar o fallback Screen Capture API.
 */
export function regionHasUncapturable(region?: CaptureRegion | null): boolean {
  const sel =
    'canvas, iframe, video, [class*="leaflet"], [class*="mapbox"], [class*="maplibre"], [class*="gm-style"], .mapboxgl-canvas'
  const nodes = Array.from(document.querySelectorAll<HTMLElement>(sel)).filter(
    (n) => !n.closest(SKIP_SELECTOR),
  )
  if (nodes.length === 0) return false
  const box =
    region ?? { x: 0, y: 0, width: window.innerWidth, height: window.innerHeight }
  return nodes.some((n) => {
    const r = n.getBoundingClientRect()
    return r.width > 4 && r.height > 4 && rectsIntersect(r, box)
  })
}

function loadImageToCanvas(url: string): Promise<HTMLCanvasElement> {
  return new Promise((resolve, reject) => {
    const img = new Image()
    img.onload = () => {
      const c = document.createElement('canvas')
      c.width = img.naturalWidth
      c.height = img.naturalHeight
      c.getContext('2d')!.drawImage(img, 0, 0)
      resolve(c)
    }
    img.onerror = () => reject(new Error('Falha a carregar o screenshot.'))
    img.src = url
  })
}

/** Captura a área visível (viewport) com html-to-image. Lança se falhar. */
export async function captureViewportCanvas(): Promise<HTMLCanvasElement> {
  const dpr = Math.min(window.devicePixelRatio || 1, 2)
  const dataUrl = await htmlToImage.toPng(document.body, {
    width: window.innerWidth,
    height: window.innerHeight,
    pixelRatio: dpr,
    cacheBust: true,
    style: {
      transform: `translate(${-window.scrollX}px, ${-window.scrollY}px)`,
      transformOrigin: 'top left',
    },
    filter: (node) => {
      if (!(node instanceof HTMLElement)) return true
      return (
        node.dataset.oxFeedbackUi === undefined &&
        node.dataset.oxAgentPanel === undefined
      )
    },
  })
  return loadImageToCanvas(dataUrl)
}

/** Fallback: captura pixels reais da aba atual (Screen Capture API, pede permissão). */
export async function captureDisplayMediaCanvas(): Promise<HTMLCanvasElement> {
  const md = navigator.mediaDevices as MediaDevices & {
    getDisplayMedia: (c?: any) => Promise<MediaStream>
  }
  if (!md?.getDisplayMedia) throw new Error('Screen Capture API indisponível.')
  const stream = await md.getDisplayMedia({
    video: { preferCurrentTab: true } as any,
    audio: false,
  })
  try {
    const video = document.createElement('video')
    video.srcObject = stream
    video.muted = true
    await video.play()
    // Deixa estabilizar o primeiro frame.
    await new Promise((r) => setTimeout(r, 300))
    const w = video.videoWidth || window.innerWidth
    const h = video.videoHeight || window.innerHeight
    const canvas = document.createElement('canvas')
    canvas.width = w
    canvas.height = h
    canvas.getContext('2d')!.drawImage(video, 0, 0, w, h)
    return canvas
  } finally {
    stream.getTracks().forEach((t) => t.stop())
  }
}

/**
 * Compõe screenshot (base) + desenho (draw) num único PNG, recortado à região (ou
 * viewport inteiro). Ambos representam o viewport; o drawImage trata da escala/DPR.
 */
export async function composeFeedbackPng(
  base: HTMLCanvasElement,
  draw: HTMLCanvasElement | null,
  crop: CaptureRegion | null,
): Promise<Blob> {
  const region =
    crop ?? { x: 0, y: 0, width: window.innerWidth, height: window.innerHeight }
  const bx = base.width / window.innerWidth
  const by = base.height / window.innerHeight
  const out = document.createElement('canvas')
  out.width = Math.max(1, Math.round(region.width * bx))
  out.height = Math.max(1, Math.round(region.height * by))
  const ctx = out.getContext('2d')!
  ctx.drawImage(
    base,
    region.x * bx,
    region.y * by,
    region.width * bx,
    region.height * by,
    0,
    0,
    out.width,
    out.height,
  )
  if (draw) {
    const dx = draw.width / window.innerWidth
    const dy = draw.height / window.innerHeight
    ctx.drawImage(
      draw,
      region.x * dx,
      region.y * dy,
      region.width * dx,
      region.height * dy,
      0,
      0,
      out.width,
      out.height,
    )
  }
  return canvasToBlob(out)
}

export function canvasToBlob(canvas: HTMLCanvasElement): Promise<Blob> {
  return new Promise((resolve, reject) => {
    canvas.toBlob(
      (b) => (b ? resolve(b) : reject(new Error('toBlob falhou.'))),
      'image/png',
    )
  })
}

/**
 * Captura a região (html-to-image por defeito; Screen Capture API quando há mapa/
 * canvas na área ou o html-to-image falha) e compõe com o desenho num PNG único.
 */
export async function captureFeedback(
  draw: HTMLCanvasElement | null,
  crop: CaptureRegion | null,
): Promise<{ blob: Blob; method: 'dom' | 'screen' }> {
  if (regionHasUncapturable(crop)) {
    const base = await captureDisplayMediaCanvas()
    return { blob: await composeFeedbackPng(base, draw, crop), method: 'screen' }
  }
  try {
    const base = await captureViewportCanvas()
    return { blob: await composeFeedbackPng(base, draw, crop), method: 'dom' }
  } catch {
    const base = await captureDisplayMediaCanvas()
    return { blob: await composeFeedbackPng(base, draw, crop), method: 'screen' }
  }
}
