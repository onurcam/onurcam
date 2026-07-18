# App Privacy ("nutrition label") answers for App Store Connect

Data collection is deliberately minimal; there is no analytics, advertising,
or tracking SDK. Firebase is used for auth, database, and photo storage only.

## Data types collected

| Data type | Collected? | Linked to identity | Used for tracking | Purpose |
|---|---|---|---|---|
| Name (first/surname) | Yes | Yes | No | App functionality (shown to the user's circle) |
| Email address | No* | — | — | *Sign in with Apple; users may use Hide My Email. The app never reads or stores email. |
| Photos | Yes (optional profile/dog photos) | Yes | No | App functionality |
| User content (care notes, relationship notes, offers, reports) | Yes | Yes | No | App functionality |
| Identifiers (Firebase Auth UID) | Yes | Yes | No | App functionality |

Everything else (location, health, financial, browsing, purchases, diagnostics,
advertising data): **Not collected**.

## Answers to the standard questions

- **Tracking (ATT)**: No. No data is used to track users across apps/websites.
- **Data used for third-party advertising**: None.
- **Account deletion**: In-app (Settings → Delete account) — deletes the Auth
  user (with Apple token revocation), the profile document, owned dogs and
  their subcollections, and the user's memberships and offers. Guideline 5.1.1(v).
- **UGC moderation** (Guideline 1.2): invite-only circles, in-app report
  (write-only `reports` collection), owner-level block (revokes access via
  security rules), and per-user hide.
- **EULA**: Apple standard EULA (linked in-app).
- **Privacy policy URL**: `https://pawscircle.seomax.com.au/privacy` — the
  page content lives at `web/privacy/index.html`; host `web/` and the link is live.
