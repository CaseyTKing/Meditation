import { useEffect, useRef, useState } from 'react'
import { audio } from '../audio/engine'
import { Icon, LAYER_ICON } from '../art/Icon'
import {
  C, LAYER_TILE, LAYER_TITLE, PRESETS, PRESET_TITLE, choiceLayers, defaultVolume, mixSubtitle, mixableLayers, sameChoice, uid,
  type MixLayer, type SoundChoice, type SoundLayer,
} from '../model/domain'
import { getState, pop, push, setState, updateSettings, useApp } from '../model/store'
import { DashedButton, Field, Header, ListRow, PrimaryButton, Segmented, Sheet, SheetOption, Tile } from '../ui'

export function SoundsScreen({ pickerMode }: { pickerMode: boolean }) {
  const s = useApp()
  const [tab, setTab] = useState<0 | 1>(0)
  const [playing, setPlaying] = useState<SoundChoice | null>(null)
  const [menu, setMenu] = useState<string | null>(null)
  const playingRef = useRef(playing)
  playingRef.current = playing

  // Browsing sounds is a preview; it stops when you leave.
  useEffect(() => () => { if (playingRef.current && !getState().activeSession) audio.stop(1) }, [])

  const active = (c: SoundChoice) => (pickerMode ? sameChoice(s.settings.lastSound, c) : sameChoice(playing, c))
  const tap = (c: SoundChoice) => {
    if (pickerMode) { updateSettings({ lastSound: c }); pop(); return }
    if (sameChoice(playing, c)) { setPlaying(null); audio.stop(1.5); return }
    setPlaying(c)
    audio.spatial = s.settings.spatialAudio
    void audio.play(choiceLayers(c, s.mixes), 2)
  }

  return (
    <div className="pad" style={{ gap: 18 }}>
      <Header title="Sounds" />
      <Segmented<0 | 1> options={[[0, 'Presets'], [1, 'My mixes']]} value={tab} onChange={setTab} />
      {tab === 0 && (
        <div className="grid2">
          {PRESETS.map((l) => {
            const on = active({ preset: l })
            const dark = l === 'crickets'
            return (
              <button key={l} className={`sound-tile press ${on ? 'on' : ''}`} aria-pressed={on} aria-label={PRESET_TITLE[l]}
                style={{ background: LAYER_TILE[l], color: dark ? C.cream : C.ink }} onClick={() => tap({ preset: l })}>
                <span className="row" style={{ justifyContent: 'space-between', width: '100%' }}>
                  <Icon name={LAYER_ICON[l]} size={26} />
                  {on && <span className="playing">Playing</span>}
                </span>
                <span className="t-row">{PRESET_TITLE[l]}</span>
              </button>
            )
          })}
        </div>
      )}
      <div className="stack" style={{ gap: 10 }}>
        <h2 className="t-section">Your mixes</h2>
        {s.mixes.map((m) => {
          const on = active({ mix: m.id })
          return (
            <div key={m.id} className="row" style={{ gap: 8 }}>
              <ListRow onClick={() => tap({ mix: m.id })} title={m.name} subtitle={mixSubtitle(m)} trailing={null}
                style={{ border: `2px solid ${on ? C.clay : 'transparent'}`, flex: 1 }}
                leading={<Tile icon={on && !pickerMode ? 'pause' : 'play'} fill={on ? C.peach : C.sand} iconSize={20} />} />
              <button className="btn-circle press" aria-label={`Options for ${m.name}`} onClick={() => setMenu(m.id)} style={{ background: 'transparent' }}>
                <svg width="22" height="22" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true"><circle cx="5" cy="12" r="1.8" /><circle cx="12" cy="12" r="1.8" /><circle cx="19" cy="12" r="1.8" /></svg>
              </button>
            </div>
          )
        })}
        <DashedButton title="Make a new mix" onClick={() => push({ name: 'mixer', id: null })} />
      </div>
      {menu && (
        <Sheet title={s.mixes.find((m) => m.id === menu)?.name} onClose={() => setMenu(null)}>
          <SheetOption icon="sounds" title="Edit mix" onClick={() => { setMenu(null); push({ name: 'mixer', id: menu }) }} />
          <SheetOption icon="close" title="Delete" destructive onClick={() => {
            setState((st) => ({ mixes: st.mixes.filter((m) => m.id !== menu) }))
            setMenu(null)
          }} />
        </Sheet>
      )}
    </div>
  )
}

