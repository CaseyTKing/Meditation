# Garden

A small, cosy iPhone meditation app: a seasonal garden with a sleeping companion, soundscapes,
seeds to decorate with, and love letters that arrive in the mailbox.

SwiftUI · SwiftData · AVAudioEngine · CloudKit · iOS 17+ · iPhone only · no third-party code.

## Run it in the Simulator

1. Open `Garden.xcodeproj` in Xcode 16 or later.
2. Pick the **Garden** scheme and an iPhone simulator (iPhone 17e is the 390 × 844 pt design size).
3. Run. It works without any setup:
   - The fonts are bundled.
   - Missing soundscape files are replaced by generated placeholder loops.
   - In Debug builds, **Simulate partner** is on, so the letter flow works on one device.
     Hold the mailbox in the garden for 1.5 s to write a letter.

Tests: **Product › Test** (or `xcodebuild test -scheme Garden -destination 'platform=iOS Simulator,name=iPhone 17e'`).
There are unit tests for seasons, seeds, sessions, delivery rules and persistence, plus UI tests for the
main flow, sounds, decorating and letters, and an accessibility audit of every screen.

## 1. Signing

You need a paid **Apple Developer Program** membership (99 USD a year). A free Apple ID can't use
iCloud (CloudKit) or push notifications, and the app relies on both for letters.

1. Select the **Garden** target, then **Signing & Capabilities**.
2. Set **Team** to your developer team. Leave **Automatically manage signing** on.
3. Change the **Bundle Identifier** from `app.garden.meditation` to something you own,
   e.g. `com.yourname.garden`. Do the same for `GardenTests` and `GardenUITests`.

## 2. iCloud container

1. Still in **Signing & Capabilities**, under **iCloud**, make sure **CloudKit** is ticked.
2. Under **Containers**, remove `iCloud.app.garden.meditation`, click **+** and create
   `iCloud.<your bundle id>` (e.g. `iCloud.com.yourname.garden`).
3. Update the identifier in code to match: `CloudLetters.containerID` in
   `Garden/Services/CloudLetters.swift`.
4. **Push Notifications** and **Background Modes → Audio, Remote notifications** are already set up.

The CloudKit schema (`Letter` and `Reaction` record types) is created automatically the first time
a letter is sent from a Debug build. **Before TestFlight or a Release build**, open the
[CloudKit Console](https://icloud.developer.apple.com), choose your container and click
**Deploy Schema Changes…** so the production environment knows about these record types.

## 3. Audio and fonts

- **Soundscapes:** drop seamless `.m4a` loops into `Garden/Resources/Audio/`, named
  `rain.m4a`, `fire.m4a`, `forest.m4a`, `ocean.m4a`, `leaves.m4a`, `crickets.m4a`, `purr.m4a`,
  `wind.m4a` and `snoring.m4a`. See `Garden/Resources/Audio/README.md` for the format and for
  where to find CC0 sounds. Any file that's missing keeps its generated placeholder.
- **Fonts:** Fredoka, Nunito and Caveat (SIL Open Font License) are already in
  `Garden/Resources/Fonts/` and registered in `Config/Info.plist`. Nothing to do.

New files in `Garden/` are picked up automatically (the project uses synchronized folders).

## 4. Pair the two phones

Letters go from the **writer** (you) to the **listener** (her). Both phones need the app,
signed in to iCloud.

1. On **your** phone: **Settings (gear) → Pair with your partner → I'm writing letters**.
2. The share sheet opens. Send her the invitation in **Messages**.
3. On **her** phone: tap the invitation. Garden opens and says it's paired.
4. To write: on your phone, **hold the mailbox in the garden for 1.5 s**. The screen only opens
   for the writer.

Notes:

- In a Debug build, turn off **Settings → Pair with your partner → Simulate partner** on your
  phone before pairing for real. Release builds always use iCloud.
- She sees letters according to the rule you pick: right now, after her next session, tonight at
  bedtime (her reminder time, or 21:30), or a date. Her phone works out the timing.
- When she taps **Send a heart back**, you get "💛 She loved your letter". You can see delivered,
  read and heart states under **Sent** on the Write screen.

## 5. Install it on her iPhone

Both options need the paid Developer Program.

**TestFlight (easiest for her, updates are one tap):**

1. In Xcode: **Product › Archive**, then **Distribute App → TestFlight & App Store**.
2. In [App Store Connect](https://appstoreconnect.apple.com), create the app record if asked,
   then under **TestFlight** add her Apple ID email as an internal or external tester.
   External testers need a short Beta App Review the first time.
3. She installs the **TestFlight** app and accepts the invite. Builds last 90 days; upload a new
   one before then.

**Direct install (her phone plugged into your Mac):**

1. On her iPhone: **Settings › Privacy & Security › Developer Mode** → on (it restarts).
2. Plug it in, select it as the run destination in Xcode and press **Run**.
3. A development install keeps working for a year, then needs re-installing.

Remember **Deploy Schema Changes** in the CloudKit Console (step 2) before either option,
otherwise letters won't sync on the production environment that TestFlight uses.

## Project layout

```
Garden/
  App/            GardenApp, AppState, RootView, AppDelegate, Copy (species wording)
  DesignSystem/   Colors, Typography, Spacing, Components/, ComponentGallery
  Illustrations/  SVG renderer, GardenScene, Companion/ (cats, dogs, accessories), DecorItems, Icons
  Features/       Welcome, Garden, Meditate, Sounds, Decorate, Mail, Companion, Settings
  Models/         Domain types, SwiftData records, CompanionAppearance
  Services/       Season, Store, SeedLedger, Session, AudioEngine, PlaceholderSynth,
                  LetterService, LetterDelivery, CloudLetters, Notifications
  Resources/      Fonts/, Audio/, Assets.xcassets, Localizable.xcstrings
Config/           Info.plist, Garden.entitlements
design/           The original mockups (source of truth for layout, copy and colours)
```

## Debug helpers

Launch arguments (Debug builds only; set them under **Product › Scheme › Edit Scheme › Run › Arguments**):

| Argument | Effect |
|---|---|
| `-screen garden` (or `welcome`, `picker`, `player`, `complete`, `sounds`, `mixer`, `decorate`, `mailbox`, `letter`, `send`, `settings`, `companion`) | Opens that screen with sample data |
| `-screen components` / `scenes` / `companions` / `accessories` / `decor` | Galleries of components and illustrations |
| `-season winter`, `-species dog`, `-read`, `-empty` | Variations for `-screen` |
| `-timeScale 60` | Sessions run 60× faster |
| `-freshInstall` | Starts from an empty, in-memory store |
| `-renderIcon` | Writes the app icon PNG to the app's Documents folder |
