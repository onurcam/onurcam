# Lessons

Log of corrections and lessons learned during the Paws Circle build.

- **Node test runner + directories**: `node --test rules-tests/` failed with
  `MODULE_NOT_FOUND` under Node 22 in this environment; pointing it at an
  explicit glob (`node --test rules-tests/*.test.mjs`) is reliable. Prefer
  explicit file globs in npm scripts.
- **Don't shadow a protocol method with a stored property**: `MockServices`
  initially had both `var members: [String: [Membership]]` and
  `func members(dogId:)`. Legal Swift but ambiguous to read — renamed the
  store to `membersStore`.
- **Rules shape the data model**: two additions to the spec's model were forced
  by the security rules, not by features — the `invites/{code}` mirror (a
  non-member can't query `dogs` by code) and denormalised
  `displayName`/`photoURL`/`uid` on member docs (`users/{uid}` is private;
  the home screen needs a collection-group query on `uid`). Design rules and
  model together, first.
- **`SecRandomCopyBytes` needs `import Security`** — don't rely on other
  frameworks re-exporting it.
