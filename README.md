# RimySpace

A small, cosy iPhone meditation app: a seasonal garden with a sleeping companion, soundscapes,
and seeds to decorate with. (The Xcode project and code are still called **Garden**.)

SwiftUI · SwiftData · AVAudioEngine · iOS 17+ · iPhone only · no third-party code.
Installs with a **free Apple ID**: no paid Developer Program needed.

**Letters are archived for now.** The code is all still here behind the `LETTERS` compilation
condition, which is off. See [Bringing letters back](#bringing-letters-back).

## Run it in the Simulator

1. Open `Garden.xcodeproj` in Xcode 16 or later.
2. Pick the **Garden** scheme and an iPhone simulator (iPhone 17e is the 390 × 844 pt design size).
3. Run. It works without any setup:
   - The fonts are bundled.
   - Missing soundscape files are replaced by generated placeholder loops.

Tests: **Product › Test** (or `xcodebuild test -scheme Garden -destination 'platform=iOS Simulator,name=iPhone 17e'`).
There are unit tests for seasons, seeds, sessions and persistence, plus UI tests for the main flow,
sounds and decorating, and an accessibility audit of every screen.

## 1. Signing with a free Apple ID

1. Xcode › **Settings › Accounts** › **+** › Apple ID, and sign in.
2. Select the **Garden** target › **Signing & Capabilities**. Leave **Automatically manage signing**
   on and set **Team** to your name **(Personal Team)**.
3. The bundle identifier is `com.caseyking.garden`. If Xcode says it's taken, change it (and the
   `GardenTests` / `GardenUITests` ones) to something else unique.

The app uses no capabilities a free team can't have: no iCloud and no push. Background audio and
local notifications (the daily reminder) work as normal.

## 2. Install it on an iPhone

Do this on your phone and on hers.

1. Plug the iPhone into the Mac and tap **Trust** on the phone.
2. On the iPhone: **Settings › Privacy & Security › Developer Mode** › on. It restarts; confirm
   **Turn On** afterwards. (The switch only appears once the phone has been plugged into Xcode.)
3. In Xcode, pick the iPhone as the run destination and press **Run**.
4. The first time, the phone refuses to open the app. Go to **Settings › General ›
   VPN & Device Management**, tap your Apple ID under **Developer App** and choose **Trust**.
   Then open RimySpace.

## 3. The 7-day refresh

A free install **stops opening after 7 days**. To refresh it, plug the phone in and press **Run**
again. Her garden, seeds, sessions and mixes are kept: reinstalling over the top doesn't erase data.
(Deleting the app does.)

To refresh without a cable, [SideStore](https://sidestore.io) or [AltStore](https://altstore.io)
can re-sign the app over Wi-Fi every few days. Optional.

Free-team limits: **3 of your apps** per device at once, and a limited number of **new bundle IDs
per week** (only matters if you keep changing it).

## 4. Audio and fonts

- **Soundscapes:** drop seamless `.m4a` loops into `Garden/Resources/Audio/`, named
  `rain.m4a`, `fire.m4a`, `forest.m4a`, `ocean.m4a`, `leaves.m4a`, `crickets.m4a`, `purr.m4a`,
  `wind.m4a` and `snoring.m4a`. See `Garden/Resources/Audio/README.md` for the format and for
  where to find CC0 sounds. Any file that's missing keeps its generated placeholder.
- **Fonts:** Fredoka, Nunito and Caveat (SIL Open Font License) are already in
  `Garden/Resources/Fonts/` and registered in `Config/Info.plist`. Nothing to do.

New files in `Garden/` are picked up automatically (the project uses synchronized folders).

## Bringing letters back

Letters need iCloud (CloudKit) and push, so they need the paid **Apple Developer Program**
(99 USD a year), or a rewrite onto another backend.

1. **Garden** target › **Build Settings › Swift Compiler – Custom Flags › Active Compilation
   Conditions**: add `LETTERS` to Debug and Release. Add it to `GardenTests` and `GardenUITests` too.
2. **Code Signing Entitlements**: change `Config/Garden.entitlements` to
   `Config/GardenLetters.entitlements`, then set **Team** to your paid developer team.
3. In `Config/Info.plist`, add back:
   - `remote-notification` under `UIBackgroundModes` (next to `audio`)
   - `CKSharingSupported` = `YES`
   - `NSPhotoLibraryUsageDescription` = "Choose a photo to tuck inside your letter."
4. **Signing & Capabilities › iCloud**: create the container `iCloud.com.caseyking.garden` and set
   `CloudLetters.containerID` in `Garden/Services/CloudLetters.swift` to match.
5. Letters already stored on the phone were kept, so they reappear.
6. Pairing: **Settings › Pair with your partner › I'm writing letters** on your phone, send her the
   invitation in Messages, she taps it. Hold the mailbox in the garden for 1.5 s to write. In Debug,
   turn off **Simulate partner** first.
7. Before TestFlight or a Release build, **Deploy Schema Changes…** in the
   [CloudKit Console](https://icloud.developer.apple.com).

## Project layout

```
Garden/
  App/            GardenApp, AppState, RootView, AppDelegate, Copy (species wording)
  DesignSystem/   Colors, Typography, Spacing, Components/, ComponentGallery
  Illustrations/  SVG renderer, GardenScene, Companion/ (cats, dogs, accessories), DecorItems, Icons
  Features/       Welcome, Garden, Meditate, Sounds, Decorate, Mail (archived), Companion, Settings
  Models/         Domain types, SwiftData records, CompanionAppearance
  Services/       Season, Store, SeedLedger, Session, AudioEngine, PlaceholderSynth,
                  Notifications; LetterService, LetterDelivery, CloudLetters (archived)
  Resources/      Fonts/, Audio/, Assets.xcassets, Localizable.xcstrings
Config/           Info.plist, Garden.entitlements (empty), GardenLetters.entitlements (for letters)
design/           The original mockups (source of truth for layout, copy and colours)
```

## Debug helpers

Launch arguments (Debug builds only; set them under **Product › Scheme › Edit Scheme › Run › Arguments**):

| Argument | Effect |
|---|---|
| `-screen garden` (or `welcome`, `picker`, `player`, `complete`, `sounds`, `mixer`, `decorate`, `settings`, `companion`; `mailbox`, `letter`, `send` with `LETTERS` on) | Opens that screen with sample data |
| `-screen components` / `scenes` / `companions` / `accessories` / `decor` | Galleries of components and illustrations |
| `-season winter`, `-species dog`, `-read`, `-empty` | Variations for `-screen` |
| `-timeScale 60` | Sessions run 60× faster |
| `-freshInstall` | Starts from an empty, in-memory store |
| `-renderIcon` | Writes the app icon PNG to the app's Documents folder |
