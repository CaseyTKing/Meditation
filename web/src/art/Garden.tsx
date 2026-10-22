// The seasonal garden scene, decorations and small illustrations.
import { useEffect, useRef, useState } from 'react'
import { C, DECOR, PALETTES, type Companion, type Decor, type DecorKind, type Palette, type Season } from '../model/domain'
import { CompanionArt, companionLabel } from './Companion'

const R = { strokeLinecap: 'round' as const, strokeLinejoin: 'round' as const }

// MARK: Decorations on the 48×48 grid

export function DecorArt({ kind }: { kind: DecorKind }) {
  const brown = '#6B4330'
  switch (kind) {
    case 'sunflower':
      return <><rect x={23} y={30} width={2.5} height={14} fill={C.seedGreen} /><circle cx={24} cy={22} r={12} fill="#F2C14E" /><circle cx={24} cy={22} r={5.5} fill={brown} /></>
    case 'lantern':
      return <><rect x={20} y={8} width={8} height={5} rx={2} fill={brown} /><rect x={15} y={13} width={18} height={24} rx={5} fill="#F6B98A" stroke={brown} strokeWidth={2} /><rect x={22} y={37} width={4} height={7} fill={brown} /></>
    case 'pond':
      return <><ellipse cx={24} cy={30} rx={19} ry={9} fill="#8FB8D0" /><ellipse cx={31} cy={28} rx={5} ry={2.5} fill="#9CC487" /><ellipse cx={17} cy={32} rx={3.5} ry={1.8} fill="#9CC487" /></>
    case 'pumpkin':
      return <><rect x={22} y={12} width={4} height={7} rx={2} fill={C.seedGreen} /><ellipse cx={24} cy={29} rx={15} ry={12} fill="#E07B39" /><path d="M24 18v22" stroke="#C2612A" strokeWidth={2} /></>
    case 'toadstool':
      return <><rect x={19} y={25} width={10} height={15} rx={3} fill="#F8E3CC" /><path d="M8 27 Q24 4 40 27 Z" fill="#C2574A" /><circle cx={18} cy={19} r={2.5} fill="#fff" /><circle cx={28} cy={16} r={2} fill="#fff" /><circle cx={32} cy={23} r={2} fill="#fff" /></>
    case 'bench':
      return <><rect x={7} y={18} width={34} height={5} rx={2} fill="#8C5A3C" /><rect x={7} y={27} width={34} height={5} rx={2} fill="#8C5A3C" /><rect x={11} y={32} width={3} height={9} fill={brown} /><rect x={34} y={32} width={3} height={9} fill={brown} /></>
    case 'snowman':
      return <>
        <circle cx={24} cy={34} r={10} fill="#FBFCFD" stroke="#C9D6E0" strokeWidth={1.5} /><circle cx={24} cy={19} r={7.5} fill="#FBFCFD" stroke="#C9D6E0" strokeWidth={1.5} />
        <rect x={17} y={23} width={14} height={4} rx={2} fill={C.clay} /><rect x={26} y={24} width={4} height={9} rx={2} fill={C.clay} />
        <circle cx={21.5} cy={17.5} r={1.3} fill={C.ink} /><circle cx={26.5} cy={17.5} r={1.3} fill={C.ink} />
        <polygon points="24,19.5 31,21 24,22.5" fill="#E07B39" /><circle cx={24} cy={31} r={1.2} fill={C.ink} /><circle cx={24} cy={36} r={1.2} fill={C.ink} />
      </>
    case 'tulip':
      return <>
        <rect x={23} y={24} width={2.5} height={20} fill={C.seedGreen} />
        <path d="M24 42 Q 14 38 13 28 Q 21 31 24 38 Z" fill="#7DB86A" />
        <path d="M15 12 L19.5 18 L24 10 L28.5 18 L33 12 Q 34 28 24 28 Q 14 28 15 12 Z" fill="#E08FA5" />
        <path d="M24 10 L28.5 18 L33 12 Q 34 28 24 28 Z" fill="#F2B5C4" />
      </>
    case 'watermelon':
      return <>
        <path d="M5 26 A19 19 0 0 0 43 26 Z" fill="#4E9A4A" /><path d="M8 26 A16 16 0 0 0 40 26 Z" fill="#F8E3CC" /><path d="M10 26 A14 14 0 0 0 38 26 Z" fill="#E8676B" />
        <ellipse cx={17} cy={31} rx={1.2} ry={1.9} fill={C.ink} transform="rotate(-20 17 31)" /><ellipse cx={24} cy={34} rx={1.2} ry={1.9} fill={C.ink} />
        <ellipse cx={31} cy={31} rx={1.2} ry={1.9} fill={C.ink} transform="rotate(20 31 31)" /><ellipse cx={24} cy={29} rx={1.2} ry={1.9} fill={C.ink} />
      </>
  }
}

