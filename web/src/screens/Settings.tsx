import { useState } from 'react'
import { CompanionView } from '../art/Companion'
import { C, SEASONS, cap } from '../model/domain'
import { hasCloud, push, season, setState, show, updateSettings, useApp } from '../model/store'
import { becomeWriter, joinAsListener } from '../letters/service'
import { SleepTimerSheet } from './Meditate'
import { Chip, Field, Header, PrimaryButton, SecondaryButton, Sheet, Toggle, ValueRow } from '../ui'

const timeText = (h: number, m: number) =>
  new Date(2000, 0, 1, h, m).toLocaleTimeString(undefined, { hour: 'numeric', minute: '2-digit' }).toLowerCase()

export function SettingsScreen() {
  const s = useApp()
  const st = s.settings
  const [sheet, setSheet] = useState<null | 'timer' | 'bedtime' | 'rename'>(null)
  const [newName, setNewName] = useState(s.companion.name)
  const pairing = st.simulatePartner ? 'Test mode' : st.role === 'listener' ? 'Paired' : st.role === 'writer' ? 'Writing' : 'Not yet'
  return (
    <div className="pad" style={{ gap: 18 }}>
      <Header title="Settings" />
      <div className="card">
        <ValueRow title="Bedtime" value={timeText(st.bedtimeHour, st.bedtimeMinute)} onClick={() => setSheet('bedtime')} />
        <div className="divider" />
        <Toggle title="Spatial audio" subtitle="Best with headphones" on={st.spatialAudio} standalone={false} onChange={(v) => updateSettings({ spatialAudio: v })} />
        <div className="divider" />
        <ValueRow title="Sleep timer" value={st.sleepTimerMinutes ? `${st.sleepTimerMinutes} min` : 'Off'} onClick={() => setSheet('timer')} />
      </div>

      <div className="card stack" style={{ gap: 12, padding: '14px 16px' }}>
        <div className="stack" style={{ gap: 2 }}><span className="t-row">Season</span><span className="t-cap muted">Auto follows the calendar</span></div>
        <div className="flow">
          <Chip title="Auto" on={st.seasonOverride == null} onClick={() => updateSettings({ seasonOverride: null })} />
          {SEASONS.map((x) => <Chip key={x} title={cap(x)} on={st.seasonOverride === x} onClick={() => updateSettings({ seasonOverride: x })} />)}
        </div>
      </div>

      <div className="card">
        <button className="value-row press" onClick={() => push({ name: 'companion' })} style={{ padding: '10px 16px' }}>
          <CompanionView appearance={s.companion} season={season(s)} width={52} height={36} label={null} />
          <span className="title t-row">Companion</span><span className="value">{s.companion.name}</span>
        </button>
        <div className="divider" />
        <ValueRow title={s.companion.name.trim() ? `${s.companion.name.trim()}'s name` : 'Name'} value={s.companion.name}
          onClick={() => { setNewName(s.companion.name); setSheet('rename') }} />
      </div>

      <div className="card">
        <ValueRow title="Pair with your partner" value={pairing} onClick={() => push({ name: 'pairing' })} />
        <div className="divider" />
        <ValueRow title="About" value="" onClick={() => push({ name: 'about' })} />
      </div>

      {sheet === 'timer' && <SleepTimerSheet onClose={() => setSheet(null)} />}
      {sheet === 'bedtime' && (
        <Sheet title="Bedtime" onClose={() => setSheet(null)}>
          <p className="t-body muted" style={{ marginBottom: 12 }}>“Tonight at bedtime” letters arrive at this time.</p>
          <input type="time" className="input" aria-label="Bedtime" value={`${String(st.bedtimeHour).padStart(2, '0')}:${String(st.bedtimeMinute).padStart(2, '0')}`}
            onChange={(e) => { const [h, m] = e.target.value.split(':').map(Number); if (!isNaN(h)) updateSettings({ bedtimeHour: h, bedtimeMinute: m }) }} />
          <div style={{ marginTop: 16 }}><PrimaryButton title="Done" onClick={() => setSheet(null)} /></div>
        </Sheet>
      )}
      {sheet === 'rename' && (
        <Sheet title={`${s.companion.name}'s name`} onClose={() => setSheet(null)}>
          <input className="input" value={newName} autoFocus onChange={(e) => setNewName(e.target.value)} />
          <div className="stack" style={{ gap: 12, marginTop: 16 }}>
            <PrimaryButton title="Save" disabled={!newName.trim()} onClick={() => { setState({ companion: { ...s.companion, name: newName.trim() } }); setSheet(null) }} />
            <SecondaryButton title="Cancel" onClick={() => setSheet(null)} />
          </div>
        </Sheet>
      )}
    </div>
  )
}

