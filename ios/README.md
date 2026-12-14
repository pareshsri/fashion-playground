# Fashion Playground — iOS

A native SwiftUI version of the three games: Spot the Difference, Then vs Now, and One Image, Three Stories.
It uses iOS 17+ and needs no third-party packages. All photos and data are bundled, so it works offline.

## Native pieces used
- `NavigationStack` with a zoom transition from the game card on iOS 18 (a plain push on iOS 17).
- Material blur on result stamps and on the Then vs Now curtain.
- `contentTransition(.numericText)` on the timer and the score.
- SF Symbols effects (`pulse`, `bounce`, `replace`).
- `scrollTransition` and `scrollPosition` for the card deck.
- Sheets with detents.
- `ShareLink`, `swipeActions`, `ContentUnavailableView`.
- Haptics on every tap, find, miss and reveal. System click sounds, with a toggle on Home.

## Run it on your iPhone
1. On a Mac with **Xcode 16 or later**, open `ios/FashionPlayground.xcodeproj`.
2. Select the **FashionPlayground** target, open **Signing & Capabilities**, and pick your **Team**.
3. If Xcode says the bundle id is taken, change `com.pareshsri.fashionplayground` to something unique.
4. Plug in your iPhone (or pick a simulator) and press **Run** (⌘R).

## Send it to TestFlight
1. In [App Store Connect](https://appstoreconnect.apple.com) → **Apps** → **+** → **New App**, choose iOS.
   Give it a name and pick the same bundle id as in Xcode.
2. In Xcode, set the run destination to **Any iOS Device (arm64)**.
3. Choose **Product → Archive**. When the Organizer opens, choose **Distribute App → TestFlight & App Store → Distribute**.
4. After processing, which takes about 5–15 minutes, the build appears under **TestFlight** in App Store Connect.
   Add yourself under **Internal Testing** and install it with the TestFlight app.

Every new upload needs a higher build number. Bump **Build** in the target's **General** tab, or `CURRENT_PROJECT_VERSION`.

The app declares no non-exempt encryption (`ITSAppUsesNonExemptEncryption = NO`), so TestFlight won't ask about export compliance.

## Continuous build check
`.github/workflows/ios-build.yml` compiles the app for the simulator on a GitHub macOS runner. It runs on every push that touches `ios/`, without signing.

## Layout
```
FashionPlayground/
  FashionPlaygroundApp.swift   app entry, navigation
  Model/      Catalog (bundled JSON + photos), AppState (saved, progress), Stories (deal logic), Feedback (haptics/sound)
  Views/      Home, Spot, ThenNow, Stories, Saved, shared Components
  Resources/  Data/*.json, Photos/*.webp, Spot/*.webp — exported from the web build
```
Photos come from Wikimedia Commons, and each game credits them from its ⓘ button.
