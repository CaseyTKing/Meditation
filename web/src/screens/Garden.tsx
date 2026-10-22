import { useRef, useState } from 'react'
import { Icon } from '../art/Icon'
import { GardenScene, companionRect, sceneTransform, useSize } from '../art/Garden'
import { PALETTES, SEASON_SUBTITLE, greeting } from '../model/domain'
import { isWriter, push, season, seedBalance, unreadLetters, useApp } from '../model/store'
import { ListRow, PrimaryButton, Seeds, Tile, haptic } from '../ui'

const MAILBOX = { x: 262, y: 252, w: 80, h: 124 }

export function GardenScreen() {
  const s = useApp()
  const se = season(s)
  const p = PALETTES[se]
  const unread = unreadLetters(s).length > 0
  const [wakeAt, setWakeAt] = useState<number | null>(null)
  const [ref, size] = useSize<HTMLDivElement>()
  const hold = useRef<number | undefined>(undefined)
  const held = useRef(false)

  const t = sceneTransform('home', size.w, size.h)
  const box = (r: { x: number; y: number; w: number; h: number }) => ({
    left: r.x * t.s + t.tx, top: r.y * t.s + t.ty, width: r.w * t.s, height: r.h * t.s,
  })
  const wake = () => { setWakeAt(performance.now() / 1000); haptic() }

  // The writer's hidden entry: hold the mailbox for 1.5 s.
  const startHold = () => {
    held.current = false
    hold.current = window.setTimeout(() => {
      if (isWriter()) { held.current = true; haptic(30); push({ name: 'sendLetter' }) }
    }, 1500)
  }
  const endHold = () => clearTimeout(hold.current)

  return (
    <div className="pad" style={{ gap: 16 }}>
      <div className="row" style={{ gap: 8 }}>
        <div className="stack grow" style={{ gap: 2, minWidth: 0 }}>
          <h1 className="t-home">{greeting()}</h1>
          <p className="t-sub muted">{SEASON_SUBTITLE[se]}</p>
        </div>
        <button className="press" aria-label="Settings" onClick={() => push({ name: 'settings' })}
          style={{ width: 44, height: 44, display: 'flex', alignItems: 'center', justifyContent: 'center', margin: '0 -6px' }}>
          <Icon name="gear" size={24} />
        </button>
        <Seeds count={seedBalance(s)} />
      </div>

      <div ref={ref} className="scene-panel" style={{ flex: '1 1 auto', minHeight: 300 }}>
        <GardenScene season={se} decorations={s.decorations} companion={s.companion} unread={unread} wakeAt={wakeAt}
          style={{ position: 'absolute', inset: 0 }} />
        {size.w > 0 && <>
          <button aria-label={`Pet ${s.companion.name}`} onClick={wake} style={{ position: 'absolute', ...box(companionRect('home')) }} />
          <button aria-label="Mailbox" style={{ position: 'absolute', ...box(MAILBOX), touchAction: 'none', WebkitUserSelect: 'none', userSelect: 'none', WebkitTouchCallout: 'none' }}
            onPointerDown={startHold} onPointerUp={endHold} onPointerLeave={endHold} onPointerCancel={endHold}
            onContextMenu={(e) => e.preventDefault()}
            onClick={() => { if (!held.current) push({ name: 'mailbox' }) }} />
        </>}
      </div>

      {unread && (
        <ListRow onClick={() => push({ name: 'mailbox' })} title="A new letter is waiting" subtitle="Check the mailbox"
          leading={<Tile icon="mail" fill={p.sky} round />} />
      )}
      <PrimaryButton title="Meditate" icon="lotus" tint={p.accent} onClick={() => push({ name: 'picker' })} />
      <div className="row" style={{ gap: 12 }}>
        <button className="btn-action press" onClick={() => push({ name: 'sounds', pickerMode: false })}><Icon name="sounds" size={20} />Sounds</button>
        <button className="btn-action press" onClick={() => push({ name: 'decorate' })}><Icon name="decorate" size={20} />Decorate</button>
      </div>
    </div>
  )
}
