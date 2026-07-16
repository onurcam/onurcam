# Paws Circle — End-to-End Walkthrough (QA script)

Run this on two devices (or one device + one simulator) with two different
Apple IDs before calling a build good. It exercises every Phase 1 requirement.

## Device A — Owner flow

1. **First run**: launch → Sign in with Apple → one tap. ✅ lands on profile setup.
2. **Profile**: enter name + surname, pick a photo → Continue. ✅ Home appears, empty state shown.
3. **Create dog**: Add a dog → name "Biscuit", photo, breed, care notes → save.
   ✅ Dog card appears with "Owner" badge.
4. **Care period**: open Biscuit → Care periods → Add → "Overseas trip",
   10 Aug – 5 Sep 2026 → Save. ✅ Rota jumps to August; all period days show
   "needs cover" coral; card shows "Needs cover 10 Aug – 5 Sep".
5. **Invite**: Invite → check big code renders → Share invite → share sheet
   opens (send to device B via Messages). Copy invite message also works.

## Device B — Helper flow

6. **Join via link**: tap the shared link. If Universal Links aren't hosted
   yet, install the app first and use "Join with a code" with the shared code.
   ✅ After sign-in + profile, the join sheet resolves to "How do you know Biscuit?"
7. **Relationship**: pick "Owner's friend" (also test "Other" → note field
   appears and Join disabled until filled) → Ask to join.
   ✅ "You're in — almost!" pending screen.
8. **Pending state**: Home shows Biscuit with "Awaiting approval" badge; dog
   detail shows care notes + rota (read works while pending).
9. **Offer dates**: Offer to help with dates → pick 10–17 Aug, period
   "Overseas trip" → Offer. ✅ Offer listed as "Offered" (amber), rota shows
   those days amber (tentative).

## Device A — Approve & confirm

10. **Approve**: open Biscuit → Circle shows helper under "Waiting for your
    approval" with the relationship badge → Approve. ✅ moves to "Helpers".
11. **Confirm offer**: Offers section → Confirm. ✅ badge flips to "Confirmed",
    rota days 10–17 Aug turn sage green, gap summary drops to remaining days.
12. **Decline path**: have device B offer another range → Decline it.
    ✅ declined offers don't colour the rota.

## Device B — Confirmed rota

13. Pull to refresh Biscuit. ✅ 10–17 Aug green, remaining period days coral,
    "N days still need cover" summary correct on both devices.

## Trust & safety

14. **Report**: long-press a member card → Report → reason → Send. ✅ success state.
15. **Hide**: long-press → Hide. ✅ member (and their offers) vanish for the
    hider only.
16. **Block** (owner): long-press an approved helper → Block. ✅ helper moves to
    Blocked; on device B the dog fails to load / disappears after refresh
    (rules revoke read access).

## Compliance

17. **Legal links**: sign-in screen and Settings → EULA + Privacy Policy open.
18. **Sign out**: Settings → Sign out. ✅ back to sign-in; sign back in →
    profile and dogs intact (no duplicate profile setup).
19. **Delete account** (use a throwaway account): Settings → Delete account →
    re-auth with Apple → ✅ returns to sign-in. Verify in Firebase console:
    `users/{uid}` gone, owned dog + subcollections + invite gone, memberships
    and offers on other dogs gone, Auth user removed.

## Edge cases

20. Invalid code in "Join with a code" → friendly error, no crash.
21. Re-joining an existing circle → "You're already in Biscuit's circle".
22. Airplane mode on launch → failure state with working "Try again".
23. Dynamic Type at largest setting: sign-in, home, rota remain usable;
    VoiceOver reads rota days as e.g. "Monday 10 August, needs cover".
