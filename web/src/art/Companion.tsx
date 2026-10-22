// Cats and dogs on the shared 180×126 canvas (viewBox "84 300 180 126"), ported from pets.py.
import { C, PALETTES, resolveAccessory, type Accessory, type Companion as CompanionT, type Pose, type Season, type Species } from '../model/domain'

interface CatCoat {
  id: string; name: string; base: string; innerEar: string; muzzle: string; nose: string
  stripe?: string; outline?: string; faceInk?: string; patch?: 'tuxedo' | [string, string]
}
interface DogCoat {
  id: string; name: string; base: string; shade: string; ear: string; earLine: string; muzzle: string; nose: string
  outline?: string; faceInk?: string
}

export const CAT_COATS: CatCoat[] = [
  { id: 'ginger', name: 'Ginger', base: '#E8A060', innerEar: '#F3C9A0', muzzle: '#F8E3CC', nose: '#C2574A', stripe: '#C97C3E' },
  { id: 'grey-tabby', name: 'Grey tabby', base: '#A9A6AD', innerEar: '#E6C9CC', muzzle: '#ECE8EC', nose: '#C98A93', stripe: '#7D7A84' },
  { id: 'black', name: 'Black', base: '#3E3633', innerEar: '#7A5F5A', muzzle: '#5A4F4B', nose: '#C98A93', faceInk: '#E9DCCD' },
  { id: 'snow-white', name: 'Snow white', base: '#F7F1EA', innerEar: '#F2CFCF', muzzle: '#FFFFFF', nose: '#E59AA5', outline: '#E3D6C8' },
  { id: 'calico', name: 'Calico', base: '#F7F1EA', innerEar: '#F2CFCF', muzzle: '#FFFFFF', nose: '#E59AA5', outline: '#E3D6C8', patch: ['#E8A060', '#3E3633'] },
  { id: 'tuxedo', name: 'Tuxedo', base: '#3E3633', innerEar: '#7A5F5A', muzzle: '#F7F1EA', nose: '#E59AA5', faceInk: '#E9DCCD', patch: 'tuxedo' },
]

export const DOG_COATS: DogCoat[] = [
  { id: 'cream-golden', name: 'Cream golden', base: '#F5E8CF', shade: '#EAD7B2', ear: '#E8CFA4', earLine: '#D9BC8C', muzzle: '#FCF6EA', nose: '#3B2A20', outline: '#E3CFAE' },
  { id: 'classic-golden', name: 'Golden', base: '#E2AE63', shade: '#C98F45', ear: '#C98F45', earLine: '#AE7633', muzzle: '#F0CB8E', nose: '#3B2A20' },
  { id: 'black-lab', name: 'Black lab', base: '#3A3330', shade: '#2B2523', ear: '#2B2523', earLine: '#1F1A18', muzzle: '#4A413D', nose: '#1A1514', faceInk: '#E9DCCD' },
]

export const coatOptions = (s: Species) =>
  (s === 'cat' ? CAT_COATS : DOG_COATS).map((c) => ({ id: c.id, name: c.name, swatch: c.base }))

export const coatName = (id: string, s: Species) => coatOptions(s).find((c) => c.id === id)?.name ?? id

const R = { strokeLinecap: 'round' as const, strokeLinejoin: 'round' as const, fill: 'none' }

function Face({ species, pose, ink }: { species: Species; pose: Pose; ink: string }) {
  const [l, r, y] = species === 'cat' ? [119, 139, 366] : [119, 137, 362]
  const line = { ...R, stroke: ink, strokeWidth: 2.2 }
  return (
    <>
      {pose === 'sleeping' && <><path d={`M${l} ${y} q5 4 10 0`} {...line} /><path d={`M${r} ${y} q5 4 10 0`} {...line} /></>}
      {pose === 'happy' && <><path d={`M${l} ${y + 2} q5 -4 10 0`} {...line} /><path d={`M${r} ${y + 2} q5 -4 10 0`} {...line} /></>}
      {pose === 'awake' && <>
        <circle cx={l + 5} cy={y} r={3.4} fill={ink} /><circle cx={r + 5} cy={y} r={3.4} fill={ink} />
        <circle cx={l + 6} cy={y - 1} r={1} fill="#fff" /><circle cx={r + 6} cy={y - 1} r={1} fill="#fff" />
      </>}
      {pose !== 'sleeping' && (species === 'cat'
        ? <path d="M130 380 q4 3 8 0" {...R} stroke={ink} strokeWidth={1.6} />
        : <path d="M110 382 q3 7 7 1" fill="#E58A8F" stroke="#C2574A" strokeWidth={1} strokeLinecap="round" />)}
    </>
  )
}

