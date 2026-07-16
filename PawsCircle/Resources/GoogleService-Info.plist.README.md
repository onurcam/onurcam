# GoogleService-Info.plist goes here

The real `GoogleService-Info.plist` is **not** committed to git (see `.gitignore`).

1. Firebase console → Project settings → Your apps → the iOS app
   (`au.com.seomax.PawsCircle`).
2. Download `GoogleService-Info.plist`.
3. Drop it into this folder (`PawsCircle/Resources/`). With Xcode 16
   synchronized folders it's picked up automatically — no target-membership
   step needed.

Full setup: see `docs/SETUP.md` at the repo root.
