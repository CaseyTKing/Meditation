import { useCallback, useEffect, useRef, useState } from 'react'
import { audio, nowPlaying } from '../audio/engine'
import { CompanionArt } from '../art/Companion'
import { HeartsCompanion, reduceMotion } from '../art/Garden'
import { Icon, LAYER_ICON, SESSION_ICON } from '../art/Icon'
import {
  BREATH_PATTERN, BREATH_PROMPT, C, MOODS, PRESETS, PRESET_TITLE, SESSION_ADJ, SESSION_TINT, SESSION_TYPES, breathAt, cap, choiceLayers,
  clock, need, sameChoice, sessionSubtitle, uid, type Mood, type SoundChoice,
} from '../model/domain'
import {
  getState, popToRoot, push, recordSession, season, setMood, setState, show, soundName, updateSettings, useApp,
  type SessionConfig, type SessionResult,
} from '../model/store'
import { sessionCompleted } from '../letters/service'
import { CircleButton, Header, PrimaryButton, SecondaryButton, Sheet, SheetOption, SuccessPill, Tile, haptic } from '../ui'

// MARK: Session picker

export function PickerScreen() {
  const s = useApp()
  const st = s.settings
  const soundIcon = 'preset' in st.lastSound ? LAYER_ICON[st.lastSound.preset] : 'sounds'
  const start = () => {
    audio.unlock() // the tap lets iOS start audio
    setState({ activeSession: { id: uid(), type: st.lastSessionType, minutes: st.lastMinutes, sound: st.lastSound, startedAt: Date.now() } })
  }
  return (
    <div className="pad" style={{ gap: 20 }}>
      <Header title="Meditate" subtitle={need()} />
      <div className="stack" style={{ gap: 12 }}>
        {SESSION_TYPES.map((t) => (
          <button key={t} className={`option-card press ${st.lastSessionType === t ? 'on' : ''}`} aria-pressed={st.lastSessionType === t}
            onClick={() => { haptic(); updateSettings({ lastSessionType: t }) }}>
            <Tile icon={SESSION_ICON[t]} fill={SESSION_TINT[t]} size={48} iconSize={24} />
            <span className="stack" style={{ gap: 2 }}>
              <span className="t-option">{cap(t)}</span>
              <span className="t-cap muted">{sessionSubtitle(t, s.companion.species)}</span>
            </span>
          </button>
        ))}
      </div>
      <div className="stack" style={{ gap: 10 }}>
        <h2 className="t-section">Length</h2>
        <div className="row" style={{ gap: 8 }}>
          {[3, 5, 10, 15, 20].map((m) => (
            <button key={m} className={`select-tile press ${st.lastMinutes === m ? 'on' : ''}`} aria-label={`${m} minutes`}
              aria-pressed={st.lastMinutes === m} onClick={() => { haptic(); updateSettings({ lastMinutes: m }) }}>{m}</button>
          ))}
        </div>
        <p className="t-micro muted">Minutes</p>
      </div>
      <button className="row press" onClick={() => push({ name: 'sounds', pickerMode: true })}
        style={{ gap: 12, padding: '14px 16px', borderRadius: 20, background: C.sand }} aria-label={`Sound, ${soundName(st.lastSound, s)}. Change the sound`}>
        <Icon name={soundIcon} size={22} />
        <span className="stack grow"><span className="t-micro muted">Sound</span><span className="t-row">{soundName(st.lastSound, s)}</span></span>
        <span className="t-chip" style={{ color: C.clay }}>Change</span>
      </button>
      <div className="spacer" />
      <PrimaryButton title={`Start · ${st.lastMinutes} min`} onClick={start} />
    </div>
  )
}

// MARK: Player

const timeScale = Number(new URLSearchParams(location.search).get('timeScale') ?? 1) || 1

