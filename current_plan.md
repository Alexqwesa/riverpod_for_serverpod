# Current plan

Living plan for work after v3.0.0. Older documents (`implementation_plan.md`,
the multi-package generator plan) remain background; this file is what to
implement next.

Do not commit or push from this plan unless explicitly asked.

---

## Status (2026-10-23)

Shipped in v3.0.0 / unreleased tree:

- Annotation + generator + runtime + optional Hive adapter
- `@CachedQuery` / `@MutationCommand` / validation / SWR / retry queue
- `@KeepAliveFor` (preferred) with deprecated `@CacheTtl` alias
- First multi-package generator milestone:
  - reusable endpoint scanner and ownership metadata
  - `dart run riverpod_for_serverpod_generator generate` (`--check`, `--verbose`, `--output`; run from the root `*_server` directory)
  - path modules via `config/generator.yaml` + `.dart_tool/package_config.json`
  - `client.<endpoint>()` vs `client.modules.<nickname>.<endpoint>()`
  - `RefUserEndpoint` vs `RefIdentityUserEndpoint`
  - same-scope `@RefInvalidate` inside a module
  - `build_runner` still single-package compatible
- Milestone A1 types/imports:
  - `GeneratedType` from endpoint AST imports
  - public `package:<name>/<name>.dart` (root protocol stays `src/protocol/protocol.dart`)
  - import aliases only when two packages share a type name
- Milestone A2 cross-module invalidation:
  - bare name = same project/module; `project:` / `module:<nickname>:`
  - unknown, malformed, and unknown-nickname refs fail and name the source method
- Milestone A3 documented generate workflow. Release is `4.0.0`, not `3.1.0`:
  selector demo output replaced `secure` / `generatedCacheStorageProvider`.
- Milestone B1 cache storage contract (superseded naming): two providers
  plus Hive AES helper. Public API is now three `CacheDataKind`s.
- Milestone B1.1 `CacheDataKind`: `shared` / `userPrivate` / `encrypted`
  are separate stores. `secure: true` is removed (no alias).
- Milestone B2 `GeneratedCacheSession`: sign-in binds `user/$id`; logout
  unbinds both per-user stores, drops retry persistence, closes boxes the
  per-user Hive openers registered, and keeps the shared catalog. Selector
  demo has a fake A/B/sign-out menu.
- Milestone B3 what not to cache: README states shared / userPrivate /
  encrypted / do-not-cache. `cached_secret` warns on secret-like cached
  query names. `missing_id_field` fails generation when `idField` is absent
  from a known protocol model.
- Milestone B4 opt-in stale warning: `reportStale` (default false) serves an
  expired index and records `staleCacheWarningProvider`. Fresh revalidation
  is ignored. Successful refresh clears that source.

`copy_ref_endpoints` is still required if you use `build_runner`. The
`generate` Dart CLI (from the root `*_server` directory) writes the
root client file directly. Root `build_runner` now scans modules listed
in `config/generator.yaml` into the server file.

Client cache is a working **read-through / SWR cache**, not a security boundary.
`@CachedQuery.dataKind` only selects a provider. Defaults are in-memory.
Encryption is Hive AES on the **encrypted** box only, with a platform
32-byte key (not the session token). The selector demo still persists a
plaintext shared catalog box.

---

## Track A — Multi-package generator

### Milestone A0 — First module generate (done)

Root server + local path module → one `ref_endpoints.dart` in the root client.

Do not reopen unless a regression appears.

### Milestone A1 — Types and imports across packages (done)

**Goal:** generated signatures compile in the root client when models come from
the root client, a module client, or a Serverpod shared package.

**Do:**

- Replace raw type strings with library-aware type metadata
- Prefer public `package:<name>/<name>.dart` imports, not `src/…`
- Emit `code_builder` `refer(..., url)` instead of embedding type names
- Use a `code_builder` allocator so two packages that both export `User`
  become `Future<_a.User>` / `Future<_b.User>`

**Do not:**

- Change RPC accessors or generated class names
- Invent fallback type names so old unresolvable strings still “work”

**Accept when:**

- Shared-package `List<Department>` compiles in the root client
- Two modules exposing `User` generate unambiguous aliases
- Existing single-package goldens stay compatible (selector_demo)

**Tests:** plan tests L, M; keep selector_demo codegen e2e green.

### Milestone A2 — Cross-module invalidation (done)

**Goal:** invalidation targets are logical endpoint IDs, resolved after all
packages are scanned.

**Do:**

- Bare name = same project/module as the annotated method
- Explicit `project:<Endpoint>` and `module:<nickname>:<Endpoint>`
- Fail generation for missing endpoint, unknown nickname, malformed ref,
  or an ambiguous legacy name