export function PairingScreen() {
  const s = useApp()
  const st = s.settings
  const [code, setCode] = useState(() => new URLSearchParams(location.hash.slice(1)).get('pair') ?? '')
  const [working, setWorking] = useState(false)
  const [error, setError] = useState<string | null>(null)
  const cloud = hasCloud()

  const run = async (fn: () => Promise<unknown>) => {
    setWorking(true); setError(null)
    try { await fn() } catch (e) { setError(e instanceof Error ? e.message : 'Something went wrong. Try again.') } finally { setWorking(false) }
  }

  const shareCode = async (c: string) => {
    const url = `${location.origin}/#pair=${c}`
    const text = `Here's our Garden code: ${c}\nOpen Garden, go to Settings → Pair with your partner → I have a code.\n${url}`
    try {
      if (navigator.share) await navigator.share({ text })
      else { await navigator.clipboard.writeText(text); show('Copied') }
    } catch { /* cancelled */ }
  }

  const explainer = !cloud
    ? "Letters between two phones need the free Supabase setup in the web README. Until then, Garden is in test mode: letters stay on this device so you can try the whole flow."
    : st.role === 'listener' ? "You're paired. Letters will arrive in your mailbox."
    : st.role === 'writer' ? "You're the writer. Hold the mailbox in the garden for a moment to write a letter. Send her the code below once so she can pair."
    : "One of you writes letters, the other finds them in the garden mailbox. If you're writing, tap below and send her the code. She enters it on her phone under “I have a code”."

  return (
    <div className="pad" style={{ gap: 18 }}>
      <Header title="Pair with your partner" />
      <p className="t-body">{explainer}</p>
      {error && <p className="t-cap" style={{ color: C.clay }}>{error}</p>}
      {cloud && !st.simulatePartner && st.role === 'writer' && st.pairCode && (
        <div className="card stack" style={{ alignItems: 'center', gap: 6, padding: 20 }}>
          <span className="t-cap muted">Your pair code</span>
          <span className="t-card" style={{ letterSpacing: 2, userSelect: 'all' }}>{st.pairCode}</span>
        </div>
      )}
      {cloud && !st.simulatePartner && st.role === 'unpaired' && <>
        <PrimaryButton title={working ? 'Setting up…' : "I'm writing letters"} disabled={working}
          onClick={() => run(async () => { const c = await becomeWriter(); await shareCode(c) })} />
        <div className="stack" style={{ gap: 10, marginTop: 8 }}>
          <Field label="I have a code">
            <input className="input" value={code} placeholder="XXXX-XXXX-XXXX" autoCapitalize="characters" autoCorrect="off" spellCheck={false}
              onChange={(e) => setCode(e.target.value)} />
          </Field>
          <SecondaryButton title={working ? 'Checking…' : 'Pair with this code'} onClick={() => run(async () => { await joinAsListener(code); show('Paired 💛') })} />
        </div>
      </>}
      {cloud && !st.simulatePartner && st.role === 'writer' && st.pairCode && <>
        <PrimaryButton title="Send her the code" onClick={() => shareCode(st.pairCode!)} />
        <SecondaryButton title="Sent letters" onClick={() => push({ name: 'sentLetters' })} />
      </>}
      {st.simulatePartner && <SecondaryButton title="Sent letters" onClick={() => push({ name: 'sentLetters' })} />}
      <Toggle title="Test mode" subtitle="Letters stay on this device so you can try the whole flow. Hold the mailbox to write one."
        on={st.simulatePartner} onChange={(v) => { if (cloud) updateSettings({ simulatePartner: v }) }} />
    </div>
  )
}

export function AboutScreen() {
  return (
    <div className="pad" style={{ gap: 18 }}>
      <Header title="About" />
      <p className="t-body">Garden is a small, cosy place to breathe, made by hand for one person.</p>
      <p className="t-body"><b>Install it:</b> in Safari, tap Share, then “Add to Home Screen”. Garden then opens full screen like an app, and works offline.</p>
      <p className="t-cap muted">Fonts: Fredoka, Nunito and Caveat, under the SIL Open Font License. No analytics. Your garden stays on this device; letters travel through your own private Supabase project.</p>
      <p className="t-micro muted">Version {__APP_VERSION__}</p>
    </div>
  )
}

declare const __APP_VERSION__: string
