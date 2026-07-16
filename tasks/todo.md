# Paws Circle — Phase 1 MVP: Task Breakdown

Working branch: `claude/paws-circle-mvp-1s4xct`
Full plan: see the approved build plan (mirrored in `docs/SETUP.md` + this file).

## Milestone 1 — Repo & project scaffolding
- [x] `tasks/todo.md` + `tasks/lessons.md`
- [x] Hand-written `PawsCircle.xcodeproj/project.pbxproj` (Xcode 16 synchronized folders, SPM dep on firebase-ios-sdk: Auth, Firestore, Storage, Messaging)
- [x] `PawsCircle.entitlements` (Sign in with Apple + associated domains placeholder)
- [x] `Assets.xcassets` (AppIcon placeholder, AccentColor)
- [x] `.gitignore` (Xcode, GoogleService-Info.plist kept OUT of git)

## Milestone 2 — Models & service layer
- [x] Plain Codable models: `UserProfile`, `Dog`, `Membership` (+ role/status enums), `Relationship` enum, `CarePeriod`, `CareOffer` (+ status enum), `Invite`, `Report`
- [x] Repository protocols in `Services/Protocols.swift` (no Firebase types in signatures)
- [x] `FirestoreService` (only Firestore touchpoint; Firestore.Encoder/Decoder mapping)
- [x] `StorageService` (photo upload under `users/{uid}/…`)
- [x] `AuthService` (Sign in with Apple → Firebase, delete + token revocation)
- [x] `MessagingService` push scaffold (inert, v1.1 fast-follow)
- [x] `MockServices` for previews

## Milestone 3 — Auth & onboarding
- [x] `SessionViewModel` routing: loading → signedOut → needsProfile → active
- [x] `SignInView` (Sign in with Apple button, EULA/privacy links)
- [x] `ProfileSetupView` (name, surname, optional photo via PhotosPicker)

## Milestone 4 — Owner flow
- [x] `DogEditorView` create/edit dog (name, photo, breed, care notes)
- [x] Invite code generation + `invites/{code}` doc + owner member doc (atomic batch)
- [x] `CarePeriodsView` CRUD (multiple periods)
- [x] `InviteShareView` (Universal Link + short code + share sheet)

## Milestone 5 — Helper flow
- [x] Deep link handling (`/join/{code}`) + "Join with a code" entry
- [x] `JoinFlowView`: resolve invite → "How do you know {dogName}?" → join as pending
- [x] `OfferDatesView`: date range offer, optional care-period link

## Milestone 6 — Circle management
- [x] `CircleView`: pending/approved helpers, relationship badges, approve/block
- [x] Offer review: confirm / decline per offer

## Milestone 7 — Schedule & detail
- [x] `ScheduleView` rota calendar: per-day coverage, gaps highlighted, legend, month paging
- [x] `DogDetailView`: hero photo, care notes, rota, circle
- [x] `HomeView`: dog cards with role + next uncovered dates; Add a dog / Join with a code

## Milestone 8 — Compliance
- [x] `SettingsView`: edit profile, sign out, EULA + privacy policy links
- [x] Delete account (re-auth with Apple → revoke token → delete data → delete auth user)
- [x] Report member (create-only `reports` collection) + owner block + local hide

## Milestone 9 — Security rules (validated here)
- [x] `firebase/firestore.rules` + `firebase/storage.rules`
- [x] Emulator test suite (`@firebase/rules-unit-testing`) covering the full access matrix
- [x] All rules tests passing in this environment

## Milestone 10 — Docs & final validation
- [x] `docs/SETUP.md` (Firebase console steps, plist, associated domains, TestFlight)
- [x] `docs/WALKTHROUGH.md` (owner + helper end-to-end QA script)
- [x] `docs/PRIVACY-NUTRITION.md` (App Privacy answers)
- [x] `web/` placeholder page + `apple-app-site-association` template
- [x] Structural checks: Firebase imports confined to Services, async/await only
- [x] Final review pass, push branch

## Known environment limits
- No Xcode/Swift toolchain in this Linux session: first compile happens on a Mac.
  Firestore rules ARE executed and tested here via the Firebase emulator.