export function DecorIcon({ kind, size = 44 }: { kind: DecorKind; size?: number }) {
  return <svg width={size} height={size} viewBox="0 0 48 48" aria-hidden="true" style={{ display: 'block' }}><DecorArt kind={kind} /></svg>
}

// MARK: Layout

export type GardenLayout = 'home' | 'compact'

export const LAYOUT = {
  home: { w: 350, h: 460, ground: { x: 14, y: 350, w: 322, h: 98 }, companion: { s: 1, tx: 0, ty: 0 } },
  compact: { w: 350, h: 300, ground: { x: 14, y: 220, w: 322, h: 72 },
    // <svg x="96" y="200" width="150" height="94" viewBox="84 320 180 106">
    companion: { s: 150 / 180, tx: 96 - 84 * (150 / 180), ty: 200 + (94 - 106 * (150 / 180)) / 2 - 320 * (150 / 180) } },
}

export function groundPoint(layout: GardenLayout, d: { x: number; y: number }) {
  const g = LAYOUT[layout].ground
  return { x: g.x + d.x * g.w, y: g.y + d.y * g.h }
}

export function normalise(layout: GardenLayout, p: { x: number; y: number }) {
  const g = LAYOUT[layout].ground
  const c = (v: number) => Math.min(Math.max(0, v), 1)
  return { x: c((p.x - g.x) / g.w), y: c((p.y - g.y) / g.h) }
}

/** The companion's tappable area in scene units. */
export function companionRect(layout: GardenLayout) {
  const t = LAYOUT[layout].companion
  return { x: 92 * t.s + t.tx, y: 318 * t.s + t.ty, w: 172 * t.s, h: 104 * t.s }
}

/** Maps scene units to element pixels for an aspect-fill (xMidYMid slice) box. */
export function sceneTransform(layout: GardenLayout, width: number, height: number) {
  const { w, h } = LAYOUT[layout]
  const s = Math.max(width / w, height / h)
  return { s, tx: (width - w * s) / 2, ty: (height - h * s) / 2 }
}

// MARK: Background

function Background({ p, layout, unread }: { p: Palette; layout: GardenLayout; unread: boolean }) {
  if (layout === 'compact') return <>
    <rect width={350} height={300} fill={p.sky} /><circle cx={290} cy={50} r={22} fill={p.sun} />
    <path d="M0 170 Q 95 125 185 155 T 350 140 V300 H0 Z" fill={p.hillFar} />
    <path d="M0 210 Q 130 184 350 205 V300 H0 Z" fill={p.ground} />
    <rect x={44} y={96} width={16} height={130} rx={6} fill={p.trunk} />
    <circle cx={22} cy={110} r={28} fill={p.leafDark} /><circle cx={82} cy={108} r={30} fill={p.leafDark} /><circle cx={52} cy={86} r={42} fill={p.leaf} />
    <circle cx={60} cy={268} r={12} fill={p.decor} /><rect x={58} y={252} width={4} height={6} rx={2} fill={p.leafDark} />
  </>
  return <>
    <rect width={350} height={460} fill={p.sky} /><circle cx={278} cy={74} r={28} fill={p.sun} />
    <path d="M0 290 Q 95 235 185 272 T 350 252 V460 H0 Z" fill={p.hillFar} />
    <path d="M0 336 Q 130 304 350 330 V460 H0 Z" fill={p.ground} />
    <rect x={50} y={190} width={18} height={160} rx={6} fill={p.trunk} />
    <circle cx={26} cy={206} r={32} fill={p.leafDark} /><circle cx={94} cy={204} r={36} fill={p.leafDark} />
    <circle cx={59} cy={178} r={50} fill={p.leaf} /><circle cx={62} cy={140} r={30} fill={p.leaf} />
    <rect x={288} y={300} width={9} height={72} rx={3} fill={p.trunk} />
    {unread && <rect x={276} y={258} width={24} height={16} rx={2} fill="#fff" stroke={C.lineStrong} strokeWidth={1.5} transform="rotate(-10 288 266)" />}
    <rect x={266} y={268} width={52} height={36} rx={16} fill="#F7EFE6" stroke={p.trunk} strokeWidth={2.5} />
    <rect x={318} y={262} width={4} height={28} rx={2} fill={p.accent} /><rect x={318} y={262} width={18} height={11} rx={2} fill={p.accent} />
    <circle cx={226} cy={394} r={17} fill={p.decor} /><rect x={223} y={373} width={5} height={8} rx={2} fill={p.leafDark} />
    <circle cx={254} cy={402} r={11} fill={p.decor} /><rect x={252} y={388} width={4} height={6} rx={2} fill={p.leafDark} />
    <circle cx={70} cy={402} r={13} fill={p.decor} />
  </>
}

