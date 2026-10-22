// Sends, receives and reveals letters (port of LetterService.swift). In test mode both people
// are this device; otherwise letters travel through Supabase, keyed by a shared pair code.
import { createClient, type SupabaseClient } from '@supabase/supabase-js'
import { deliverAt, isDue, type Letter } from '../model/domain'
import { getState, hasCloud, setState, show, updateSettings } from '../model/store'

let client: SupabaseClient | null = null
function db() {
  if (!client) client = createClient(import.meta.env.VITE_SUPABASE_URL, import.meta.env.VITE_SUPABASE_ANON_KEY, {
    auth: { persistSession: false },
  })
  return client
}

const usesCloud = () => {
  const s = getState().settings
  return hasCloud() && !s.simulatePartner && !!s.pairCode
}

// MARK: Rows

interface Row {
  id: string; title: string; body: string; photo: string | null; seal: string; sign_off: string; rule: string
  deliver_at: string | null; created_at: string; delivered_at: string | null; read_at: string | null; hearted_at: string | null
}

const ms = (s: string | null) => (s ? Date.parse(s) : null)
const iso = (n: number | null) => (n != null ? new Date(n).toISOString() : null)

const fromRow = (r: Row): Letter => ({
  id: r.id, title: r.title, body: r.body, photo: r.photo, seal: r.seal as Letter['seal'], signOff: r.sign_off,
  rule: r.rule as Letter['rule'], deliverAt: ms(r.deliver_at), createdAt: ms(r.created_at) ?? Date.now(),
  deliveredAt: ms(r.delivered_at), readAt: ms(r.read_at), heartedAt: ms(r.hearted_at),
})

async function rpc<T>(fn: string, args: Record<string, unknown>): Promise<T> {
  const { data, error } = await db().rpc(fn, args)
  if (error) throw new Error(error.message)
  return data as T
}

// MARK: Pairing

/** Twelve characters without look-alikes, shown as XXXX-XXXX-XXXX. */
export function newPairCode() {
  const alphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789'
  const bytes = crypto.getRandomValues(new Uint8Array(12))
  const raw = Array.from(bytes, (b) => alphabet[b % alphabet.length]).join('')
  return `${raw.slice(0, 4)}-${raw.slice(4, 8)}-${raw.slice(8)}`
}

export const normaliseCode = (code: string) => {
  const raw = code.toUpperCase().replace(/[^A-Z0-9]/g, '')
  return raw.length === 12 ? `${raw.slice(0, 4)}-${raw.slice(4, 8)}-${raw.slice(8)}` : null
}

export async function becomeWriter() {
  const code = getState().settings.pairCode ?? newPairCode()
  await rpc('create_pair', { p_code: code })
  updateSettings({ role: 'writer', pairCode: code, simulatePartner: false })
  return code
}

export async function joinAsListener(input: string) {
  const code = normaliseCode(input)
  if (!code) throw new Error("That code doesn't look right. It has 12 letters and numbers.")
  const ok = await rpc<boolean>('pair_exists', { p_code: code })
  if (!ok) throw new Error("Couldn't find that code. Check it with your partner.")
  updateSettings({ role: 'listener', pairCode: code, simulatePartner: false })
  await refresh()
}

// MARK: Writer

/** Downscales a photo to at most 1200 px as a JPEG data URL. */
export async function scalePhoto(file: File): Promise<string> {
  const bitmap = await createImageBitmap(file)
  const s = Math.min(1, 1200 / Math.max(bitmap.width, bitmap.height))
  const canvas = document.createElement('canvas')
  canvas.width = Math.round(bitmap.width * s)
  canvas.height = Math.round(bitmap.height * s)
  canvas.getContext('2d')!.drawImage(bitmap, 0, 0, canvas.width, canvas.height)
  return canvas.toDataURL('image/jpeg', 0.8)
}

export async function send(letter: Letter) {
  letter = { ...letter, createdAt: Date.now() }
  if (!usesCloud()) {
    setState((s) => ({ sentLetters: [...s.sentLetters, letter] }))
    receive([letter])
    return
  }
  if (getState().settings.role !== 'writer') throw new Error('Pair with your partner first, in Settings')
  await rpc('send_letter', {
    p_code: getState().settings.pairCode,
    p_letter: {
      id: letter.id, title: letter.title, body: letter.body, photo: letter.photo, seal: letter.seal,
      sign_off: letter.signOff, rule: letter.rule, deliver_at: iso(letter.deliverAt),
    },
  })
  setState((s) => ({ sentLetters: [...s.sentLetters, letter] }))
}

// MARK: Listener

function bedtime(): [number, number] {
  const s = getState().settings
  return [s.bedtimeHour, s.bedtimeMinute]
}