- Store the logical ref at scan time; resolve to `Ref…` only at emit time

**Accept when:**

- Identity `@RefInvalidate(['UserEndpoint'])` → `RefIdentityUserEndpoint`
- `@RefInvalidate(['module:identity:UserEndpoint'])` from another package works
- Unknown targets fail with a diagnostic that names the source method

**Tests:** plan tests J, K, plus unknown-target / malformed-ref failures.

### Milestone A3 — Documented generate workflow (done)

**Goal:** module projects have one recommended command. Single-package
`build_runner` still works.

**Do:**

- README: simple project vs project with modules
- Naming and `client` vs `client.modules.<nickname>` examples
- Invalidation grammar
- Changelog + version: `3.1.0` if selector_demo output stays compatible,
  otherwise `4.0.0`
- Keep `copy_ref_endpoints` working; optionally print that `generate` is
  preferred when `config/generator.yaml` lists modules
- Add Git/hosted module fixtures only as far as `package_config.json` roots
  (no need to clone Git in CI if a file URI is enough)

**Do not:** delete `copy_ref_endpoints` in this milestone.

**Accept when:**

- README matches actual CLI behavior
- `--check` is documented for CI
- Selector_demo still regenerates with `build_runner` + copy

---

## Track B — Client cache: shared, user-private, encrypted

Cache data is a **copy of server data on the device**. Authorization always
stays on the Serverpod session. Encryption here is device-at-rest, not E2E.

These are **three stores**, not one flag. Secrets are a fourth class that
must not enter cache at all (B3).

```text
shared                  userPrivate                     encrypted
(work types, enums)     (signed-in user's rows)         (PII / sensitive rows)
        |                        |                              |
   shared provider          userPrivate provider           encrypted provider
   plaintext Hive           plaintext Hive                 Hive AES (32-byte
   no user namespace        namespace user/$id             platform key, not
   survives logout          cleared on logout              the session token)
                                                       namespace user/$id
                                                       cleared on logout
```

Do not mix them in one box. `userPrivate` is **not** encryption. `encrypted`
is **not** a synonym for “logged-in user”. Tokens, passwords, TOTP, session
cookies stay out of `@CachedQuery`.

### Milestone B1 — Storage contract and helpers (done)

**Goal:** apps can mount the two stores correctly without copying README
snippets by hand.

**Do:**

- Document the contract: plain provider = public; secure provider =
  encrypted + `NamespacedGeneratedCacheStorage(namespace: 'user/$userId')`
- Helper to open the secure box (Hive AES via platform-provided 32-byte key,
  **not** the session token)
- Helper to bind/unbind the secure namespace
- Keep retry persistence on the **secure** KV when the mutation touches
  secure entities (or always, if easier and documented)
- Diagnostic already exists for `secure: true`; keep it

**Do not:**

- Encrypt the public catalog box
- Derive the AES key from the auth token
- Treat `secure: true` as encryption by itself

**Accept when:**

- Runtime tests: public write is invisible to the secure store and vice versa
- Namespaced user A cannot read user B
- Opening secure storage without a key fails loudly

### Milestone B1.1 — `CacheDataKind` public API (done)

**Goal:** the annotation, providers, Hive openers, and helpers name the three
stores the same way.

**Do:**

- Annotation: `CacheDataKind { shared, userPrivate, encrypted }`, field
  `dataKind` (default `shared`). Remove `secure` (no deprecated alias).
- Providers: `generatedSharedCacheStorageProvider`,
  `generatedUserPrivateCacheStorageProvider`,
  `generatedEncryptedCacheStorageProvider`
- `generatedCacheStorageOverrides` takes shared JSON storage + user-private
  KV + encrypted KV + `userId`; namespaces both per-user stores; retry
  persistence on the **encrypted** KV
- Hive: shared opener stays unencrypted; add user-private opener (no key);
  rename secure opener → encrypted opener (32-byte key required)
- Bind/unbind `user/$userId` for both per-user boxes
- Diagnostics: leftover `secure:` is an error; `userPrivate` and `encrypted`
  each warn to mount the matching store
- Same entity must not be declared with two different `dataKind`s

**Do not:**

- Keep `secure` as a working alias
- Encrypt the shared catalog
- Derive the AES key from the auth token
- Treat `userPrivate` as encryption

**Accept when:**

- Shared write is invisible to user-private and encrypted stores
- User A cannot read user B on either per-user store
- Encrypted opener without a 32-byte key fails
- Generated SWR/mutation cache reads the provider that matches `dataKind`

### Milestone B2 — Login / logout lifecycle (done)

**Goal:** leftover cache cannot outlive the session that owned it.

**Do:**

