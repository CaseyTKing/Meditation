// Domain types and constants, ported from Garden/Models and Garden/Services.

export type Season = 'autumn' | 'winter' | 'spring' | 'summer'
export const SEASONS: Season[] = ['autumn', 'winter', 'spring', 'summer']

export type Species = 'cat' | 'dog'
export type Pose = 'sleeping' | 'awake' | 'happy'
export type SessionType = 'calm' | 'sleep' | 'breathe'
export type BreathPhase = 'inhale' | 'hold' | 'exhale' | 'holdOut'
export type Mood = 'sleepy' | 'calm' | 'lighter' | 'same' | 'restless'
export type SoundLayer = 'rain' | 'fire' | 'forest' | 'ocean' | 'leaves' | 'crickets' | 'purr' | 'wind' | 'snoring'
export type DeliveryRule = 'now' | 'afterNextSession' | 'bedtime' | 'date'
export type SealColor = 'clay' | 'sage' | 'sky' | 'blush'
export type Accessory = 'auto' | 'none' | 'scarf' | 'bandana' | 'beanie' | 'bow' | 'flower-crown'
export type DecorKind = 'sunflower' | 'toadstool' | 'lantern' | 'pond' | 'bench' | 'pumpkin' | 'snowman' | 'tulip' | 'watermelon'
export type DecorCategory = 'all' | 'flowers' | 'lights' | 'seasonal'
export type Role = 'unpaired' | 'listener' | 'writer'

export const cap = (s: string) => s.charAt(0).toUpperCase() + s.slice(1)

// MARK: Seasons

export function calendarSeason(date = new Date()): Season {
  const m = date.getMonth() + 1
  if (m >= 3 && m <= 5) return 'spring'
  if (m >= 6 && m <= 8) return 'summer'
  if (m >= 9 && m <= 11) return 'autumn'
  return 'winter'
}

export const SEASON_SUBTITLE: Record<Season, string> = {
  autumn: 'The leaves are falling softly',
  winter: 'Snow is settling on the garden',
  spring: 'Something is blooming',
  summer: 'Warm grass, slow breaths',
}

export interface Palette {
  sky: string; sun: string; hillFar: string; ground: string; leaf: string; leafDark: string
  trunk: string; decor: string; particle: string; accent: string; cushion: string
}

export const PALETTES: Record<Season, Palette> = {
  autumn: { sky: '#F4D8C2', sun: '#F6B98A', hillFar: '#D9A47E', ground: '#C98B64', leaf: '#D9622B', leafDark: '#B5481F',
    trunk: '#6B4330', decor: '#E07B39', particle: '#D9622B', accent: '#8C3B2B', cushion: '#EBD0B2' },
  winter: { sky: '#DCE6EE', sun: '#F4F1E8', hillFar: '#B9C9D6', ground: '#EEF2F5', leaf: '#6E8F82', leafDark: '#557568',
    trunk: '#5A4436', decor: '#C9D6E0', particle: '#FFFFFF', accent: '#3D5A80', cushion: '#C7D3DD' },
  spring: { sky: '#E4EFD9', sun: '#FBE6A2', hillFar: '#B7D3A0', ground: '#9CC487', leaf: '#F2B5C4', leafDark: '#E08FA5',
    trunk: '#6B4F3A', decor: '#F7D35E', particle: '#F2B5C4', accent: '#3F6E44', cushion: '#F6E3C9' },
  summer: { sky: '#CFE6F2', sun: '#FFD66B', hillFar: '#9DCB8A', ground: '#7DB86A', leaf: '#4E9A4A', leafDark: '#3A7D3A',
    trunk: '#6B4F3A', decor: '#F2885A', particle: '#FFE9A8', accent: '#B5482E', cushion: '#F7E1B5' },
}

// MARK: Colours

export const C = {
  cream: '#FBF5EE', ink: '#3B2A20', inkMuted: '#6B5446', clay: '#8C3B2B', sand: '#F1E6DA', line: '#EADFD2',
  lineStrong: '#D9C7B4', card: '#FFFFFF', peach: '#F4D8C2', night: '#2E2420', nightRaised: '#43352F',
  nightTrack: '#4A3A33', nightText: '#CDBBA9', glow: '#F6B98A', placeholder: '#A8968A', paper: '#FFFDF8',
  seedGreen: '#6B8F4E', successBg: '#E4EDD8', successText: '#3E5A2B', sliderTrack: '#E6DAD0',
  lavender: '#E3DDEB', sage: '#DDE7CF', rainTile: '#DCE6EE', oceanTile: '#CFE6F2', leavesTile: '#F2DCC4',
}