/** Adds newly fetched letters and works out when each is revealed. */
export function receive(incoming: Letter[], now = Date.now()) {
  const known = new Set(getState().letters.map((l) => l.id))
  const added = incoming.filter((l) => !known.has(l.id)).map((l) => ({
    ...l,
    // A letter already revealed (e.g. on a reinstall) keeps its states.
    deliverAt: l.deliveredAt != null ? l.deliveredAt : deliverAt(l.rule, l.deliverAt, now, bedtime()),
  }))
  if (added.length) setState((s) => ({ letters: [...s.letters, ...added] }))
  deliverDue(now)
}

/** Reveals letters whose time has come. Returns those just delivered. */
export function deliverDue(now = Date.now(), sessionJustCompleted = false) {
  const due = getState().letters.filter((l) => isDue(l, now, sessionJustCompleted))
  if (due.length) {
    const ids = new Set(due.map((l) => l.id))
    setState((s) => ({ letters: s.letters.map((l) => (ids.has(l.id) ? { ...l, deliveredAt: now } : l)) }))
    due.forEach((l) => report({ ...l, deliveredAt: now }))
  }
  scheduleNextDelivery(now)
  return due
}

/** "After her next session" letters arrive now. */
export const sessionCompleted = () => deliverDue(Date.now(), true)

export function markRead(id: string) {
  const l = getState().letters.find((x) => x.id === id)
  if (!l || l.readAt != null) return
  const updated = { ...l, readAt: Date.now() }
  setState((s) => ({ letters: s.letters.map((x) => (x.id === id ? updated : x)) }))
  report(updated)
}

export function sendHeart(id: string) {
  const l = getState().letters.find((x) => x.id === id)
  if (!l || l.heartedAt != null) return
  const updated = { ...l, heartedAt: Date.now() }
  setState((s) => ({ letters: s.letters.map((x) => (x.id === id ? updated : x)) }))
  report(updated)
  if (!usesCloud()) window.setTimeout(() => show('💛 She loved your letter'), 1200)
}

/** Shares delivered, read and heart states with the writer. */
function report(l: Letter) {
  if (usesCloud()) {
    void rpc('update_letter', {
      p_code: getState().settings.pairCode, p_id: l.id, p_delivered: iso(l.deliveredAt), p_read: iso(l.readAt), p_hearted: iso(l.heartedAt),
    }).catch(() => { /* retried on the next refresh */ })
  } else {
    setState((s) => ({ sentLetters: s.sentLetters.map((x) => (x.id === l.id
      ? { ...x, deliveredAt: l.deliveredAt, readAt: l.readAt, heartedAt: l.heartedAt } : x)) }))
  }
}

let refreshing = false
/** Fetches new letters (listener) or delivery news (writer), then reveals what's due. */
export async function refresh() {
  const delivered = () => getState().letters.filter((l) => l.deliveredAt != null).length
  const before = delivered()
  if (usesCloud() && !refreshing) {
    refreshing = true
    try {
      const { role, pairCode } = getState().settings
      const rows = await rpc<Row[]>('fetch_letters', { p_code: pairCode })
      const letters = rows.map(fromRow)
      if (role === 'listener') {
        receive(letters)
        // Re-send local states the server missed (e.g. while offline).
        const server = new Map(letters.map((l) => [l.id, l]))
        for (const l of getState().letters) {
          const r = server.get(l.id)
          if (r && ((l.deliveredAt && !r.deliveredAt) || (l.readAt && !r.readAt) || (l.heartedAt && !r.heartedAt))) report(l)
        }
      } else if (role === 'writer') {
        const before = getState().sentLetters
        const hearts = letters.filter((r) => r.heartedAt && !before.find((b) => b.id === r.id)?.heartedAt)
        const byId = new Map(letters.map((l) => [l.id, l]))
        setState((s) => ({ sentLetters: s.sentLetters.map((x) => {
          const r = byId.get(x.id)
          return r ? { ...x, deliveredAt: r.deliveredAt, readAt: r.readAt, heartedAt: r.heartedAt } : x
        }) }))
        if (hearts.length) show('💛 She loved your letter')
      }
    } catch { /* offline: try again later */ } finally {
      refreshing = false
    }
  }
  deliverDue()
  if (delivered() > before) show('A letter just arrived in the mailbox 💌')
}

let nextTimer: number | undefined
/** While the app is open, reveal the next dated letter on time. */
function scheduleNextDelivery(now: number) {
  clearTimeout(nextTimer)
  const next = getState().letters.filter((l) => l.deliveredAt == null && l.deliverAt != null && l.deliverAt > now)
    .map((l) => l.deliverAt!).sort((a, b) => a - b)[0]
  if (next == null) return
  nextTimer = window.setTimeout(() => {
    if (deliverDue().length) show('A letter just arrived in the mailbox 💌')
  }, Math.min(next - now + 500, 2 ** 31 - 1))
}

/** Checks for letters on launch, when the app comes back, and every minute. */
export function startLetters() {
  void refresh()
  document.addEventListener('visibilitychange', () => { if (!document.hidden) void refresh() })
  window.setInterval(() => { if (!document.hidden) void refresh() }, 60_000)
}
