# Progress

What's been done on Garden, newest first, and what's next.
Update this file whenever work is committed (see `CLAUDE.md`).

## Next steps

- [ ] Join the paid Apple Developer Program (needed for iCloud, push and installing on her phone)
- [ ] Signing: set the Team and change the bundle ID from `app.garden.meditation` (app, tests, UI tests)
- [ ] Create the iCloud container and update `CloudLetters.containerID` to match
- [ ] Add the 9 real soundscape loops to `Garden/Resources/Audio/` (only placeholders now)
- [ ] Test on your own iPhone, then turn off **Simulate partner** and pair both phones
- [ ] Deploy the CloudKit schema in the CloudKit Console
- [ ] Install on her iPhone (TestFlight or direct install)
- [ ] Decide on the final app name ("Garden" is a placeholder)
- [ ] Optional: design the Companion screen in Figma (it was built from the spec)

## Done

### 2026-10-22 — Backup
- Private GitHub repo `CaseyTKing/Meditation` created with the full history
- Added this progress log and `CLAUDE.md`

### 2026-10-21 — First build (phases 1–10)
1. **Foundation:** Xcode project (Swift 6, iOS 17), bundled fonts, colour/type/spacing tokens, components with a gallery, SeasonService
2. **Illustrations:** garden scene for all four seasons, cats and dogs with all coats, faces and accessories, decor items
3. **Screens:** all 15 designed screens plus the new Companion screen, with sample data and navigation
4. **Data:** SwiftData storage, seed ledger (5 starter seeds, 1 per 3 min, daily bonus), Welcome first-run flow, daily reminders
5. **Meditation audio:** audio engine with spatial audio on headphones, placeholder loops, crossfades, sleep timer, lock-screen controls
6. **Sounds:** presets, live mixer preview, saved mixes
7. **Garden life:** buy, place, drag and remove decorations; Companion screen with accessories shop
8. **Letters:** delivery rules, notifications, hearts back, Simulate-partner mode, CloudKit sharing between two phones
9. **Polish:** passes Xcode's accessibility audit, Dynamic Type, app icon, launch screen, UI smoke test
10. **Hand-off:** README with signing, iCloud, audio, pairing and install steps; no build warnings