export const SEALS: { id: SealColor; hex: string; label: string }[] = [
  { id: 'clay', hex: '#8C3B2B', label: 'Clay' },
  { id: 'sage', hex: '#5E8C61', label: 'Sage' },
  { id: 'sky', hex: '#3D5A80', label: 'Sky' },
  { id: 'blush', hex: '#E08FA5', label: 'Blush' },
]
export const sealHex = (s: SealColor) => SEALS.find((x) => x.id === s)!.hex

// MARK: Sessions

export const SESSION_TYPES: SessionType[] = ['calm', 'sleep', 'breathe']

export function sessionSubtitle(t: SessionType, species: Species) {
  if (t === 'calm') return 'Settle a busy mind'
  if (t === 'sleep') return species === 'cat' ? 'Drift off with the cat' : 'Drift off with the pup'
  return 'Slow breaths, nothing else'
}

export const SESSION_TINT: Record<SessionType, string> = { calm: C.peach, sleep: C.lavender, breathe: C.sage }
export const SESSION_ADJ: Record<SessionType, string> = { calm: 'calm', sleep: 'sleepy', breathe: 'slow' }

export const BREATH_PATTERN: Record<SessionType, [BreathPhase, number][]> = {
  calm: [['inhale', 4], ['hold', 2], ['exhale', 6]],
  sleep: [['inhale', 4], ['hold', 7], ['exhale', 8]],
  breathe: [['inhale', 4], ['hold', 4], ['exhale', 4], ['holdOut', 4]],
}

export const BREATH_PROMPT: Record<BreathPhase, string> = {
  inhale: 'Breathe in…', hold: 'Hold…', exhale: 'Breathe out…', holdOut: 'Hold…',
}

/** The breath phase and circle scale (0.92–1.0) at time t. */
export function breathAt(t: number, pattern: [BreathPhase, number][]): [BreathPhase, number] {
  const cycle = pattern.reduce((a, [, s]) => a + s, 0)
  let x = t % cycle
  for (const [phase, secs] of pattern) {
    if (x < secs) {
      const eased = (1 - Math.cos((x / secs) * Math.PI)) / 2
      const scale = phase === 'inhale' ? 0.92 + 0.08 * eased : phase === 'hold' ? 1 : phase === 'exhale' ? 1 - 0.08 * eased : 0.92
      return [phase, scale]
    }
    x -= secs
  }
  return [pattern[0][0], 0.92]
}

export const MOODS: { id: Mood; title: string }[] = [
  { id: 'sleepy', title: 'Sleepy' }, { id: 'calm', title: 'Calm' }, { id: 'lighter', title: 'Lighter' },
  { id: 'same', title: 'The same' }, { id: 'restless', title: 'Still restless' },
]

export const clock = (seconds: number) => {
  const s = Math.floor(seconds)
  return `${Math.floor(s / 60)}:${String(s % 60).padStart(2, '0')}`
}

// MARK: Sounds

export const PRESETS: SoundLayer[] = ['rain', 'fire', 'forest', 'ocean', 'leaves', 'crickets']

export const mixableLayers = (species: Species): SoundLayer[] =>
  ['rain', 'fire', 'forest', 'ocean', 'leaves', 'crickets', species === 'cat' ? 'purr' : 'snoring', 'wind']

export const LAYER_TITLE: Record<SoundLayer, string> = {
  rain: 'Rain', fire: 'Crackling fire', forest: 'Forest', ocean: 'Ocean waves', leaves: 'Crunchy leaves',
  crickets: 'Crickets', purr: 'Cat purring', wind: 'Soft wind', snoring: 'Soft snoring',
}

export const PRESET_TITLE: Record<SoundLayer, string> = {
  ...LAYER_TITLE, rain: 'Rain on the window', forest: 'Autumn forest', crickets: 'Night crickets',
}

export const SHORT_TITLE: Record<SoundLayer, string> = {
  ...LAYER_TITLE, fire: 'Fire', ocean: 'Ocean', leaves: 'Leaves',
}

