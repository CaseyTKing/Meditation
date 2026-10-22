import { useState } from 'react'
import { CompanionView, coatOptions } from '../art/Companion'
import { DEFAULT_CAT, DEFAULT_COAT, PALETTES, namePlaceholder, type Companion, type Species } from '../model/domain'
import { season, setState, useApp } from '../model/store'
import { Field, PrimaryButton, Segmented, Swatch } from '../ui'

export function WelcomeScreen() {
  const s = useApp()
  const se = season(s)
  const [appearance, setAppearance] = useState<Companion>(DEFAULT_CAT)
  const [name, setName] = useState('')
  const p = PALETTES[se]

  const finish = () => {
    const n = name.trim() || namePlaceholder(appearance.species)
    setState({ companion: { ...appearance, name: n }, hasOnboarded: true })
  }

  return (
    <div className="pad wide" style={{ gap: 24 }}>
      <div className="peach-panel" style={{ height: 300, flex: 'none' }}>
        <div style={{ position: 'relative', width: 280, height: 196 }}>
          <CompanionView appearance={{ ...appearance, name: name || namePlaceholder(appearance.species) }} pose="awake" season={se} width={280} height={196} />
          <svg viewBox="84 300 180 126" width={280} height={196} style={{ position: 'absolute', inset: 0 }} aria-hidden="true">
            <ellipse cx={230} cy={318} rx={5} ry={3} fill={p.particle} transform="rotate(30 230 318)" />
            <ellipse cx={102} cy={330} rx={4} ry={2.5} fill={p.particle} transform="rotate(-20 102 330)" />
          </svg>
        </div>
      </div>

      <div className="stack" style={{ gap: 8 }}>
        <h1 className="t-display">{appearance.species === 'cat' ? "Hello, I'm your garden cat" : "Hello, I'm your garden pup"}</h1>
        <p className="t-body muted">Give me a name and I'll keep you company while you breathe.</p>
      </div>

      <CompanionPicker appearance={appearance} onChange={setAppearance} />

      <Field label={appearance.species === 'cat' ? "Cat's name" : "Dog's name"}>
        <input className="input" value={name} placeholder={namePlaceholder(appearance.species)} autoCapitalize="words"
          onChange={(e) => setName(e.target.value)} enterKeyHint="done" />
      </Field>

      <div className="spacer" />
      <PrimaryButton title="Let's begin" onClick={finish} />
    </div>
  )
}

/** Cat/Dog pill and a row of coat swatches. */
export function CompanionPicker({ appearance, onChange }: { appearance: Companion; onChange: (c: Companion) => void }) {
  return (
    <div className="stack" style={{ gap: 12 }}>
      <Segmented<Species> options={[['cat', 'Cat'], ['dog', 'Dog']]} value={appearance.species}
        onChange={(sp) => sp !== appearance.species && onChange({ ...appearance, species: sp, coat: DEFAULT_COAT[sp] })} />
      <div className="row" style={{ gap: 10, overflowX: 'auto', margin: -4, padding: 4 }}>
        {coatOptions(appearance.species).map((c) => (
          <Swatch key={c.id} color={c.swatch} size={44} label={c.name} on={c.id === appearance.coat}
            onClick={() => onChange({ ...appearance, coat: c.id })}>
            <CoatDetail coat={c.id} />
          </Swatch>
        ))}
      </div>
    </div>
  )
}

/** Light coats get an edge; patched coats a hint of their patches. */
function CoatDetail({ coat }: { coat: string }) {
  return (
    <svg viewBox="0 0 44 44" width={44} height={44} style={{ position: 'absolute', inset: 0 }} aria-hidden="true">
      {coat === 'calico' && <><circle cx={15} cy={16} r={7} fill="#E8A060" /><circle cx={30} cy={28} r={5} fill="#3E3633" /></>}
      {coat === 'tuxedo' && <ellipse cx={22} cy={32} rx={9} ry={6} fill="#F7F1EA" />}
      {['snow-white', 'calico', 'cream-golden'].includes(coat) && <circle cx={22} cy={22} r={21.5} fill="none" stroke="#D9C7B4" strokeWidth={1} />}
    </svg>
  )
}
