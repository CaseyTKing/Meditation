import { useEffect, useState } from 'react'
import { CompanionView, coatOptions } from '../art/Companion'
import { ACCESSORIES, ACCESSORY_PRICE, ACCESSORY_TITLE, C, DEFAULT_COAT, SEALS, namePlaceholder, type Accessory, type Companion, type Species } from '../model/domain'
import { buyAccessory, owns, pop, season, seedBalance, setState, useApp } from '../model/store'
import { Chip, Field, Header, PrimaryButton, Seeds, Segmented, Swatch, haptic, useShake } from '../ui'

export function CompanionScreen() {
  const s = useApp()
  const se = season(s)
  const [draft, setDraft] = useState<Companion>(s.companion)
  const [happy, setHappy] = useState(false)
  const [message, setMessage] = useState<string | null>(null)
  const [shakes, shake] = useShake()
  const balance = seedBalance(s)

  useEffect(() => { if (!happy) return; const t = setTimeout(() => setHappy(false), 1600); return () => clearTimeout(t) }, [happy])

  const choose = (a: Accessory) => {
    setMessage(null)
    if (owns(a) || buyAccessory(a)) { setDraft({ ...draft, accessory: a }); haptic() } else {
      setMessage(`You need ${ACCESSORY_PRICE[a] - balance} more seeds`)
      shake(a)
    }
  }
  const price = (a: Accessory) => (owns(a, s) ? (a === 'auto' ? 'Seasonal' : 'Owned') : `${ACCESSORY_PRICE[a]} seeds`)
  const save = () => { setState({ companion: { ...draft, name: draft.name.trim() } }); pop() }

  const section = (title: string, children: React.ReactNode) => (
    <div className="stack" style={{ gap: 10 }}><h2 className="t-section">{title}</h2>{children}</div>
  )

  return (
    <div className="pad" style={{ gap: 16 }}>
      <Header title="Companion" trailing={<Seeds count={balance} />} />
      <button className="peach-panel press" style={{ height: 260, borderRadius: 28 }} onClick={() => { setHappy(true); haptic() }} aria-label={`Say hello to ${draft.name || 'your companion'}`}>
        <CompanionView appearance={draft} pose={happy ? 'happy' : 'awake'} season={se} width={280} height={196} label={null} />
      </button>
      <Field label="Name">
        <input className="input" value={draft.name} placeholder={namePlaceholder(draft.species)} autoCapitalize="words"
          onChange={(e) => setDraft({ ...draft, name: e.target.value })} />
      </Field>
      {section('Friend', <Segmented<Species> options={[['cat', 'Cat'], ['dog', 'Dog']]} value={draft.species}
        onChange={(sp) => sp !== draft.species && setDraft({ ...draft, species: sp, coat: DEFAULT_COAT[sp] })} />)}
      {section('Coat', <div className="grid3">
        {coatOptions(draft.species).map((c) => (
          <button key={c.id} className={`decor-card press ${draft.coat === c.id ? 'on' : ''}`} aria-pressed={draft.coat === c.id}
            onClick={() => setDraft({ ...draft, coat: c.id })}>
            <CompanionView appearance={{ ...draft, coat: c.id }} accessory="none" season={se} width={64} height={44} label={null} />
            <span className="t-chip">{c.name}</span>
          </button>
        ))}
      </div>)}
      {section('Accessories', <>
        <div className="grid3">
          {ACCESSORIES.map((a) => (
            <button key={`${a}-${shakes[a] ?? 0}`} className={`decor-card press ${draft.accessory === a ? 'on' : ''} ${shakes[a] ? 'shake' : ''}`}
              aria-pressed={draft.accessory === a} onClick={() => choose(a)}>
              <CompanionView appearance={draft} accessory={a} season={se} width={64} height={44} label={null} />
              <span className="t-chip">{ACCESSORY_TITLE[a]}</span>
              <span className="price">{price(a)}</span>
            </button>
          ))}
        </div>
        {message && <p className="t-cap" style={{ color: C.clay }}>{message}</p>}
      </>)}
      {section('Colour', <div className="row" style={{ gap: 6, flexWrap: 'wrap' }}>
        {SEALS.map((c) => <Swatch key={c.id} color={c.hex} label={c.label} on={draft.accessoryColor === c.hex} onClick={() => setDraft({ ...draft, accessoryColor: c.hex })} />)}
        <Chip title="Season" on={draft.accessoryColor == null} onClick={() => setDraft({ ...draft, accessoryColor: null })} />
      </div>)}
      <div style={{ paddingTop: 4 }}><PrimaryButton title="Save" onClick={save} disabled={!draft.name.trim()} /></div>
    </div>
  )
}
