import { useRef, useState } from 'react'
import { CompanionView } from '../art/Companion'
import { Envelope } from '../art/Garden'
import { Icon } from '../art/Icon'
import { C, DELIVERY_RULES, PALETTES, SEALS, arrivalCaption, isUnread, relativeDay, sealHex, uid, type DeliveryRule, type Letter, type SealColor } from '../model/domain'
import { pop, push, season, setState, show, unreadLetters, useApp } from '../model/store'
import { markRead, scalePhoto, send, sendHeart } from '../letters/service'
import { CircleButton, Field, Header, ListRow, PrimaryButton, SecondaryButton, Swatch, Tile, haptic } from '../ui'

export function MailboxScreen() {
  const s = useApp()
  const unread = unreadLetters(s)
  const earlier = s.letters.filter((l) => l.deliveredAt != null && !isUnread(l)).sort((a, b) => (b.deliveredAt ?? 0) - (a.deliveredAt ?? 0))
  const open = (l: Letter) => setState({ openLetterId: l.id })
  const first = unread[0]
  return (
    <div className="pad" style={{ gap: 20 }}>
      <Header title="Mailbox" trailing={unread.length > 0 && <span className="badge">{unread.length} new</span>} />
      {first && (
        <button className="stack press" onClick={() => open(first)} aria-label={`A letter for you, ${first.title}. Sealed with love. Opens the letter`}
          style={{ alignItems: 'center', gap: 16, padding: '28px 20px', borderRadius: 28, background: C.peach }}>
          <Envelope seal={sealHex(first.seal)} particle={PALETTES[season(s)].particle} />
          <span className="stack" style={{ alignItems: 'center', gap: 4 }}>
            <span className="t-card">A letter for you</span>
            <span className="t-sub muted" style={{ fontWeight: 600 }}>Sealed with love. Tap to open.</span>
          </span>
        </button>
      )}
      {earlier.length === 0 && unread.length === 0 ? (
        <div className="stack" style={{ alignItems: 'center', gap: 16, padding: '40px 0' }}>
          <CompanionView appearance={s.companion} season={season(s)} width={200} />
          <p className="t-body muted" style={{ textAlign: 'center' }}>No letters yet. Something lovely is on its way.</p>
        </div>
      ) : earlier.length > 0 && (
        <div className="stack" style={{ gap: 10 }}>
          <h2 className="t-section">Earlier letters</h2>
          {earlier.map((l) => (
            <ListRow key={l.id} onClick={() => open(l)} title={l.title} subtitle={relativeDay(l.deliveredAt ?? l.createdAt)}
              leading={<Tile icon="mailOpen" fill={C.sand} iconSize={20} />} />
          ))}
        </div>
      )}
    </div>
  )
}

export function LetterScreen({ letter }: { letter: Letter }) {
  const [hearted, setHearted] = useState(letter.heartedAt != null)
  // Closing the letter, however it's closed, marks it read.
  const close = () => { markRead(letter.id); setState({ openLetterId: null }) }
  return (
    <div className="screen cover" style={{ background: C.peach }}>
      <div className="pad" style={{ gap: 18 }}>
        <div className="row">
          <CircleButton icon="close" label="Close letter" iconSize={20} fill={C.cream} onClick={close} />
          <span className="grow" style={{ textAlign: 'center', fontWeight: 700, fontSize: 14, color: '#5A4436' }}>{arrivalCaption(letter)}</span>
          <span style={{ width: 44 }} />
        </div>
        <article className="stack" style={{ flex: '1 0 auto', gap: 16, padding: '24px 22px', borderRadius: 24, background: C.paper, border: `1px solid ${C.line}` }}>
          {letter.photo && <img src={letter.photo} alt="A photo with the letter" style={{ width: '100%', height: 190, objectFit: 'cover', borderRadius: 16 }} />}
          <p style={{ fontFamily: 'Caveat, cursive', fontSize: 27, lineHeight: 1.25, whiteSpace: 'pre-wrap', userSelect: 'text' }}>{letter.body}</p>
          <p style={{ fontFamily: 'Caveat, cursive', fontWeight: 700, fontSize: 28, textAlign: 'right' }}>{letter.signOff}</p>
        </article>
        <div className="stack" style={{ gap: 12 }}>
          <PrimaryButton title={hearted ? 'Heart sent' : 'Send a heart back'} icon="heart" disabled={hearted}
            onClick={() => { setHearted(true); haptic(20); sendHeart(letter.id) }} />
          <SecondaryButton title="Keep in mailbox" fill={C.cream} onClick={close} />
        </div>
      </div>
    </div>
  )
}