export function PlayerScreen({ config }: { config: SessionConfig }) {
  const s = useApp()
  const se = season(s)
  const [sound, setSound] = useState<SoundChoice>(config.sound)
  const [elapsed, setElapsed] = useState(0)
  const [paused, setPaused] = useState(false)
  const [sheet, setSheet] = useState<null | 'end' | 'timer' | 'sound'>(null)
  const pausedRef = useRef(false)
  const elapsedRef = useRef(0)
  const finishedRef = useRef(false)
  const sleepTimer = s.settings.sleepTimerMinutes > 0 ? s.settings.sleepTimerMinutes * 60 : null
  const duration = config.minutes * 60
  const endsAt = Math.min(duration, sleepTimer ?? duration)
  const audioStopsAt = sleepTimer ?? duration

  const finish = useCallback((completedSeconds: number) => {
    if (finishedRef.current) return
    finishedRef.current = true
    const result = recordSession(config, Math.floor(completedSeconds))
    setState({ activeSession: null, completedSession: result })
    if (result && sessionCompleted().length) window.setTimeout(() => show('A letter just arrived in the mailbox 💌'), 1000)
  }, [config])

  const scheduleStop = useCallback(() => {
    if (!pausedRef.current) audio.scheduleStop(audioStopsAt - elapsedRef.current)
  }, [audioStopsAt])

  const togglePause = useCallback(() => {
    pausedRef.current = !pausedRef.current
    setPaused(pausedRef.current)
    if (pausedRef.current) { audio.cancelScheduledStop(); audio.pause() } else { audio.resume(); scheduleStop() }
  }, [scheduleStop])

  // Start: audio, wake lock and the clock.
  useEffect(() => {
    audio.spatial = getState().settings.spatialAudio
    void audio.play(choiceLayers(config.sound, getState().mixes), 2).then(scheduleStop)
    nowPlaying(`${soundName(config.sound)} · ${cap(config.type)}`, {
      play: () => { if (pausedRef.current) togglePause() }, pause: () => { if (!pausedRef.current) togglePause() },
    })
    let lock: WakeLockSentinel | null = null
    const requestLock = () => { navigator.wakeLock?.request('screen').then((l) => { lock = l }).catch(() => {}) }
    requestLock()
    const onVisible = () => { if (!document.hidden) requestLock() }
    document.addEventListener('visibilitychange', onVisible)
    let last = performance.now()
    const id = window.setInterval(() => {
      const now = performance.now()
      if (!pausedRef.current && !finishedRef.current) {
        elapsedRef.current = Math.min(endsAt, elapsedRef.current + ((now - last) / 1000) * timeScale)
        setElapsed(elapsedRef.current)
        if (elapsedRef.current >= endsAt) {
          // A longer sleep timer keeps the soundscape going after the session.
          if (audioStopsAt <= elapsedRef.current + 0.5) audio.stop(1)
          finish(elapsedRef.current)
        }
      }
      last = now
    }, 100)
    return () => {
      clearInterval(id)
      document.removeEventListener('visibilitychange', onVisible)
      void lock?.release().catch(() => {})
      if ('mediaSession' in navigator) { navigator.mediaSession.setActionHandler('play', null); navigator.mediaSession.setActionHandler('pause', null) }
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [])

  useEffect(() => { scheduleStop() }, [scheduleStop])

  const [phase, scale] = breathAt(elapsed, BREATH_PATTERN[config.type])
  const lastPhase = useRef(phase)
  useEffect(() => { if (lastPhase.current !== phase) { lastPhase.current = phase; haptic(8) } }, [phase])
  const rm = reduceMotion()
  const counts = elapsed >= duration / 2

  const changeSound = (choice: SoundChoice) => {
    setSound(choice)
    updateSettings({ lastSound: choice })
    setSheet(null)
    void audio.play(choiceLayers(choice, getState().mixes), 2).then(scheduleStop)
    nowPlaying(`${soundName(choice)} · ${cap(config.type)}`)
  }

  return (
    <div className="screen cover" style={{ background: C.night, color: C.cream }}>
      <div className="pad" style={{ gap: 24, alignItems: 'center', paddingBottom: 'calc(var(--safe-bottom) + 24px)' }}>
        <div className="row" style={{ width: '100%', gap: 12 }}>
          <CircleButton icon="close" label="End session" iconSize={20} fill={C.nightRaised} tint={C.cream} onClick={() => setSheet('end')} />
          <span className="grow" style={{ textAlign: 'center', fontWeight: 700, fontSize: 15, color: C.nightText }}>{cap(config.type)} · {soundName(sound, s)}</span>
          <span style={{ width: 44 }} />
        </div>

        <div className="stack" style={{ flex: '1 1 auto', alignItems: 'center', justifyContent: 'center', gap: 28 }}>
          <div role="img" aria-label={`A breathing circle that grows and shrinks, with ${s.companion.name || 'your companion'} asleep inside`}
            style={{ width: 310, height: 310, transform: rm ? undefined : `scale(${scale})`, opacity: rm ? 0.75 + 0.25 * ((scale - 0.92) / 0.08) : 1 }}>
            <svg viewBox="0 0 310 310" width={310} height={310} aria-hidden="true">
              <circle cx={155} cy={155} r={152} fill={C.peach} opacity={0.07} />
              <circle cx={155} cy={155} r={128} fill={C.peach} opacity={0.13} />
              <circle cx={155} cy={155} r={102} fill={C.peach} />
              <svg x={75} y={100} width={160} height={112} viewBox="84 300 180 126"><CompanionArt appearance={s.companion} pose="sleeping" season={se} /></svg>
            </svg>
          </div>
          <div className="stack" style={{ alignItems: 'center', gap: 6 }}>
            <p className="t-display" aria-live="polite">{BREATH_PROMPT[phase]}</p>
            <p className="t-sub" style={{ color: C.nightText, textAlign: 'center' }}>
              {s.companion.species === 'cat' ? 'The cat breathes with you' : 'The pup breathes with you'}
            </p>
          </div>
        </div>

        <div className="stack" style={{ width: '100%', gap: 8 }} role="progressbar" aria-label="Progress"
          aria-valuetext={`${clock(elapsed)} elapsed, ${clock(duration - elapsed)} left`}>
          <div style={{ height: 6, borderRadius: 999, background: C.nightTrack, overflow: 'hidden' }}>
            <div style={{ width: `${Math.min(100, (elapsed / duration) * 100)}%`, height: '100%', borderRadius: 999, background: C.glow }} />
          </div>
          <div className="row" style={{ justifyContent: 'space-between', fontWeight: 700, fontSize: 13, color: C.nightText, fontVariantNumeric: 'tabular-nums' }}>
            <span>{clock(elapsed)}</span><span>{clock(Math.max(0, duration - elapsed))} left</span>
          </div>
        </div>

        <div className="row" style={{ gap: 28 }}>
          <CircleButton icon="sounds" label="Change sound" size={52} fill={C.nightRaised} tint={C.cream} onClick={() => setSheet('sound')} />
          <button className="press" aria-label={paused ? 'Play' : 'Pause'} onClick={togglePause}
            style={{ width: 80, height: 80, borderRadius: 999, background: C.peach, color: C.night, display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
            <Icon name={paused ? 'play' : 'pause'} size={30} />
          </button>
          <CircleButton icon="sleep" label={`Sleep timer, ${s.settings.sleepTimerMinutes ? `${s.settings.sleepTimerMinutes} min` : 'Off'}`}
            size={52} fill={C.nightRaised} tint={C.cream} onClick={() => setSheet('timer')} />
        </div>
      </div>

      {sheet === 'end' && (
        <Sheet title="End this session?" onClose={() => setSheet(null)}>
          <p className="t-body muted" style={{ marginBottom: 12, color: C.inkMuted }}>
            {counts ? "You're past halfway, so this one still counts." : 'Sessions count once you’re past halfway.'}
          </p>
          <div className="stack" style={{ gap: 12, color: C.ink }}>
            <PrimaryButton title="End session" onClick={() => { audio.stop(2); finish(elapsedRef.current) }} />
            <SecondaryButton title="Keep going" onClick={() => setSheet(null)} />
          </div>
        </Sheet>
      )}
      {sheet === 'timer' && <SleepTimerSheet onClose={() => setSheet(null)} />}
      {sheet === 'sound' && (
        <Sheet title="Sound" onClose={() => setSheet(null)}>
          <div style={{ color: C.ink }}>
            {PRESETS.map((l) => <SheetOption key={l} icon={LAYER_ICON[l]} title={PRESET_TITLE[l]} selected={sameChoice(sound, { preset: l })} onClick={() => changeSound({ preset: l })} />)}
            {s.mixes.map((m) => <SheetOption key={m.id} icon="sounds" title={m.name} selected={sameChoice(sound, { mix: m.id })} onClick={() => changeSound({ mix: m.id })} />)}
          </div>
        </Sheet>
      )}
    </div>
  )
}

export function SleepTimerSheet({ onClose }: { onClose: () => void }) {
  const s = useApp()
  return (
    <Sheet title="Sleep timer" onClose={onClose}>
      <div style={{ color: C.ink }}>
        {[0, 15, 30, 45, 60].map((m) => (
          <SheetOption key={m} title={m === 0 ? 'Off' : `${m} min`} selected={s.settings.sleepTimerMinutes === m}
            onClick={() => { updateSettings({ sleepTimerMinutes: m }); onClose() }} />
        ))}
      </div>
    </Sheet>
  )
}

// MARK: Complete

export function CompleteScreen({ result }: { result: SessionResult }) {
  const s = useApp()
  const [mood, setLocalMood] = useState<Mood | null>(null)
  const minutes = Math.max(1, Math.min(result.config.minutes, Math.round(result.completedSeconds / 60)))
  const close = (plant: boolean) => {
    setState({ completedSession: null })
    popToRoot()
    if (plant) push({ name: 'decorate' })
  }
  return (
    <div className="screen cover">
      <div className="pad" style={{ gap: 22 }}>
        <div className="peach-panel" style={{ height: 280, flex: 'none' }}>
          <HeartsCompanion appearance={s.companion} season={season(s)} />
        </div>
        <div className="stack" style={{ alignItems: 'center', gap: 10 }}>
          <h1 className="t-display" style={{ textAlign: 'center' }}>Lovely. {minutes} {SESSION_ADJ[result.config.type]} minutes.</h1>
          {result.seedsEarned > 0 && <SuccessPill text={`+${result.seedsEarned} seeds for your garden`} />}
        </div>
        <div className="stack" style={{ gap: 10 }}>
          <h2 className="t-section">How do you feel now?</h2>
          <div className="flow">
            {MOODS.map((m) => (
              <button key={m.id} className={`mood-chip press ${mood === m.id ? 'on' : ''}`} aria-pressed={mood === m.id}
                onClick={() => { setLocalMood(m.id); setMood(m.id, result.config.id); haptic() }}>{m.title}</button>
            ))}
          </div>
        </div>
        <div className="spacer" />
        <div className="stack" style={{ gap: 12 }}>
          <PrimaryButton title="Plant your seeds" onClick={() => close(true)} />
          <SecondaryButton title="Back to the garden" onClick={() => close(false)} />
        </div>
      </div>
    </div>
  )
}
