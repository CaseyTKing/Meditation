// Icons on the 24×24 grid, from the design files.

export type IconName =
  | 'back' | 'chevron' | 'close' | 'seed' | 'lotus' | 'sounds' | 'decorate' | 'mail' | 'mailOpen' | 'sleep' | 'breathe'
  | 'rain' | 'fire' | 'forest' | 'ocean' | 'leaves' | 'crickets' | 'wind' | 'purr' | 'snoring'
  | 'play' | 'pause' | 'plus' | 'photo' | 'heart' | 'gear' | 'check'

const P: Record<IconName, JSX.Element> = {
  back: <path d="M15 6l-6 6 6 6" />,
  chevron: <path d="M9 6l6 6-6 6" />,
  close: <><path d="M6 6l12 12" /><path d="M18 6L6 18" /></>,
  seed: <><path d="M12 21v-8" /><path d="M12 13c0-4 3-7 7-7 0 4-3 7-7 7z" /><path d="M12 15c0-3-2.5-5.5-6-5.5 0 3 2.5 5.5 6 5.5z" /></>,
  lotus: <><path d="M12 20c-4 0-8-2-9-6 3 0 6 1 9 4 3-3 6-4 9-4-1 4-5 6-9 6z" /><path d="M12 18c-2-2-3-5-3-8 1-2 2-4 3-6 1 2 2 4 3 6 0 3-1 6-3 8z" /></>,
  sounds: <><path d="M3 12h2" /><path d="M7 8v8" /><path d="M11 5v14" /><path d="M15 9v6" /><path d="M19 11v2" /></>,
  decorate: <><circle cx="12" cy="9" r="2.5" /><path d="M12 6.5c0-2 1-3.5 2.5-3.5S17 4.5 15.5 7" /><path d="M9.5 9c-2 0-3.5-1-3.5-2.5S7.5 4 9.5 5.5" /><path d="M14.5 9c2 0 3.5 1 3.5 2.5s-1.5 2.5-3.5 1" /><path d="M12 11.5V21" /><path d="M12 17c-2-2-4-2-5-1" /></>,
  mail: <><rect x="3" y="5" width="18" height="14" rx="2" /><path d="M3 7l9 6 9-6" /></>,
  mailOpen: <><path d="M3 9l9-6 9 6v10a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z" /><path d="M3 9l9 6 9-6" /></>,
  sleep: <path d="M20 14A8 8 0 1 1 10 4a6 6 0 0 0 10 10z" />,
  crickets: <path d="M20 14A8 8 0 1 1 10 4a6 6 0 0 0 10 10z" />,
  breathe: <><path d="M4 8h10a3 3 0 1 0-3-3" /><path d="M4 12h14a3 3 0 1 1-3 3" /><path d="M4 16h6" /></>,
  wind: <><path d="M3 8h11a3 3 0 1 0-3-3" /><path d="M3 12h15a3 3 0 1 1-3 3" /><path d="M3 16h7" /></>,
  rain: <><path d="M7 15a4 4 0 1 1 .5-8A5 5 0 0 1 17 8a3.5 3.5 0 0 1 0 7z" /><path d="M8 18v2" /><path d="M12 18v2" /><path d="M16 18v2" /></>,
  fire: <path d="M12 22c4 0 6-2.5 6-6 0-4-3-6-4-9-1 2-2 3-3 3 0-2-1-4-2-5-1 3-3 5-3 9 0 4.5 2 8 6 8z" />,
  forest: <><path d="M12 22v-5" /><path d="M12 3l6 8H6z" /><path d="M12 8l7 9H5z" /></>,
  ocean: <><path d="M2 10c2.5 0 2.5 2 5 2s2.5-2 5-2 2.5 2 5 2 2.5-2 5-2" /><path d="M2 15c2.5 0 2.5 2 5 2s2.5-2 5-2 2.5 2 5 2 2.5-2 5-2" /></>,
  leaves: <><path d="M5 19c0-9 6-14 15-14 0 9-5 15-14 15" /><path d="M5 19l8-8" /></>,
  purr: <><circle cx="12" cy="13" r="7" /><path d="M8 7L6 3" /><path d="M16 7l2-4" /><path d="M9.5 15q2.5 2 5 0" /></>,
  snoring: <><path d="M4 9h6l-6 7h6" /><path d="M14 4h6l-6 7h6" /></>,
  play: <path d="M8 5l11 7-11 7z" fill="currentColor" />,
  pause: <><rect x="6" y="5" width="4" height="14" rx="1.5" fill="currentColor" stroke="none" /><rect x="14" y="5" width="4" height="14" rx="1.5" fill="currentColor" stroke="none" /></>,
  plus: <><path d="M12 5v14" /><path d="M5 12h14" /></>,
  photo: <><rect x="3" y="5" width="18" height="14" rx="2" /><circle cx="9" cy="10" r="1.6" /><path d="M21 16l-5-5-8 8" /></>,
  heart: <path d="M12 21s-7-4.5-9.5-9A5 5 0 0 1 12 6a5 5 0 0 1 9.5 6C19 16.5 12 21 12 21z" fill="currentColor" />,
  gear: <><circle cx="12" cy="12" r="3" /><path d="M19.4 15a1.7 1.7 0 0 0 .3 1.8l.1.1a2 2 0 1 1-2.8 2.8l-.1-.1a1.7 1.7 0 0 0-1.8-.3 1.7 1.7 0 0 0-1 1.5V21a2 2 0 1 1-4 0v-.1a1.7 1.7 0 0 0-1.1-1.5 1.7 1.7 0 0 0-1.8.3l-.1.1a2 2 0 1 1-2.8-2.8l.1-.1a1.7 1.7 0 0 0 .3-1.8 1.7 1.7 0 0 0-1.5-1H3a2 2 0 1 1 0-4h.1a1.7 1.7 0 0 0 1.5-1.1 1.7 1.7 0 0 0-.3-1.8l-.1-.1a2 2 0 1 1 2.8-2.8l.1.1a1.7 1.7 0 0 0 1.8.3H9a1.7 1.7 0 0 0 1-1.5V3a2 2 0 1 1 4 0v.1a1.7 1.7 0 0 0 1 1.5 1.7 1.7 0 0 0 1.8-.3l.1-.1a2 2 0 1 1 2.8 2.8l-.1.1a1.7 1.7 0 0 0-.3 1.8V9a1.7 1.7 0 0 0 1.5 1H21a2 2 0 1 1 0 4h-.1a1.7 1.7 0 0 0-1.5 1z" /></>,
  check: <path d="M5 12l5 5 9-10" />,
}

export function Icon({ name, size = 22, strokeWidth = 2 }: { name: IconName; size?: number; strokeWidth?: number }) {
  return (
    <svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth={strokeWidth}
      strokeLinecap="round" strokeLinejoin="round" aria-hidden="true" style={{ flex: 'none', display: 'block' }}>
      {P[name]}
    </svg>
  )
}

export const LAYER_ICON = {
  rain: 'rain', fire: 'fire', forest: 'forest', ocean: 'ocean', leaves: 'leaves', crickets: 'crickets',
  purr: 'purr', wind: 'wind', snoring: 'snoring',
} as const

export const SESSION_ICON = { calm: 'lotus', sleep: 'sleep', breathe: 'breathe' } as const