function AccessoryArt({ species, accessory, color }: { species: Species; accessory: Accessory; color: string }) {
  const cat = species === 'cat'
  switch (accessory) {
    case 'scarf':
      return cat
        ? <><path d="M112 386 Q 134 400 160 388 L160 396 Q 134 408 112 394 Z" fill={color} /><rect x={148} y={392} width={10} height={20} rx={3} fill={color} /></>
        : <><path d="M122 388 Q 146 400 170 389 L170 397 Q 146 409 122 396 Z" fill={color} /><rect x={158} y={394} width={10} height={18} rx={3} fill={color} /></>
    case 'bandana':
      return <path d={cat ? 'M114 388 Q 136 398 158 389 L 144 408 Z' : 'M126 389 Q 150 398 170 390 L 158 410 Z'} fill={color} />
    case 'beanie':
      return cat
        ? <><path d="M111 352 Q 113 326 136 324 Q 158 326 160 350 Z" fill={color} /><rect x={109} y={346} width={53} height={8} rx={4} fill={C.cream} opacity={0.9} /><circle cx={136} cy={322} r={6} fill={C.cream} /></>
        : <><path d="M114 352 Q 116 326 140 324 Q 164 326 166 350 Z" fill={color} /><rect x={112} y={346} width={56} height={8} rx={4} fill={C.cream} opacity={0.9} /><circle cx={140} cy={322} r={6} fill={C.cream} /></>
    case 'flower-crown': {
      const x0 = cat ? 116 : 120
      const flowers: [number, number, string][] = [[0, 0, '#F2B5C4'], [10, -6, '#F7D35E'], [20, -8, '#FFFFFF'], [30, -6, '#F2B5C4'], [40, -2, '#F7D35E']]
      return <>
        <path d={`M${x0} 346 Q ${x0 + 20} 334 ${x0 + 40} 343`} {...R} stroke={C.seedGreen} strokeWidth={2.5} />
        {flowers.map(([dx, dy, hex], i) => <g key={i}><circle cx={x0 + dx} cy={346 + dy} r={4.2} fill={hex} /><circle cx={x0 + dx} cy={346 + dy} r={1.4} fill="#E8A060" /></g>)}
      </>
    }
    case 'bow': {
      const [x, y] = cat ? [153, 340] : [124, 344]
      return <><path d={`M${x} ${y} l-9 -6 v12 z`} fill={color} /><path d={`M${x} ${y} l9 -6 v12 z`} fill={color} /><circle cx={x} cy={y} r={3} fill={color} /></>
    }
    default:
      return null
  }
}

function Cat({ c, pose, accessory, color, cushion }: { c: CatCoat; pose: Pose; accessory: Accessory; color: string; cushion: string }) {
  const tail = 'M214 392 Q 252 388 240 366 Q 230 354 214 364'
  const outlined = c.outline ? { stroke: c.outline, strokeWidth: 1.5 } : {}
  const paws = c.patch === 'tuxedo' ? '#F7F1EA' : c.muzzle
  const calico = Array.isArray(c.patch) ? c.patch : null
  return (
    <>
      <ellipse cx={172} cy={402} rx={80} ry={20} fill={cushion} />
      {c.outline && <path d={tail} {...R} stroke={c.outline} strokeWidth={15} />}
      <path d={tail} {...R} stroke={c.base} strokeWidth={12} />
      <ellipse cx={180} cy={376} rx={54} ry={30} fill={c.base} {...outlined} />
      {calico && <>
        <ellipse cx={196} cy={364} rx={18} ry={12} fill={calico[0]} />
        <ellipse cx={168} cy={358} rx={10} ry={8} fill={calico[1]} />
        <path d="M216 392 Q 252 388 240 366" {...R} stroke={calico[0]} strokeWidth={12} />
      </>}
      {c.stripe && ['M172 350 q6 10 0 20', 'M192 349 q6 10 0 20', 'M211 355 q5 8 0 16'].map((d) =>
        <path key={d} d={d} {...R} stroke={c.stripe} strokeWidth={5} />)}
      {c.patch === 'tuxedo' && <ellipse cx={152} cy={388} rx={16} ry={10} fill="#F7F1EA" />}
      <polygon points="113,354 117,328 135,346" fill={c.base} />
      <polygon points="139,344 155,326 157,352" fill={c.base} />
      <polygon points="118,348 120,336 129,345" fill={c.innerEar} />
      <polygon points="144,343 152,334 153,348" fill={c.innerEar} />
      <circle cx={135} cy={368} r={26} fill={c.base} {...outlined} />
      {calico && <ellipse cx={147} cy={354} rx={10} ry={8} fill={calico[0]} />}
      <ellipse cx={134} cy={379} rx={12} ry={8} fill={c.muzzle} />
      <Face species="cat" pose={pose} ink={c.faceInk ?? C.ink} />
      <polygon points="131,374 137,374 134,378" fill={c.nose} />
      <AccessoryArt species="cat" accessory={accessory} color={color} />
      <ellipse cx={160} cy={402} rx={12} ry={7} fill={paws} />
      <ellipse cx={184} cy={404} rx={12} ry={7} fill={paws} />
    </>
  )
}

