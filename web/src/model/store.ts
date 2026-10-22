// App state with localStorage persistence (the web counterpart of AppState + Store).
import { useSyncExternalStore } from 'react'
import {
  ACCESSORY_PRICE, MAX_DECORATIONS, STARTER_SEEDS, calendarSeason, refundFor, seedsFor, sessionCounts, uid,
  DECOR, DEFAULT_CAT, PRESET_TITLE,
  type Accessory, type Companion, type Decor, type DecorKind, type Letter, type Mood, type Role, type Season,
  type SessionType, type SoundChoice, type SoundMix,
} from './domain'

export type SeedReason = 'starter' | 'session' | 'dailyBonus' | 'purchaseDecor' | 'purchaseAccessory' | 'refund'
export interface SeedTx { amount: number; reason: SeedReason; date: number }

export interface Session {
  id: string; type: SessionType; minutes: number; sound: SoundChoice; startedAt: number
  completedSeconds: number; mood?: Mood
}

export interface Settings {
  role: Role
  bedtimeHour: number
  bedtimeMinute: number
  spatialAudio: boolean
  sleepTimerMinutes: number // 0 = off
  seasonOverride: Season | null
  lastSessionType: SessionType
  lastMinutes: number
  lastSound: SoundChoice
  /** Letters stay on this device so the whole flow can be tried alone. */
  simulatePartner: boolean
  /** The shared secret both phones use for letters. */
  pairCode: string | null
}

export type Route =
  | { name: 'picker' } | { name: 'sounds'; pickerMode: boolean } | { name: 'mixer'; id: string | null }
  | { name: 'decorate' } | { name: 'mailbox' } | { name: 'sendLetter' } | { name: 'sentLetters' }
  | { name: 'settings' } | { name: 'companion' } | { name: 'pairing' } | { name: 'about' }

export interface SessionConfig { id: string; type: SessionType; minutes: number; sound: SoundChoice; startedAt: number }
export interface SessionResult { config: SessionConfig; completedSeconds: number; seedsEarned: number }

export interface Persisted {
  v: 1
  settings: Settings
  hasOnboarded: boolean
  companion: Companion
  ownedAccessories: Accessory[]
  ledger: SeedTx[]
  sessions: Session[]
  decorations: Decor[]
  letters: Letter[]
  sentLetters: Letter[]
  mixes: SoundMix[]
}

export interface UI {
  path: Route[]
  activeSession: SessionConfig | null
  completedSession: SessionResult | null
  openLetterId: string | null
  toast: string | null
  /** Bumps each minute so the season and greeting refresh. */
  tick: number
}

export type State = Persisted & UI

const KEY = 'garden.v1'

export const hasCloud = () => !!(import.meta.env.VITE_SUPABASE_URL && import.meta.env.VITE_SUPABASE_ANON_KEY)

function fresh(): Persisted {
  return {
    v: 1,
    settings: {
      role: 'unpaired', bedtimeHour: 21, bedtimeMinute: 30, spatialAudio: true, sleepTimerMinutes: 30,
      seasonOverride: null, lastSessionType: 'calm', lastMinutes: 10, lastSound: { preset: 'fire' },
      simulatePartner: !hasCloud(), pairCode: null,
    },
    hasOnboarded: false,
    companion: DEFAULT_CAT,
    ownedAccessories: ['auto', 'none', 'scarf'],
    ledger: [{ amount: STARTER_SEEDS, reason: 'starter', date: Date.now() }],
    sessions: [], decorations: [], letters: [], sentLetters: [],
    mixes: [{ id: uid(), name: 'Rainy reading nook', createdAt: Date.now(), layers: [
      { layer: 'rain', volume: 70 }, { layer: 'fire', volume: 45 }, { layer: 'purr', volume: 30 },
    ] }],
  }
}

function load(): Persisted {
  try {
    const raw = localStorage.getItem(KEY)
    if (raw) {
      const p = JSON.parse(raw) as Persisted
      const f = fresh()
      return { ...f, ...p, settings: { ...f.settings, ...p.settings } }
    }
  } catch { /* storage unavailable: start fresh */ }
  return fresh()
}

let state: State = {
  ...load(),
  path: [], activeSession: null, completedSession: null, openLetterId: null, toast: null, tick: 0,
}

const listeners = new Set<() => void>()
let saveTimer: number | undefined

function persist() {
  clearTimeout(saveTimer)
  saveTimer = window.setTimeout(() => {
    const { path: _p, activeSession: _a, completedSession: _c, openLetterId: _o, toast: _t, tick: _k, ...p } = state
    try { localStorage.setItem(KEY, JSON.stringify(p)) } catch { show('Storage is full: try removing a photo letter') }
  }, 150)
}

export function getState() { return state }

