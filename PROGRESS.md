# Progress

What's been done on RimySpace (the Garden project), newest first, and what's next.
Update this file whenever work is committed (see `CLAUDE.md`).

## Next steps

- [ ] Build and run all tests in Xcode with `LETTERS` off
- [ ] Polish pass (design match, motion, haptics, audio, accessibility, performance)
- [ ] Install on both iPhones with the Personal Team (README §1–2)
- [ ] On a real phone: audio keeps playing while locked, lock-screen controls, haptics, the 7-day refresh
- [ ] Add the 9 real soundscape loops to `Garden/Resources/Audio/` (only placeholders now)
- [ ] Optional: design the Companion screen in Figma (it was built from the spec)

## Done

### 2026-10-23 — Moved into the vault
- Project now lives in `~/Documents/AI_Brain/Meditation/code` (was `~/Developer/Garden`); scripts and the smoke test point there
- Accessibility audit retries a cold-simulator timeout once and ignores the breath prompt mid-fade

### 2026-10-22 — Free install, letters archived
- Letters, pairing, hearts, Mailbox, Open letter, Write, Sent and Simulate partner are behind the `LETTERS` compilation condition (off); nothing imports CloudKit with it off; stored letters are kept
- `Config/Garden.entitlements` is empty; the old one is `Config/GardenLetters.entitlements`; `Info.plist` no longer has `remote-notification`, `CKSharingSupported` or the photo-library text
- Garden: no letter row, mailbox is scenery. Settings: no letter alerts or pairing. Complete: no letter reveal. Welcome and About copy no longer mention letters or iCloud
- App name **RimySpace** (home screen, notifications, lock screen); bundle ID `com.caseyking.garden`
- README rewritten for a free Apple ID: signing, installing, the 7-day refresh, bringing letters back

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