export const LAYER_TILE: Record<SoundLayer, string> = {
  rain: C.rainTile, fire: C.peach, forest: C.sage, ocean: C.oceanTile, leaves: C.leavesTile, purr: C.leavesTile,
  snoring: C.leavesTile, crickets: C.ink, wind: C.successBg,
}

export const DEFAULT_VOLUME: Partial<Record<SoundLayer, number>> = { rain: 70, fire: 45, purr: 30, snoring: 30, wind: 20 }
export const defaultVolume = (l: SoundLayer) => DEFAULT_VOLUME[l] ?? 50

export interface MixLayer { layer: SoundLayer; volume: number }
export interface SoundMix { id: string; name: string; layers: MixLayer[]; createdAt: number }
export type SoundChoice = { preset: SoundLayer } | { mix: string }

export const sameChoice = (a: SoundChoice | null | undefined, b: SoundChoice | null | undefined) =>
  !!a && !!b && ('preset' in a ? 'preset' in b && a.preset === b.preset : 'mix' in b && a.mix === b.mix)

export const mixSubtitle = (m: SoundMix) => m.layers.map((l) => SHORT_TITLE[l.layer]).join(' · ')

/** A preset plays one layer at 80; a mix plays its saved layers. */
export function choiceLayers(choice: SoundChoice, mixes: SoundMix[]): MixLayer[] {
  if ('preset' in choice) return [{ layer: choice.preset, volume: 80 }]
  return mixes.find((m) => m.id === choice.mix)?.layers ?? [{ layer: 'rain', volume: 80 }]
}

// MARK: Seeds

export const STARTER_SEEDS = 5
export const MAX_DECORATIONS = 30

/** 1 seed per 3 minutes completed, rounded up (3→1, 5→2, 10→4, 15→5, 20→7). */
export function seedsFor(completedSeconds: number) {
  const minutes = Math.floor(completedSeconds / 60)
  return minutes <= 0 ? 0 : Math.ceil(minutes / 3)
}

/** A session counts when at least half its length was completed. */
export const sessionCounts = (completedSeconds: number, minutes: number) => completedSeconds >= (minutes * 60) / 2

// MARK: Companion

export const ACCESSORIES: Accessory[] = ['auto', 'none', 'scarf', 'bandana', 'beanie', 'bow', 'flower-crown']
export const ACCESSORY_TITLE: Record<Accessory, string> = {
  auto: 'Auto', none: 'None', scarf: 'Scarf', bandana: 'Bandana', beanie: 'Beanie', bow: 'Bow', 'flower-crown': 'Flower crown',
}
export const ACCESSORY_PRICE: Record<Accessory, number> = {
  auto: 0, none: 0, scarf: 0, bandana: 3, bow: 3, beanie: 4, 'flower-crown': 5,
}
const SEASONAL_ACCESSORY: Record<Season, Accessory> = { autumn: 'scarf', winter: 'beanie', spring: 'flower-crown', summer: 'bandana' }
export const resolveAccessory = (a: Accessory, s: Season) => (a === 'auto' ? SEASONAL_ACCESSORY[s] : a)

export interface Companion {
  species: Species
  coat: string
  accessory: Accessory
  accessoryColor: string | null // hex; null = season accent
  name: string
}

export const DEFAULT_COAT: Record<Species, string> = { cat: 'ginger', dog: 'cream-golden' }
export const DEFAULT_CAT: Companion = { species: 'cat', coat: 'ginger', accessory: 'auto', accessoryColor: null, name: 'Biscuit' }
export const DEFAULT_DOG: Companion = { species: 'dog', coat: 'cream-golden', accessory: 'auto', accessoryColor: null, name: 'Honey' }
export const namePlaceholder = (s: Species) => (s === 'cat' ? 'Biscuit' : 'Honey')

// MARK: Decorations

export interface Decor { id: string; kind: DecorKind; x: number; y: number }

