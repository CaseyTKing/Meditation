import { useEffect } from 'react'
import { PALETTES } from './model/domain'
import { season, useApp, type Route } from './model/store'
import { GardenScreen } from './screens/Garden'
import { WelcomeScreen } from './screens/Welcome'
import { CompleteScreen, PickerScreen, PlayerScreen } from './screens/Meditate'
import { MixerScreen, SoundsScreen } from './screens/Sounds'
import { DecorateScreen } from './screens/Decorate'
import { CompanionScreen } from './screens/Companion'
import { LetterScreen, MailboxScreen, SendLetterScreen, SentLettersScreen } from './screens/Mail'
import { AboutScreen, PairingScreen, SettingsScreen } from './screens/Settings'

function routeView(r: Route) {
  switch (r.name) {
    case 'picker': return <PickerScreen />
    case 'sounds': return <SoundsScreen pickerMode={r.pickerMode} />
    case 'mixer': return <MixerScreen id={r.id} />
    case 'decorate': return <DecorateScreen />
    case 'mailbox': return <MailboxScreen />
    case 'sendLetter': return <SendLetterScreen />
    case 'sentLetters': return <SentLettersScreen />
    case 'settings': return <SettingsScreen />
    case 'companion': return <CompanionScreen />
    case 'pairing': return <PairingScreen />
    case 'about': return <AboutScreen />
  }
}

export function App() {
  const s = useApp()
  const accent = PALETTES[season(s)].accent
  const top = s.path[s.path.length - 1]
  const letter = s.openLetterId ? s.letters.find((l) => l.id === s.openLetterId) : null

  useEffect(() => { document.documentElement.style.setProperty('--season-accent', accent) }, [accent])

  // Status bar colour follows the screen on top.
  const night = !!s.activeSession
  useEffect(() => {
    document.querySelector('meta[name="theme-color"]')?.setAttribute('content', night ? '#2E2420' : letter ? '#F4D8C2' : '#FBF5EE')
  }, [night, letter])

  return (
    <div className="app">
      {/* Only the top screen is mounted; each keeps its place by remounting from state. */}
      {!top && <div className="screen" key="garden"><GardenScreen /></div>}
      {top && <div className="screen enter" key={s.path.length + top.name}>{routeView(top)}</div>}
      {!s.hasOnboarded && <div className="screen cover"><WelcomeScreen /></div>}
      {s.activeSession && <PlayerScreen key={s.activeSession.id} config={s.activeSession} />}
      {s.completedSession && <CompleteScreen result={s.completedSession} />}
      {letter && <LetterScreen key={letter.id} letter={letter} />}
      {s.toast && <div className="toast" role="status">{s.toast}</div>}
    </div>
  )
}