const PARTICLES: [number, number, number, number, number][] = [
  [110, 92, 5, 3, 30], [200, 142, 5, 3, -20], [302, 182, 5, 3, 45], [160, 62, 4, 2.5, 10], [236, 226, 5, 3, -35], [128, 250, 4, 2.5, 60],
]
const SPEED: Record<Season, number> = { autumn: 14, winter: 9, spring: 7, summer: -4 }

function Particles({ season, color, t, height }: { season: Season; color: string; t: number | null; height: number }) {
  return <>{PARTICLES.map(([px, py, rx, ry, pr], i) => {
    let x = px, y = py, rot = pr
    if (t != null) {
      const phase = i * 1.7
      const span = height * 0.62
      const travel = (py + t * SPEED[season] * (1 + (i % 3) * 0.25)) % span
      y = travel < 0 ? travel + span : travel
      x = px + Math.sin(t * 0.6 + phase) * (season === 'spring' ? 14 : 7)
      rot = pr + (season === 'autumn' ? t * 40 : Math.sin(t + phase) * 20)
    }
    return <ellipse key={i} cx={x} cy={y} rx={rx} ry={ry} fill={color} transform={`rotate(${rot} ${x} ${y})`} />
  })}</>
}

function DecorItems({ items, layout }: { items: Decor[]; layout: GardenLayout }) {
  return <>{[...items].sort((a, b) => a.y - b.y).map((d) => {
    const p = groundPoint(layout, d)
    const { scale, groundY } = DECOR[d.kind]
    return <g key={d.id} transform={`translate(${p.x - 24 * scale} ${p.y - groundY * scale}) scale(${scale})`}><DecorArt kind={d.kind} /></g>
  })}</>
}

export const reduceMotion = () => typeof matchMedia !== 'undefined' && matchMedia('(prefers-reduced-motion: reduce)').matches

/** A requestAnimationFrame clock in seconds (null when reduced motion or paused). */
export function useClock(active = true) {
  const [t, setT] = useState<number | null>(null)
  useEffect(() => {
    if (!active || reduceMotion()) { setT(null); return }
    let raf = 0, last = 0
    const loop = (now: number) => {
      if (now - last > 33) { last = now; setT(now / 1000) }
      raf = requestAnimationFrame(loop)
    }
    raf = requestAnimationFrame(loop)
    return () => cancelAnimationFrame(raf)
  }, [active])
  return t
}

