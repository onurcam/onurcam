# Paws Circle — Phase 1 MVP: Task Breakdown

Working branch: `claude/paws-circle-mvp-1s4xct`
Full plan: see the approved build plan (mirrored in `docs/SETUP.md` + this file).

## Milestone 1 — Repo & project scaffolding
- [ ] `tasks/todo.md` + `tasks/lessons.md`
- [ ] Hand-written `PawsCircle.xcodeproj/project.pbxproj` (Xcode 16 synchronized folders, SPM dep on firebase-ios-sdk: Auth, Firestore, Storage, Messaging)
- [ ] `PawsCircle.entitlements` (Sign in with Apple + associated domains placeholder)
- [ ] `Assets.xcassets` (AppIcon placeholder, AccentColor)
- [ ] `.gitignore` (Xcode, GoogleService-Info.plist kept OUT of git)

## Milestone 2 — Models & service layer
- [ ] Plain Codable models: `UserProfile`, `Dog`, `Membership` (+ role/status enums), `Relationship` enum, `CarePeriod`, `CareOffer` (+ status enum), `Invite`, `Report`
- [ ] Repository protocols in `Services/Protocols.swift` (no Firebase types in signatures)
- [ ] `FirestoreService` (only Firestore touchpoint; Firestore.Encoder/Decoder mapping)
- [ ] `StorageService` (photo upload under `users/{uid}/…`)
- [ ] `AuthService` (Sign in with Apple → Firebase, delete + token revocation)
- [ ] `MessagingService` push scaffold (inert, v1.1 fast-follow)
- [ ] `MockServices` for previews

## Milestone 3 — Auth & onboarding
- [ ] `SessionViewModel` routing: loading → signedOut → needsProfile → active
- [ ] `SignInView` (Sign in with Apple button, EULA/privacy links)
- [ ] `ProfileSetupView` (name, surname, optional photo via PhotosPicker)

## Milestone 4 — Owner flow
- [ ] `DogEditorView` create/edit dog (name, photo, breed, care notes)
- [ ] Invite code generation + `invites/{code}` doc + owner member doc (atomic batch)
- [ ] `CarePeriodsView` CRUD (multiple periods)
- [ ] `InviteShareView` (Universal Link + short code + share sheet)

## Milestone 5 — Helper flow
- [ ] Deep link handling (`/join/{code}`) + "Join with a code" entry
- [ ] `JoinFlowView`: resolve invite → "How do you know {dogName}?" → join as pending
- [ ] `OfferDatesView`: date range offer, optional care-period link

## Milestone 6 — Circle management
- [ ] `CircleView`: pending/approved helpers, relationship badges, approve/block
- [ ] Offer review: confirm / decline per offer

## Milestone 7 — Schedule & detail
- [ ] `ScheduleView` rota calendar: per-day coverage, gaps highlighted, legend, month paging
- [ ] `DogDetailView`: hero photo, care notes, rota, circle
- [ ] `HomeView`: dog cards with role + next uncovered dates; Add a dog / Join with a code

## Milestone 8 — Compliance
- [ ] `SettingsView`: edit profile, sign out, EULA + privacy policy links
- [ ] Delete account (re-auth with Apple → revoke token → delete data → delete auth user)
- [ ] Report member (create-only `reports` collection) + owner block + local hide

## Milestone 9 — Security rules (validated here)
- [ ] `firebase/firestore.rules` + `firebase/storage.rules`
- [ ] Emulator test suite (`@firebase/rules-unit-testing`) covering the full access matrix
- [ ] All rules tests passing in this environment

## Milestone 10 — Docs & final validation
- [ ] `docs/SETUP.md` (Firebase console steps, plist, associated domains, TestFlight)
- [ ] `docs/WALKTHROUGH.md` (owner + helper end-to-end QA script)
- [ ] `docs/PRIVACY-NUTRITION.md` (App Privacy answers)
- [ ] `web/` placeholder page + `apple-app-site-association` template
- [ ] Structural checks: Firebase imports confined to Services, async/await only
- [ ] Final review pass, push branch

## Known environment limits
- No Xcode/Swift toolchain in this Linux session: first compile happens on a Mac.
  Firestore rules ARE executed and tested here via the Firebase emulator.