```text
signed out  → shared catalog only; userPrivate + encrypted are memory/empty
sign in     → open user-private box (plain) + encrypted box (AES key)
              bind both as user/$id
logout      → unbindGeneratedUserCache on both per-user KVs
              close encrypted box (and user-private box)
              drop that user's retry-queue entries
              shared catalog may remain
```

`GeneratedCacheSession` applies this. Rebuild `ProviderScope` after
sign-in/out (overrides are a snapshot). Selector demo has a fake A/B/sign-out
menu; AES key in the demo is a fixed 32-byte example, not from the session
token.

**Accept when:**

- Logout test: that user's keys are gone from user-private and encrypted KVs
- User switch does not show the previous user's cached lists
- Shared catalog still hits after logout

### Milestone B3 — What not to cache (done)

**Goal:** secrets never enter `@CachedQuery` or `ref.cacheFor` entity storage.

**Do:**

- README rule: tokens, passwords, TOTP, session cookies, recovery codes →
  no `@CachedQuery`
- Optional diagnostic if a cached query entity/name looks like auth/secret
  (keep this heuristic conservative; false positives are worse than silence)
- `idField` exists on the protocol model (static check; listed as open in
  `implementation_plan.md`)

Shipped: root README table; warning `cached_secret` (whole words only:
password, token, totp/otp, session+cookie, recovery+code, api+key; a bare
`Session` or `User` is silent); error `missing_id_field` from `*.spy.yaml`
fields plus `extends`. Unknown classes stay silent. CLI prints warnings and
throws on the error. `build_runner` logs both.

**Accept when:**

- Docs state shared / userPrivate / encrypted / do-not-cache
- `idField` mismatch fails generation with a named diagnostic

### Milestone B4 — Optional stale-sync warning (done)

**Goal:** UI can say “Syncing with server, N objects still stale” without
treating stale serving as an error.

This is **opt-in**. Do not emit it from every `@CachedQuery`. Distinct from
`refreshWarningProvider` (failed refresh + queued mutations).

**Do later:**

- Runtime helper that counts entity/index records past TTL on a store
  (`staleObjectCount`), plus whether a background refresh is in flight
- Optional notifier, e.g. `staleCacheWarningProvider`, with
  `recordStaleServing(count)` / `clearStaleServing(sourceKey)`
- Opt-in on the query (`reportStale: true`) **or** an app-level reporter
  override — generated SWR calls it when returning a cache hit and clears
  it when `_fetchAndUpdate` succeeds
- Serving expired indexes (`readStaleList` / `allowStale: true`) should
  count; a still-fresh SWR hit that is only revalidating may count as
  `isSyncing` with `staleObjectCount == 0` or be ignored (pick one in
  implementation and document it)
- Example UI copy: `Syncing with server, $n objects still stale`

**Do not:**

- Fold this into `failedRefreshCount`
- Turn it on for every cached query by default
- Block the UI on stale counts
- Invent a second copy of entity JSON just to compute staleness

Shipped: `@CachedQuery.reportStale` defaults to false. Generated SWR with the
flag reads `allowStale: true`, records `staleObjectCount` from the expired
index ids, and clears that source when `_fetchAndUpdate` succeeds. A failed
background refresh keeps the count and clears `isSyncing`. A still-fresh hit
is ignored. `reportStale` with `backgroundRefresh: false` warns
(`report_stale_requires_background_refresh`).

**Contract (not a bug):** `reportStale` is the stale **serve + report**
switch. It is not a report-only annotation. Queries without the flag never
call `readList(..., allowStale: true)`.

### Review findings (2026-10-24)

Fixed and tested:

- Persist args JSON-round-trip (`List<String>`, null, `DateTime`, protocol
  `toJson()` models)
- Module-qualified replay ids (`project:` / `module:<nickname>:`)
- Serialized retry persistence, `flush`/`dispose`, unreplayable entries
- Family stale/refresh keys use the cache index key
- Per-source `clearRefreshFailure` (global `clearRefreshFailures` remains)
- Nullable queries cache an empty index as known-missing
- `putList` evicts after the index write. Default `maxItems` is unlimited.
  A set cap skips an oversized list (`skippedTooLarge`) and drops that
  query's old index; the provider still returns the server response.
- Eviction keeps `pendingSync` and the ids just written so a full pending
  cap cannot drop a new legal list.
- Replay-after-restart that re-enters `schedule` keeps queue ownership,
  attempt count, and backoff

Documented / not implemented (Track C):

- `OptimisticPolicy.patchLocalCache` only sets `pendingSync` on the previous
  row. Field-value optimistic patches with rollback stay later.

**Accept when:**

- Opt-in query serving 10 stale rows then completing refresh → 10 then 0
- Queries without the flag never touch the notifier
- Tests cover zero, many, and refresh-completed

---