export const DECOR: Record<DecorKind, { name: string; price: number; category: DecorCategory | null; season: Season | null; groundY: number; scale: number }> = {
  sunflower: { name: 'Sunflower', price: 3, category: 'flowers', season: null, groundY: 44, scale: 1 },
  toadstool: { name: 'Toadstool', price: 2, category: 'flowers', season: null, groundY: 41, scale: 1.05 },
  lantern: { name: 'Lantern', price: 5, category: 'lights', season: null, groundY: 44, scale: 1.05 },
  pond: { name: 'Little pond', price: 12, category: null, season: null, groundY: 39, scale: 1.5 },
  bench: { name: 'Bench', price: 8, category: null, season: null, groundY: 41, scale: 1.2 },
  pumpkin: { name: 'Pumpkin', price: 4, category: 'seasonal', season: 'autumn', groundY: 41, scale: 1.05 },
  snowman: { name: 'Snowman', price: 6, category: 'seasonal', season: 'winter', groundY: 44, scale: 1.05 },
  tulip: { name: 'Tulip', price: 3, category: 'seasonal', season: 'spring', groundY: 44, scale: 1 },
  watermelon: { name: 'Watermelon', price: 4, category: 'seasonal', season: 'summer', groundY: 45, scale: 1.05 },
}
export const SHOP_ORDER: DecorKind[] = ['sunflower', 'lantern', 'pond', 'pumpkin', 'toadstool', 'bench', 'snowman', 'tulip', 'watermelon']
export const refundFor = (k: DecorKind) => Math.floor(DECOR[k].price / 2)

// MARK: Letters

export const DELIVERY_RULES: { id: DeliveryRule; title: string }[] = [
  { id: 'now', title: 'Right now' },
  { id: 'afterNextSession', title: 'After her next session' },
  { id: 'bedtime', title: 'Tonight at bedtime' },
  { id: 'date', title: 'Pick a date' },
]

export interface Letter {
  id: string
  title: string
  body: string
  photo: string | null // data URL
  seal: SealColor
  signOff: string
  rule: DeliveryRule
  deliverAt: number | null
  createdAt: number
  deliveredAt: number | null
  readAt: number | null
  heartedAt: number | null
}

export const isUnread = (l: Letter) => l.deliveredAt != null && l.readAt == null

const DAY = 86_400_000
const startOfDay = (t: number) => { const d = new Date(t); d.setHours(0, 0, 0, 0); return d.getTime() }

/** "Today", "Yesterday", "2 days ago", "Last week", "3 weeks ago", then a date. */
export function relativeDay(t: number, now = Date.now()) {
  const days = Math.round((startOfDay(now) - startOfDay(t)) / DAY)
  if (days < 1) return 'Today'
  if (days === 1) return 'Yesterday'
  if (days < 7) return `${days} days ago`
  if (days < 14) return 'Last week'
  if (days < 35) return `${Math.floor(days / 7)} weeks ago`
  return new Date(t).toLocaleDateString(undefined, { day: 'numeric', month: 'long' })
}

export function arrivalCaption(l: Letter) {
  if (l.rule === 'afterNextSession') return 'Arrived after your session'
  if (l.rule === 'bedtime') return 'Arrived at bedtime'
  const d = new Date(l.deliveredAt ?? l.createdAt)
  return `Arrived ${d.toLocaleDateString(undefined, { weekday: 'long', day: 'numeric', month: 'long' })}`
}

/** When a letter fetched at `fetchedAt` is revealed; null = after her next session. */
export function deliverAt(rule: DeliveryRule, date: number | null, fetchedAt: number, bedtime: [number, number]): number | null {
  switch (rule) {
    case 'now': return fetchedAt
    case 'date': return date ?? fetchedAt
    case 'bedtime': {
      const d = new Date(fetchedAt)
      d.setHours(bedtime[0], bedtime[1], 0, 0)
      return Math.max(d.getTime(), fetchedAt)
    }
    case 'afterNextSession': return null
  }
}

export function isDue(l: Letter, now: number, sessionJustCompleted: boolean) {
  if (l.deliveredAt != null) return false
  if (l.rule === 'afterNextSession') return sessionJustCompleted
  return l.deliverAt != null && l.deliverAt <= now
}

// MARK: Greetings

export function greeting(d = new Date()) {
  const h = d.getHours()
  if (h >= 5 && h < 12) return 'Good morning'
  if (h >= 12 && h < 17) return 'Good afternoon'
  if (h >= 17 && h < 22) return 'Good evening'
  return 'Good night'
}

export function need(d = new Date()) {
  const h = d.getHours()
  if (h >= 5 && h < 12) return 'What do you need this morning?'
  if (h >= 12 && h < 17) return 'What do you need this afternoon?'
  return 'What do you need tonight?'
}

export const uid = () => crypto.randomUUID()