export function GardenScene({ season, decorations = [], companion, unread = false, layout = 'home', wakeAt = null, style, className }: {
  season: Season; decorations?: Decor[]; companion: Companion; unread?: boolean; layout?: GardenLayout
  wakeAt?: number | null; style?: React.CSSProperties; className?: string
}) {
  const p = PALETTES[season]
  const { w, h, companion: ct } = LAYOUT[layout]
  const t = useClock(true)
  const now = performance.now() / 1000
  const elapsed = wakeAt != null ? now - wakeAt : Infinity
  const awake = elapsed < 1.6
  const bounce = t != null && elapsed < 0.7 ? -Math.abs(Math.sin((elapsed / 0.7) * Math.PI * 2)) * 7 : 0
  const cr = companionRect(layout)
  const cushionLine = cr.y + cr.h - 10
  const behind = decorations.filter((d) => groundPoint(layout, d).y < cushionLine)
  const front = decorations.filter((d) => groundPoint(layout, d).y >= cushionLine)
  const zf = t != null ? Math.sin(t * 1.2) * 3 : 0
  const zo = t != null ? 0.4 + 0.15 * Math.sin(t * 1.2) : 0.55
  const names = decorations.map((d) => DECOR[d.kind].name.toLowerCase())
  const label = [companionLabel(companion, awake ? 'happy' : 'sleeping'), `in a ${season} garden`,
    names.length ? `with ${names.join(', ')}` : '', unread ? 'A letter is sticking out of the mailbox' : ''].filter(Boolean).join(', ')
  return (
    <svg viewBox={`0 0 ${w} ${h}`} preserveAspectRatio="xMidYMid slice" role="img" aria-label={label} className={className}
      style={{ display: 'block', width: '100%', height: '100%', ...style }}>
      <Background p={p} layout={layout} unread={unread} />
      {layout === 'home' && <Particles season={season} color={p.particle} t={t} height={h} />}
      <DecorItems items={behind} layout={layout} />
      <g transform={`translate(${ct.tx} ${ct.ty + bounce}) scale(${ct.s})`}>
        <CompanionArt appearance={companion} pose={awake ? 'happy' : 'sleeping'} season={season} />
      </g>
      <DecorItems items={front} layout={layout} />
      {layout === 'home' && !awake && <g fill={C.ink} opacity={zo} fontFamily="Fredoka" fontWeight={600}>
        <text x={102} y={322 + zf} fontSize={16}>z</text>
        <text x={88} y={302 - zf} fontSize={22}>Z</text>
      </g>}
    </svg>
  )
}

// MARK: Small art

export function Envelope({ seal, particle }: { seal: string; particle: string }) {
  return (
    <svg viewBox="0 0 200 140" width={200} height={140} aria-hidden="true" style={{ display: 'block' }}>
      <rect x={14} y={20} width={172} height={110} rx={12} fill={C.paper} stroke={C.lineStrong} strokeWidth={2} />
      <path d="M16 26 L100 86 L184 26" fill="none" stroke={C.lineStrong} strokeWidth={2} {...R} />
      <path d="M16 126 L78 72" stroke={C.line} strokeWidth={2} /><path d="M184 126 L122 72" stroke={C.line} strokeWidth={2} />
      <circle cx={100} cy={84} r={20} fill={seal} />
      <path d="M100 94s-8-4.8-10-9.4A5.2 5.2 0 0 1 100 78a5.2 5.2 0 0 1 10 6.6c-2 4.6-10 9.4-10 9.4z" fill={C.peach} />
      <ellipse cx={40} cy={12} rx={5} ry={3} fill={particle} transform="rotate(30 40 12)" />
      <ellipse cx={170} cy={8} rx={4} ry={2.5} fill={particle} transform="rotate(-25 170 8)" />
    </svg>
  )
}

export function HeartsCompanion({ appearance, season }: { appearance: Companion; season: Season }) {
  const t = useClock(true)
  const lift = t != null ? Math.sin(t * 1.6) * 3 : 0
  return (
    <svg viewBox="84 290 180 136" width={270} height={204} role="img" aria-label={`${companionLabel(appearance, 'happy')}, with little hearts floating above`} style={{ display: 'block' }}>
      <path d="M150 318s-9-5.5-11.5-11A6 6 0 0 1 150 300a6 6 0 0 1 11.5 7c-2.5 5.5-11.5 11-11.5 11z" fill="#C2574A" transform={`translate(0 ${lift})`} />
      <path d="M192 306s-6-3.6-7.6-7.3A4 4 0 0 1 192 294a4 4 0 0 1 7.6 4.7c-1.6 3.7-7.6 7.3-7.6 7.3z" fill="#D9622B" transform={`translate(0 ${-lift})`} />
      <CompanionArt appearance={appearance} pose="happy" season={season} />
    </svg>
  )
}

/** Reports an element's size (for mapping taps into scene units). */
export function useSize<T extends HTMLElement>() {
  const ref = useRef<T>(null)
  const [size, setSize] = useState({ w: 0, h: 0 })
  useEffect(() => {
    const el = ref.current
    if (!el) return
    const ro = new ResizeObserver(() => setSize({ w: el.clientWidth, h: el.clientHeight }))
    ro.observe(el)
    return () => ro.disconnect()
  }, [])
  return [ref, size] as const
}