## Track C — Explicitly later

Do not start these until A1–A3 and B1–B2 are stable:

- Field-level optimistic patches beyond `pendingSync` / merge refetch
- Multi-device cache sync / conflict resolution
- HMAC integrity on cache records
- Cache managing (size, eviction vs pending vs indexes, list membership)
- Deleting `copy_ref_endpoints`
- Making `build_runner` scan modules (`generate` CLI still writes the client) — **C2 done**
- Long-form sample apps (admin roles, offline fallback walkthroughs) — **C1 `example/offline_admin` done**

### Cache managing (todo)

**Goal:** size and list membership are explicit policies, not side effects.

**Why the default is unlimited:** a `maxItems` cap used to turn a
successful 1001-row RPC into a thrown `putList` and a provider error. A
set cap now skips the write (`skippedTooLarge`) and drops that query's
index; the caller still gets the server list. Unlimited is still
dangerous: every query and family instance keeps writing rows, TTL expires
indexes but not entity JSON, and `pendingSync` is never evicted. Hive or
memory can grow without bound.

**Today:**

- Entity JSON is shared by id. All lists that already name that id see the
  new fields. Membership and order do not change until that list refetches.
- Eviction skips `pendingSync` and the ids of the write that triggered it.
  If pending already fills the cap, the cache stays over `maxItems`.

**Do later:**

- Size policy: optional cap, disk/memory budget, what to evict when pending
  occupies the cap, orphan index cleanup after LRU
- Recalculate list membership and order when a shared entity changes
  (filter/sort), instead of waiting for a full refetch
- Metrics or a UI hint when the store is growing

**Do not:**

- Bring back a silent 1000 default that errors on 1001-row responses
- Throw from `putList` when a list is larger than `maxItems`
- Evict a just-written legal list to make room for pending rows

### Milestone C2 — `build_runner` scans modules (done)

**Goal:** `dart run build_runner build` on a root server that lists modules
emits the same aggregated library `generate` does. That Dart CLI still
writes the root client file.

**Do:**

- When `config/generator.yaml` lists modules, the builder scans those
  packages from disk and emits root + module providers
- Skip packages whose `generator.yaml` is `type: module`
- `generate` still writes the root client file (`--check`, always rescans)
- `build_runner` still writes `lib/src/generated/ref_endpoints.dart`
- Keep `copy_ref_endpoints` (it only copies the server file)

**Do not:**

- Delete `copy_ref_endpoints`
- Make `build_runner` inside a module package the way to produce the root
  client file
- Claim module-only file edits retrigger `build_runner`

**Accept when:**

- Builder output matches `generate` for a root + path module
- Single-package builder output stays root-only
- `type: module` packages emit nothing
- Docs say `generate` writes the client; `build_runner` may miss
  module-only edits

### Milestone C1 — `offline_admin` sample (done)

**Goal:** one Mini app that *shows* the cache contract, not another picker.

Walkthrough the UI is built to teach:

```text
1. Signed out     → shared department catalog still loads
2. Sign in staff  → user-private tasks (`reportStale`, short TTL)
3. Simulate offline → complete-task queues retry; stale banner after TTL
4. Sign in admin  → staff roles + encrypted payroll
5. Login ticket   → token is returned, never @CachedQuery
```

**Do:**

- Serverpod Mini trio: `example/offline_admin/{server,client,flutter}`
- In-memory repo, fake users `staff` / `admin` (not Serverpod Auth)
- `CacheDataKind.shared` / `userPrivate` / `encrypted`
- `GeneratedCacheSession` + demo AES key (not the login token)
- Airplane-mode switch (point client at an unreachable host)
- Tests: repository + Flutter walkthrough chrome (session, offline toggle, banners)

**Do not:**

- PostgreSQL / real Serverpod Auth
- Field-level patches, HMAC, multi-device sync
- Duplicate selector_demo pickers

**Accept when:**

- README lists the five walkthrough steps
- Logout leaves departments; staff tasks are gone
- Admin-only payroll/role mutations reject `staff`
- `login` is uncached (no CachedQuery on AuthEndpoint)

---

## Suggested order

```text
A1 types/imports
  → A2 cross-module invalidation
  → A3 README (done)
B1 can start in parallel with A2
B1.1 CacheDataKind (done)
B2 login/logout (done)
B3 what not to cache (done)
B4 stale-sync warning (done)
```

Release decision: `4.0.0`. Since `v3.0.0`, selector demo output replaced
`secure: false` and `generatedCacheStorageProvider` with `dataKind` and
`generatedSharedCacheStorageProvider`, and `saveSelection` `idField` is
`parentId`. That is not a compatible `3.1.0`. Versions are bumped in the
tree; do not tag or publish unless asked. Track C stays later.
