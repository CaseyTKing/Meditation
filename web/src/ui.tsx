// Shared components (port of Garden/DesignSystem/Components).
import { useEffect, useState, type ReactNode } from 'react'
import { Icon, type IconName } from './art/Icon'
import { pop } from './model/store'

export function PrimaryButton({ title, icon, onClick, disabled, tint }: { title: string; icon?: IconName; onClick: () => void; disabled?: boolean; tint?: string }) {
  return (
    <button className="btn-primary press" onClick={onClick} disabled={disabled} style={tint && !disabled ? { background: tint } : undefined}>
      {icon && <Icon name={icon} size={22} />}{title}
    </button>
  )
}

export function SecondaryButton({ title, onClick, fill }: { title: string; onClick: () => void; fill?: string }) {
  return <button className="btn-secondary press" onClick={onClick} style={fill ? { background: fill } : undefined}>{title}</button>
}

export function CircleButton({ icon, label, onClick, size = 44, iconSize = 22, fill, tint }: {
  icon: IconName; label: string; onClick: () => void; size?: number; iconSize?: number; fill?: string; tint?: string
}) {
  return (
    <button className="btn-circle press" aria-label={label} onClick={onClick}
      style={{ width: size, height: size, ...(fill ? { background: fill } : {}), ...(tint ? { color: tint } : {}) }}>
      <Icon name={icon} size={iconSize} />
    </button>
  )
}

export function DashedButton({ title, icon = 'plus', onClick, compact }: { title: string; icon?: IconName; onClick: () => void; compact?: boolean }) {
  return <button className={`btn-dashed press ${compact ? 'compact' : ''}`} onClick={onClick}><Icon name={icon} size={20} />{title}</button>
}

export function Header({ title, subtitle, backLabel = 'Back', onBack, trailing, showBack = true }: {
  title: string; subtitle?: string; backLabel?: string; onBack?: () => void; trailing?: ReactNode; showBack?: boolean
}) {
  return (
    <div className="header">
      {showBack && <CircleButton icon="back" label={backLabel} onClick={onBack ?? pop} />}
      <div className="titles">
        <h1 className="t-screen">{title}</h1>
        {subtitle && <p className="t-cap muted">{subtitle}</p>}
      </div>
      {trailing}
    </div>
  )
}

export function Seeds({ count }: { count: number }) {
  return <div className="seeds" aria-label={`${count} seeds`}><Icon name="seed" size={18} /><span aria-hidden="true">{count} seeds</span></div>
}

export function Tile({ icon, fill, size = 40, iconSize = 22, round, color }: { icon: IconName; fill: string; size?: number; iconSize?: number; round?: boolean; color?: string }) {
  return <span className={`tile ${round ? 'round' : ''}`} style={{ background: fill, width: size, height: size, color }}><Icon name={icon} size={iconSize} /></span>
}

export function ListRow({ title, subtitle, leading, trailing, onClick, style }: {
  title: string; subtitle?: string; leading?: ReactNode; trailing?: ReactNode; onClick?: () => void; style?: React.CSSProperties
}) {
  const body = <>
    {leading}
    <span className="text"><span className="t-row">{title}</span>{subtitle && <span className="t-cap muted">{subtitle}</span>}</span>
    {trailing === undefined ? <span className="chev"><Icon name="chevron" size={20} /></span> : trailing}
  </>
  return onClick
    ? <button className="list-row press" onClick={onClick} style={style}>{body}</button>
    : <div className="list-row" style={style}>{body}</div>
}

export function Toggle({ title, subtitle, on, onChange, standalone = true }: { title: string; subtitle?: string; on: boolean; onChange: (v: boolean) => void; standalone?: boolean }) {
  return (
    <button className={`toggle-row ${standalone ? 'standalone' : ''}`} role="switch" aria-checked={on} onClick={() => onChange(!on)}>
      <span className="text"><span className="t-row">{title}</span>{subtitle && <span className="t-cap muted">{subtitle}</span>}</span>
      <span className={`switch ${on ? 'on' : ''}`} aria-hidden="true" />
    </button>
  )
}

export function ValueRow({ title, value, onClick }: { title: string; value: string; onClick: () => void }) {
  return (
    <button className="value-row press" onClick={onClick}>
      <span className="title t-row">{title}</span><span className="value">{value}</span>
      <span className="chev"><Icon name="chevron" size={20} /></span>
    </button>
  )
}

export function Chip({ title, on, ink, onClick }: { title: string; on: boolean; ink?: boolean; onClick: () => void }) {
  return <button className={`chip press ${on ? 'on' : ''} ${ink ? 'ink' : ''}`} aria-pressed={on} onClick={onClick}>{title}</button>
}

export function Segmented<T extends string | number>({ options, value, onChange }: { options: [T, string][]; value: T; onChange: (v: T) => void }) {
  return (
    <div className="segmented" role="tablist">
      {options.map(([v, label]) => (
        <button key={String(v)} role="tab" aria-selected={v === value} className={v === value ? 'on' : ''} onClick={() => onChange(v)}>{label}</button>
      ))}
    </div>
  )
}

export function Swatch({ color, on, label, size = 36, onClick, children }: { color: string; on: boolean; label: string; size?: number; onClick: () => void; children?: ReactNode }) {
  return (
    <button className={`swatch press ${on ? 'on' : ''}`} aria-label={label} aria-pressed={on} onClick={onClick}>
      <span style={{ width: size, height: size, background: color }}>{children}</span>
    </button>
  )
}

export function Field({ label, children }: { label: string; children: ReactNode }) {
  return <label className="field"><span className="t-label">{label}</span>{children}</label>
}

export function SuccessPill({ text }: { text: string }) {
  return <span className="success-pill"><Icon name="seed" size={18} />{text}</span>
}

/** A bottom sheet with a list of choices. */
export function Sheet({ title, onClose, children }: { title?: string; onClose: () => void; children: ReactNode }) {
  useEffect(() => {
    const onKey = (e: KeyboardEvent) => { if (e.key === 'Escape') onClose() }
    window.addEventListener('keydown', onKey)
    return () => window.removeEventListener('keydown', onKey)
  }, [onClose])
  return (
    <div className="sheet-backdrop" onClick={onClose}>
      <div className="sheet" role="dialog" aria-label={title} onClick={(e) => e.stopPropagation()}>
        <div className="grabber" />
        {title && <h2 className="t-card" style={{ marginBottom: 8 }}>{title}</h2>}
        {children}
      </div>
    </div>
  )
}

export function SheetOption({ title, selected, onClick, icon, destructive }: { title: string; selected?: boolean; onClick: () => void; icon?: IconName; destructive?: boolean }) {
  return (
    <button className="sheet-option press" onClick={onClick} style={destructive ? { color: '#B3261E' } : undefined}>
      {icon && <Icon name={icon} size={22} />}
      <span className="grow">{title}</span>
      {selected && <span style={{ color: 'var(--clay)' }}><Icon name="check" size={20} /></span>}
    </button>
  )
}

/** Plays a one-off shake when `trigger` changes. */
export function useShake(): [Record<string, number>, (key: string) => void] {
  const [shakes, setShakes] = useState<Record<string, number>>({})
  return [shakes, (key) => setShakes((s) => ({ ...s, [key]: (s[key] ?? 0) + 1 }))]
}

export const haptic = (ms = 10) => { try { navigator.vibrate?.(ms) } catch { /* not supported */ } }