export function SendLetterScreen() {
  const [title, setTitle] = useState('')
  const [body, setBody] = useState('')
  const [rule, setRule] = useState<DeliveryRule>('afterNextSession')
  const [date, setDate] = useState(() => toLocalInput(Date.now() + 86_400_000))
  const [seal, setSeal] = useState<SealColor>('clay')
  const [photo, setPhoto] = useState<string | null>(null)
  const [sending, setSending] = useState(false)
  const [error, setError] = useState<string | null>(null)
  const dateInput = useRef<HTMLInputElement>(null)
  const fileInput = useRef<HTMLInputElement>(null)
  const canSend = title.trim() && body.trim()

  const submit = async () => {
    setSending(true)
    setError(null)
    try {
      await send({
        id: uid(), title: title.trim(), body, photo, seal, signOff: '— me', rule,
        deliverAt: rule === 'date' ? new Date(date).getTime() : null,
        createdAt: Date.now(), deliveredAt: null, readAt: null, heartedAt: null,
      })
      show('Sealed and on its way')
      pop()
    } catch (e) {
      setError(e instanceof Error ? e.message : "Couldn't send the letter. Check your connection and try again.")
    } finally {
      setSending(false)
    }
  }

  const dateTitle = new Date(date).toLocaleString(undefined, { day: 'numeric', month: 'short', hour: 'numeric', minute: '2-digit' })

  return (
    <div className="pad" style={{ gap: 18 }}>
      <Header title="Write a letter" subtitle="Only you can see this screen"
        trailing={<button className="btn-text" aria-label="Sent letters" onClick={() => push({ name: 'sentLetters' })}>Sent</button>} />
      {error && <p className="t-cap" style={{ color: C.clay, padding: '10px 14px', borderRadius: 14, background: C.peach }}>{error}</p>}
      <Field label="Envelope title"><input className="input compact" value={title} placeholder="Open when you can't sleep" onChange={(e) => setTitle(e.target.value)} /></Field>
      <Field label="Your letter"><textarea className="textarea" rows={5} value={body} placeholder="Hey you, I hope today was gentle…" onChange={(e) => setBody(e.target.value)} /></Field>

      {photo ? (
        <div style={{ position: 'relative' }}>
          <img src={photo} alt="Attached photo" style={{ width: '100%', height: 120, objectFit: 'cover', borderRadius: 16, display: 'block' }} />
          <div style={{ position: 'absolute', top: 8, right: 8 }}><CircleButton icon="close" label="Remove photo" size={32} iconSize={16} fill={C.cream} onClick={() => setPhoto(null)} /></div>
        </div>
      ) : (
        <button className="btn-dashed compact press" onClick={() => fileInput.current?.click()}><Icon name="photo" size={20} />Add a photo</button>
      )}
      <input ref={fileInput} type="file" accept="image/*" hidden onChange={async (e) => {
        const f = e.target.files?.[0]
        if (f) setPhoto(await scalePhoto(f).catch(() => null))
        e.target.value = ''
      }} />

      <div className="stack" style={{ gap: 8 }}>
        <h2 className="t-section-sm">When should it arrive?</h2>
        <div className="grid2" style={{ gap: 8 }}>
          {DELIVERY_RULES.map((r) => (
            <button key={r.id} className={`select-tile arrival press ${rule === r.id ? 'on' : ''}`} aria-pressed={rule === r.id}
              onClick={() => { setRule(r.id); if (r.id === 'date') setTimeout(() => dateInput.current?.showPicker?.() ?? dateInput.current?.focus(), 0) }}>
              {r.id === 'date' && rule === 'date' ? dateTitle : r.title}
            </button>
          ))}
        </div>
        {rule === 'date' && (
          <input ref={dateInput} type="datetime-local" className="input compact" value={date} min={toLocalInput(Date.now())}
            onChange={(e) => e.target.value && setDate(e.target.value)} aria-label="Arrives" />
        )}
      </div>

      <div className="row" style={{ gap: 12 }}>
        <h2 className="t-section-sm grow">Wax seal</h2>
        <div className="row" style={{ gap: 2, marginRight: -4 }}>
          {SEALS.map((c) => <Swatch key={c.id} color={c.hex} label={`${c.label} seal`} on={seal === c.id} onClick={() => setSeal(c.id)} />)}
        </div>
      </div>
      <div className="spacer" />
      <PrimaryButton title={sending ? 'Sealing…' : 'Seal and send'} disabled={!canSend || sending} onClick={submit} />
    </div>
  )
}

function toLocalInput(t: number) {
  const d = new Date(t)
  d.setMinutes(d.getMinutes() - d.getTimezoneOffset())
  return d.toISOString().slice(0, 16)
}

export function SentLettersScreen() {
  const s = useApp()
  const status = (l: Letter) => {
    if (l.readAt) return `Read ${relativeDay(l.readAt).toLowerCase()}`
    if (l.deliveredAt) return `Delivered ${relativeDay(l.deliveredAt).toLowerCase()}`
    if (l.rule === 'afterNextSession') return 'Waiting for her next session'
    if (l.rule === 'bedtime') return 'Arrives at bedtime'
    if (l.rule === 'date') return `Arrives ${l.deliverAt ? new Date(l.deliverAt).toLocaleString(undefined, { day: 'numeric', month: 'short', hour: 'numeric', minute: '2-digit' }) : 'soon'}`
    return 'On its way'
  }
  return (
    <div className="pad" style={{ gap: 18 }}>
      <Header title="Sent letters" />
      {s.sentLetters.length === 0 && <p className="t-body muted">Nothing sent yet. Your first letter is waiting to be written.</p>}
      {[...s.sentLetters].sort((a, b) => b.createdAt - a.createdAt).map((l) => (
        <ListRow key={l.id} title={l.title} subtitle={status(l)}
          leading={<span style={{ width: 40, height: 40, borderRadius: 999, background: sealHex(l.seal), flex: 'none' }} />}
          trailing={l.heartedAt ? <span style={{ color: '#C2574A' }} aria-label="She sent a heart"><Icon name="heart" size={20} /></span> : null} />
      ))}
    </div>
  )
}