export function setState(patch: Partial<State> | ((s: State) => Partial<State>)) {
  const p = typeof patch === 'function' ? patch(state) : patch
  state = { ...state, ...p }
  persist()
  listeners.forEach((l) => l())
}

export function subscribe(l: () => void) {
  listeners.add(l)
  return () => listeners.delete(l)
}

export function useApp(): State {
  return useSyncExternalStore(subscribe, getState)
}

export function updateSettings(patch: Partial<Settings>) {
  setState((s) => ({ settings: { ...s.settings, ...patch } }))
}

// MARK: Derived

export const seedBalance = (s: State = state) => s.ledger.reduce((a, t) => a + t.amount, 0)
export const season = (s: State = state): Season => s.settings.seasonOverride ?? calendarSeason()
export const isWriter = (s: State = state) => s.settings.role === 'writer' || s.settings.simulatePartner
export const unreadLetters = (s: State = state) => s.letters.filter((l) => l.deliveredAt != null && l.readAt == null)
export const owns = (a: Accessory, s: State = state) => ACCESSORY_PRICE[a] === 0 || s.ownedAccessories.includes(a)

export function soundName(choice: SoundChoice, s: State = state) {
  if ('preset' in choice) return PRESET_TITLE[choice.preset]
  return s.mixes.find((m) => m.id === choice.mix)?.name ?? 'A saved mix'
}

// MARK: Navigation and toasts

export function push(route: Route) {
  setState((s) => ({ path: [...s.path, route] }))
  history.pushState({ depth: state.path.length }, '')
}

export function pop() {
  if (state.path.length > 0) history.back()
}

export function popToRoot() {
  setState({ path: [] })
}

window.addEventListener('popstate', () => {
  if (state.path.length > 0) setState((s) => ({ path: s.path.slice(0, -1) }))
})

let toastTimer: number | undefined
export function show(message: string) {
  setState({ toast: message })
  clearTimeout(toastTimer)
  toastTimer = window.setTimeout(() => { if (state.toast === message) setState({ toast: null }) }, 2600)
}

// MARK: Seeds

function earn(amount: number, reason: SeedReason) {
  if (amount <= 0) return
  setState((s) => ({ ledger: [...s.ledger, { amount, reason, date: Date.now() }] }))
}

function spend(amount: number, reason: SeedReason) {
  if (amount < 0 || amount > seedBalance()) return false
  if (amount > 0) setState((s) => ({ ledger: [...s.ledger, { amount: -amount, reason, date: Date.now() }] }))
  return true
}

// MARK: Sessions

const sameDay = (a: number, b: number) => new Date(a).toDateString() === new Date(b).toDateString()

/** Records a finished or ended session. Returns the Complete screen's result if it counts. */
export function recordSession(config: SessionConfig, completedSeconds: number): SessionResult | null {
  const session: Session = { ...config, completedSeconds }
  const counts = sessionCounts(completedSeconds, config.minutes)
  const earlierToday = state.sessions.some((p) => sessionCounts(p.completedSeconds, p.minutes) && sameDay(p.startedAt, config.startedAt))
  setState((s) => ({ sessions: [...s.sessions, session] }))
  if (!counts) return null
  const seeds = seedsFor(completedSeconds)
  const bonus = earlierToday ? 0 : 1
  earn(seeds, 'session')
  earn(bonus, 'dailyBonus')
  return { config, completedSeconds, seedsEarned: seeds + bonus }
}

export function setMood(mood: Mood, sessionId: string) {
  setState((s) => ({ sessions: s.sessions.map((x) => (x.id === sessionId ? { ...x, mood } : x)) }))
}

// MARK: Decorations and accessories

export function buyDecor(kind: DecorKind, x: number, y: number) {
  if (state.decorations.length >= MAX_DECORATIONS || !spend(DECOR[kind].price, 'purchaseDecor')) return false
  setState((s) => ({ decorations: [...s.decorations, { id: uid(), kind, x, y }] }))
  return true
}

export function moveDecor(id: string, x: number, y: number) {
  setState((s) => ({ decorations: s.decorations.map((d) => (d.id === id ? { ...d, x, y } : d)) }))
}

export function removeDecor(id: string) {
  const item = state.decorations.find((d) => d.id === id)
  if (!item) return
  setState((s) => ({ decorations: s.decorations.filter((d) => d.id !== id) }))
  earn(refundFor(item.kind), 'refund')
}

export function buyAccessory(a: Accessory) {
  if (owns(a)) return true
  if (!spend(ACCESSORY_PRICE[a], 'purchaseAccessory')) return false
  setState((s) => ({ ownedAccessories: [...s.ownedAccessories, a] }))
  return true
}

// Keep the season and greeting fresh while the app is open.
window.setInterval(() => setState((s) => ({ tick: s.tick + 1 })), 60_000)
