import { ImageResponse } from 'next/og'
import { readFile } from 'node:fs/promises'
import { join } from 'node:path'

export const size = { width: 180, height: 180 }
export const contentType = 'image/png'
export const runtime = 'nodejs'

const SIDEBAR_BG = '#081423'
const CANVAS = 180
const PADDING = 16

function getPngDimensions(buffer: Buffer) {
  return {
    width: buffer.readUInt32BE(16),
    height: buffer.readUInt32BE(20),
  }
}

function fitLogoDimensions(
  logoWidth: number,
  logoHeight: number,
  canvasSize: number,
  padding: number,
) {
  const maxWidth = canvasSize - padding * 2
  const maxHeight = canvasSize - padding * 2
  const scale = Math.min(maxWidth / logoWidth, maxHeight / logoHeight)
  return {
    width: Math.round(logoWidth * scale),
    height: Math.round(logoHeight * scale),
  }
}

async function loadLogo() {
  const buffer = await readFile(join(process.cwd(), 'public', 'logo-02.png'))
  const dimensions = getPngDimensions(buffer)
  const fitted = fitLogoDimensions(dimensions.width, dimensions.height, CANVAS, PADDING)
  const src = `data:image/png;base64,${buffer.toString('base64')}`
  return { src, ...fitted }
}

export default async function AppleIcon() {
  const logo = await loadLogo()

  return new ImageResponse(
    (
      <div
        style={{
          width: '100%',
          height: '100%',
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'center',
          backgroundColor: SIDEBAR_BG,
        }}
      >
        <img src={logo.src} width={logo.width} height={logo.height} alt="" />
      </div>
    ),
    { ...size },
  )
}
