import { useRef, useState } from 'react'
import { DecorIcon, GardenScene, groundPoint, normalise, sceneTransform, useSize } from '../art/Garden'
import { C, DECOR, MAX_DECORATIONS, SHOP_ORDER, refundFor, type DecorCategory, type DecorKind } from '../model/domain'
import { buyDecor, moveDecor, removeDecor, season, seedBalance, show, useApp } from '../model/store'
import { Chip, Header, Seeds, haptic, useShake } from '../ui'

const CATEGORIES: [DecorCategory, string][] = [['all', 'All'], ['flowers', 'Flowers'], ['lights', 'Lights'], ['seasonal', 'Seasonal']]

// While dragging, stop the page from scrolling under the finger.
let blockScroll = false
document.addEventListener('touchmove', (e) => { if (blockScroll) e.preventDefault() }, { passive: false })

export function DecorateScreen() {
  const s = useApp()
  const se = season(s)
  const [filter, setFilter] = useState<DecorCategory>('all')
  const [selected, setSelected] = useState<DecorKind | null>(null)
  const [message, setMessage] = useState<string | null>(null)
  const [shakes, shake] = useShake()
  const [cardDrag, setCardDrag] = useState<{ kind: DecorKind; x: number; y: number } | null>(null)
  const [itemDrag, setItemDrag] = useState<{ id: string; x: number; y: number } | null>(null)
  const [ref, size] = useSize<HTMLDivElement>()
  const t = sceneTransform('compact', size.w, size.h)
  const balance = seedBalance(s)

  const items = SHOP_ORDER.filter((k) => (DECOR[k].season == null || DECOR[k].season === se) && (filter === 'all' || DECOR[k].category === filter))
  const shown = s.decorations.map((d) => (itemDrag?.id === d.id ? { ...d, x: itemDrag.x, y: itemDrag.y } : d))

  const toScene = (clientX: number, clientY: number) => {
    const r = ref.current!.getBoundingClientRect()
    return { x: (clientX - r.left - t.tx) / t.s, y: (clientY - r.top - t.ty) / t.s }
  }
  const overPanel = (x: number, y: number) => {
    const r = ref.current?.getBoundingClientRect()
    return !!r && x >= r.left && x <= r.right && y >= r.top && y <= r.bottom
  }

  const canAfford = (k: DecorKind) => {
    if (balance >= DECOR[k].price) return true
    setMessage(`You need ${DECOR[k].price - balance} more seeds`)
    shake(k)
    return false
  }

  const justDragged = useRef(0)
  const select = (k: DecorKind) => {
    if (Date.now() - justDragged.current < 400) return
    setMessage(null)
    if (selected === k) { setSelected(null); return }
    if (canAfford(k)) { setSelected(k); haptic() }
  }

  /** Buys and places at a point in scene units. Items always land on the ground. */
  const place = (k: DecorKind, p: { x: number; y: number }) => {
    if (!canAfford(k)) return
    if (s.decorations.length >= MAX_DECORATIONS) { setMessage('The garden is full. Long-press an item to make room'); return }
    const n = normalise('compact', p)
    if (buyDecor(k, n.x, n.y)) { setSelected(null); setMessage(null); haptic(20) }
  }

  const remove = (id: string) => {
    const item = s.decorations.find((d) => d.id === id)
    if (!item) return
    const refund = refundFor(item.kind)
    removeDecor(id)
    haptic(30)
    show(refund > 0 ? `${DECOR[item.kind].name} removed · +${refund} seeds` : `${DECOR[item.kind].name} removed`)
  }

  // A short press on a card picks it up, so ordinary swipes still scroll.
  const cardPointer = (k: DecorKind) => (e: React.PointerEvent) => {
    const start = { x: e.clientX, y: e.clientY }
    let dragging = false
    const timer = window.setTimeout(() => { dragging = true; blockScroll = true; setCardDrag({ kind: k, x: start.x, y: start.y }) }, 150)
    const move = (ev: PointerEvent) => {
      if (!dragging) { if (Math.hypot(ev.clientX - start.x, ev.clientY - start.y) > 8) cleanup(); return }
      setCardDrag({ kind: k, x: ev.clientX, y: ev.clientY })
    }
    const up = (ev: PointerEvent) => {
      if (dragging && overPanel(ev.clientX, ev.clientY)) place(k, toScene(ev.clientX, ev.clientY))
      cleanup()
    }
    const cleanup = () => {
      clearTimeout(timer)
      if (dragging) justDragged.current = Date.now()
      blockScroll = false
      setCardDrag(null)
      window.removeEventListener('pointermove', move)
      window.removeEventListener('pointerup', up)
      window.removeEventListener('pointercancel', cleanup)
    }
    window.addEventListener('pointermove', move)
    window.addEventListener('pointerup', up)
    window.addEventListener('pointercancel', cleanup)
  }

  // Placed items: drag to move, long-press to remove.
  const itemPointer = (id: string, sizePx: number) => (e: React.PointerEvent) => {
    e.stopPropagation()
    const start = { x: e.clientX, y: e.clientY }
    let moved = false
    const timer = window.setTimeout(() => { if (!moved) { cleanup(); remove(id) } }, 600)
    const move = (ev: PointerEvent) => {
      if (!moved && Math.hypot(ev.clientX - start.x, ev.clientY - start.y) < 4) return
      moved = true
      clearTimeout(timer)
      const p = toScene(ev.clientX, ev.clientY + sizePx * 0.4)
      setItemDrag({ id, ...normalise('compact', p) })
    }
    const up = () => {
      setItemDrag((d) => { if (d) moveDecor(d.id, d.x, d.y); return null })
      cleanup()
    }
    const cleanup = () => {
      clearTimeout(timer)
      window.removeEventListener('pointermove', move)
      window.removeEventListener('pointerup', up)
      window.removeEventListener('pointercancel', up)
    }
    window.addEventListener('pointermove', move)
    window.addEventListener('pointerup', up)
    window.addEventListener('pointercancel', up)
  }

  const dropTargeted = cardDrag ? overPanel(cardDrag.x, cardDrag.y) : selected != null

  return (
    <div className="pad" style={{ gap: 16 }}>
      <Header title="Decorate" backLabel="Done" trailing={<Seeds count={balance} />} />
      <div ref={ref} className="scene-panel" style={{ height: 300, flex: 'none', touchAction: 'none' }}
        onClick={(e) => { if (selected) place(selected, toScene(e.clientX, e.clientY)) }} aria-label="Garden preview">
        <GardenScene season={se} decorations={shown} companion={s.companion} layout="compact" style={{ position: 'absolute', inset: 0 }} />
        <div style={{ position: 'absolute', inset: 0, borderRadius: 28, border: `2px dashed ${C.clay}`, opacity: dropTargeted ? 1 : 0, pointerEvents: 'none', transition: 'opacity .2s' }} />
        {size.w > 0 && shown.map((d) => {
          const foot = groundPoint('compact', d)
          const px = 48 * DECOR[d.kind].scale * t.s
          const hit = Math.max(44, px)
          return (
            <button key={d.id} aria-label={`${DECOR[d.kind].name}. Drag to move. Long-press to remove and get ${refundFor(d.kind)} seeds back`}
              onPointerDown={itemPointer(d.id, px)} onClick={(e) => e.stopPropagation()} onContextMenu={(e) => e.preventDefault()}
              style={{ position: 'absolute', width: hit, height: hit, left: foot.x * t.s + t.tx - hit / 2, top: foot.y * t.s + t.ty - px * 0.4 - hit / 2, touchAction: 'none', WebkitTouchCallout: 'none', userSelect: 'none' }} />
          )
        })}
      </div>
      <p className="t-cap" aria-live="polite" style={{ textAlign: 'center', fontWeight: 600, color: message ? C.clay : C.inkMuted }}>
        {message ?? (selected ? 'Tap the garden to place it' : 'Drag an item into the garden to place it')}
      </p>
      <div className="flow">
        {CATEGORIES.map(([c, label]) => <Chip key={c} title={label} on={filter === c} ink={c === 'all'} onClick={() => setFilter(c)} />)}
      </div>
      <div className="grid3">
        {items.map((k) => (
          <button key={`${k}-${shakes[k] ?? 0}`} className={`decor-card press ${selected === k ? 'on' : ''} ${shakes[k] ? 'shake' : ''}`}
            aria-pressed={selected === k} onClick={() => select(k)} onPointerDown={cardPointer(k)} onContextMenu={(e) => e.preventDefault()}
            style={{ opacity: cardDrag?.kind === k ? 0.5 : 1, WebkitTouchCallout: 'none', userSelect: 'none' }}>
            <DecorIcon kind={k} />
            <span className="t-chip">{DECOR[k].name}</span>
            <span className="price">{DECOR[k].price} seeds</span>
          </button>
        ))}
      </div>
      {cardDrag && (
        <div style={{ position: 'fixed', left: cardDrag.x - 28, top: cardDrag.y - 58, pointerEvents: 'none', zIndex: 60 }}>
          <DecorIcon kind={cardDrag.kind} size={56} />
        </div>
      )}
    </div>
  )
}
