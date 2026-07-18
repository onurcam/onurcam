# Paws Circle — Setup Guide

Everything needed to go from this repo to a TestFlight build.

## 1. Prerequisites

- **Xcode 16+** on macOS (the project uses Xcode 16 synchronized folders).
- An Apple Developer account for **ONUR ECOMMERCE GROUP LLC**.
- A Google account for the Firebase console.

## 2. Firebase project

1. [console.firebase.google.com](https://console.firebase.google.com) → **Add project** (e.g. `paws-circle`). Analytics optional — the app doesn't use it.
2. **Add app → iOS**, bundle ID `au.com.seomax.PawsCircle`.
3. Download **GoogleService-Info.plist** and drop it into `PawsCircle/Resources/`
   (it's gitignored — never commit it). Synchronized folders pick it up automatically.
4. **Authentication → Sign-in method → Apple → Enable.** No extra config needed
   for native iOS Sign in with Apple.
5. **Firestore Database → Create database** (production mode, pick a region —
   `australia-southeast1` fits the initial circle).
6. **Storage → Get started** (same region).

## 3. Deploy security rules

```bash
cd firebase
npm install
npx firebase login
npx firebase use --add        # select your project
npx firebase deploy --only firestore:rules,storage
```

Rules were developed against the emulator; run the 50-test suite anytime with:

```bash
cd firebase && npm test
```

## 4. Xcode signing & capabilities

1. Open `PawsCircle.xcodeproj`. First build resolves the Firebase SPM package.
2. Target **PawsCircle → Signing & Capabilities**: select the team. The
   entitlements file already declares **Sign in with Apple** and
   **Associated Domains**.
3. In [developer.apple.com](https://developer.apple.com) the App ID
   `au.com.seomax.PawsCircle` needs the **Sign in with Apple** and
   **Associated Domains** capabilities (Xcode automatic signing usually
   registers these for you).

## 5. Universal Links

The invite links look like `https://pawscircle.seomax.com.au/join/{CODE}`.

1. Host the contents of `web/` at that domain over HTTPS:
   - `/.well-known/apple-app-site-association` served as `application/json`,
     **no redirect**. Replace `TEAMID` in the file with the real Team ID.
   - `index.html` is the not-installed fallback; replace the TestFlight
     placeholder link once the build is up.
   - `privacy/index.html` is the privacy policy the app links to
     (`https://pawscircle.seomax.com.au/privacy`).
2. If you use a different domain, change **all three** places:
   - `PawsCircle.entitlements` → `applinks:{your-domain}`
   - `PawsCircle/App/AppConfig.swift` → `universalLinkHost`
   - the hosted AASA file.
3. Until the domain is live, the **short code** path ("Join with a code")
   works with zero web setup — the circle can onboard with codes on day one.

## 6. TestFlight

1. Product → Archive → Distribute → App Store Connect.
2. In App Store Connect create the app record (same bundle ID), add internal
   testers (the care circle), and enable the build for testing.
3. App Privacy answers: see `docs/PRIVACY-NUTRITION.md`.

## 7. Push notifications (v1.1 — scaffolded, not active)

`FirebaseMessaging` is linked and `MessagingService` is the seam, but v1 never
registers for APNs. When ready: add the Push Notifications capability, upload
the APNs key to Firebase, implement `MessagingService.bootstrap()` (permission
prompt + token → `users/{uid}`), and add a Cloud Function to notify owners of
new offers and helpers of approvals.

## Data model quick reference

```
users/{uid}                          profile (private to the user)
invites/{code}                       code → {dogId, dogName}; get-only capability token
dogs/{dogId}                         dog + careNotes + inviteCode (owner writes)
dogs/{dogId}/members/{uid}           role, relationship, status (+denormalised name/photo)
dogs/{dogId}/carePeriods/{periodId}  owner's date ranges needing cover
dogs/{dogId}/offers/{offerId}        helper date offers: offered/confirmed/declined
reports/{reportId}                   write-only member reports
```

Two deliberate additions to the original spec, both required by the security
model: the `invites/{code}` mirror (non-members can't query `dogs` by code) and
denormalised `displayName`/`photoURL`/`uid` on member docs (`users/{uid}` is
private, and the home screen uses a collection-group query on `uid`).