export function MixerScreen({ id }: { id: string | null }) {
  const s = useApp()
  const existing = id ? s.mixes.find((m) => m.id === id) : undefined
  const pet: SoundLayer = s.companion.species === 'cat' ? 'purr' : 'snoring'
  const [name, setName] = useState(existing?.name ?? '')
  const [layers, setLayers] = useState<MixLayer[]>(existing?.layers ??
    (['rain', 'fire', pet, 'wind'] as SoundLayer[]).map((l) => ({ layer: l, volume: defaultVolume(l) })))
  const [previewing, setPreviewing] = useState(false)
  const [adding, setAdding] = useState(false)
  const previewRef = useRef(false)
  previewRef.current = previewing

  useEffect(() => () => { if (previewRef.current) audio.stop(1) }, [])

  const available = mixableLayers(s.companion.species).filter((l) => !layers.some((x) => x.layer === l))
  const canSave = name.trim().length > 0 && layers.length > 0

  const update = (next: MixLayer[], structural: boolean) => {
    setLayers(next)
    if (!previewing) return
    if (structural) void audio.play(next, 1)
    else next.forEach((x) => audio.setVolume(x.layer, x.volume))
  }

  const togglePreview = () => {
    const on = !previewing
    setPreviewing(on)
    if (on) { audio.spatial = s.settings.spatialAudio; void audio.play(layers, 1.5) } else audio.stop(1)
  }

  const save = () => {
    const n = name.trim()
    if (existing) setState((st) => ({ mixes: st.mixes.map((m) => (m.id === existing.id ? { ...m, name: n, layers } : m)) }))
    else setState((st) => ({ mixes: [...st.mixes, { id: uid(), name: n, layers, createdAt: Date.now() }] }))
    pop()
  }

  return (
    <div className="pad" style={{ gap: 18 }}>
      <Header title={existing ? 'Edit mix' : 'New mix'} />
      <Field label="Name"><input className="input" value={name} placeholder="Rainy reading nook" onChange={(e) => setName(e.target.value)} /></Field>
      <div className="stack" style={{ gap: 10 }}>
        {layers.map((item, i) => (
          <div key={item.layer} className="mixer-row">
            <Tile icon={LAYER_ICON[item.layer]} fill={item.layer === 'crickets' ? C.lavender : LAYER_TILE[item.layer]} iconSize={20} />
            <div className="grow">
              <span className="t-label">{LAYER_TITLE[item.layer]}</span>
              <input type="range" className="slider" min={0} max={100} value={item.volume} aria-label={`${LAYER_TITLE[item.layer]} volume`}
                style={{ ['--fill' as string]: `${item.volume}%` }}
                onChange={(e) => update(layers.map((x, j) => (j === i ? { ...x, volume: Number(e.target.value) } : x)), false)} />
            </div>
            <button className="btn-circle press" aria-label={`Remove ${LAYER_TITLE[item.layer]}`} style={{ background: 'transparent', color: C.inkMuted, marginRight: -8 }}
              onClick={() => update(layers.filter((_, j) => j !== i), true)}>
              <Icon name="close" size={18} />
            </button>
          </div>
        ))}
        {available.length > 0 && <DashedButton title="Add a sound" onClick={() => setAdding(true)} />}
      </div>
      <div className="spacer" />
      <div className="row" style={{ gap: 12 }}>
        <button className="press" aria-label={previewing ? 'Stop preview' : 'Preview mix'} onClick={togglePreview}
          style={{ width: 60, height: 60, flex: 'none', borderRadius: 999, background: C.sand, display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
          <Icon name={previewing ? 'pause' : 'play'} size={24} />
        </button>
        <PrimaryButton title="Save mix" onClick={save} disabled={!canSave} />
      </div>
      {adding && (
        <Sheet title="Add a sound" onClose={() => setAdding(false)}>
          {available.map((l) => (
            <SheetOption key={l} icon={LAYER_ICON[l]} title={LAYER_TITLE[l]} onClick={() => {
              update([...layers, { layer: l, volume: defaultVolume(l) }], true)
              setAdding(false)
            }} />
          ))}
        </Sheet>
      )}
    </div>
  )
}