function Dog({ c, pose, accessory, color, cushion }: { c: DogCoat; pose: Pose; accessory: Accessory; color: string; cushion: string }) {
  const outlined = c.outline ? { stroke: c.outline, strokeWidth: 1.5 } : {}
  return (
    <>
      <ellipse cx={172} cy={402} rx={80} ry={20} fill={cushion} />
      <path d="M214 384 C 238 388 256 372 250 350 C 247 340 238 336 231 342 C 228 346 230 350 234 352 C 238 362 232 372 214 372 Z" fill={c.ear} />
      <ellipse cx={184} cy={376} rx={56} ry={29} fill={c.base} {...outlined} />
      <path d="M156 352 q8 -6 16 -2 q8 -6 17 -1 q9 -5 17 1 q8 -3 14 4" {...R} stroke={c.shade} strokeWidth={3} />
      <path d="M150 390 q30 10 66 0" {...R} stroke={c.shade} strokeWidth={3} />
      <path d="M156 346 Q 172 346 172 364 Q 172 384 162 388 Q 154 382 153 364 Z" fill={c.ear} />
      <ellipse cx={139} cy={366} rx={29} ry={26} fill={c.base} {...outlined} />
      <ellipse cx={117} cy={378} rx={17} ry={11} fill={c.muzzle} />
      <ellipse cx={103} cy={374} rx={5.5} ry={4.2} fill={c.nose} />
      <ellipse cx={101.5} cy={372.6} rx={1.6} ry={1} fill="#fff" opacity={0.7} />
      <path d="M104 379 q6 5 13 2" {...R} stroke={C.ink} strokeWidth={1.6} />
      <Face species="dog" pose={pose} ink={c.faceInk ?? C.ink} />
      <path d="M124 352 q4 -3 8 0" {...R} stroke={c.shade} strokeWidth={2} />
      <path d="M160 347 Q 176 351 174 371 Q 172 389 161 391 Q 152 385 152 367 Q 152 351 160 347 Z" fill={c.ear} />
      <path d="M158 359 q4 12 2 26" {...R} stroke={c.earLine} strokeWidth={2} />
      <AccessoryArt species="dog" accessory={accessory} color={color} />
      <ellipse cx={122} cy={398} rx={14} ry={7} fill={c.muzzle} />
      <ellipse cx={150} cy={404} rx={13} ry={7} fill={c.muzzle} />
      <path d="M115 398 v3 M121 399 v3" {...R} stroke={c.shade} strokeWidth={1.4} />
    </>
  )
}

/** The companion's SVG elements in canvas coordinates (for embedding in a scene). */
export function CompanionArt({ appearance, pose, season, accessory, cushion }: {
  appearance: CompanionT; pose: Pose; season: Season; accessory?: Accessory; cushion?: string
}) {
  const p = PALETTES[season]
  const acc = resolveAccessory(accessory ?? appearance.accessory, season)
  const color = appearance.accessoryColor ?? p.accent
  const cush = cushion ?? p.cushion
  if (appearance.species === 'cat') {
    const c = CAT_COATS.find((x) => x.id === appearance.coat) ?? CAT_COATS[0]
    return <Cat c={c} pose={pose} accessory={acc} color={color} cushion={cush} />
  }
  const c = DOG_COATS.find((x) => x.id === appearance.coat) ?? DOG_COATS[0]
  return <Dog c={c} pose={pose} accessory={acc} color={color} cushion={cush} />
}

export function companionLabel(a: CompanionT, pose: Pose) {
  const coat = coatName(a.coat, a.species).toLowerCase()
  const state = pose === 'sleeping' ? 'is asleep on a cushion' : pose === 'awake' ? 'is awake on a cushion' : 'is happy on a cushion'
  return `${a.name || 'Your companion'}, your ${coat} ${a.species}, ${state}`
}

/** The companion on its cushion as a standalone picture. */
export function CompanionView({ appearance, pose = 'sleeping', season, accessory, width, height, label }: {
  appearance: CompanionT; pose?: Pose; season: Season; accessory?: Accessory; width?: number | string; height?: number | string; label?: string | null
}) {
  return (
    <svg viewBox="84 300 180 126" width={width} height={height} role={label === null ? undefined : 'img'}
      aria-hidden={label === null ? true : undefined} aria-label={label === null ? undefined : label ?? companionLabel(appearance, pose)}
      style={{ display: 'block', overflow: 'visible' }}>
      <CompanionArt appearance={appearance} pose={pose} season={season} accessory={accessory} />
    </svg>
  )
}
