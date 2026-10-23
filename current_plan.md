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
  - `dart run riverpod_for_serverpod_generator generate` (`--check`, `--verbose`, `--output`)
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
- Milestone A3 documented generate workflow (`3.1.0`)
- Milestone B1 cache storage contract: public box plaintext; secure box
  Hive AES + `user/$userId`; retry persistence on the secure KV

`copy_ref_endpoints` is still required if you use `build_runner`. `generate`
writes the root client file directly.

Client cache is a working **read-through / SWR cache**, not a security boundary.
`secure: true` only switches providers. Both default providers are in-memory
and unencrypted. Apps should mount Hive AES + `user/$userId` on the secure
provider via `generatedCacheStorageOverrides`. The selector demo still
persists a plaintext public catalog box.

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

## Track B — Client cache: clear and secure

Cache data is a **copy of server data on the device**. Authorization always
stays on the Serverpod session. Encryption here is device-at-rest, not E2E.

Three classes of data, never mixed in one box:

```text
Public catalog          User-private API data           Secrets
(work types, enums)     (signed-in user's rows)         (tokens, passwords)
        |                        |                              |
   plain Hive box          encrypted + namespaced            do not cache
```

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

### Milestone B2 — Login / logout lifecycle

**Goal:** leftover cache cannot outlive the session that owned it.

**Do:**

```text
signed out  → only public cache; secure provider empty/memory
sign in     → load/create per-user key, override secure provider + namespace
logout      → clearGeneratedCacheNamespace('user/$id')
              close secure box
              drop that user's retry-queue entries
              public catalog may remain
```

Wire this in selector_demo (or a small dedicated example), including Hive
cipher on the secure box.

**Accept when:**

- Logout test: secure keys for that user are gone from the KV
- User switch does not show the previous user's cached lists
- Public catalog still hits after logout

### Milestone B3 — What not to cache

**Goal:** secrets never enter `@CachedQuery` or `ref.cacheFor` entity storage.

**Do:**

- README rule: tokens, passwords, TOTP, session cookies, recovery codes →
  no `@CachedQuery`
- Optional diagnostic if a cached query entity/name looks like auth/secret
  (keep this heuristic conservative; false positives are worse than silence)
- `idField` exists on the protocol model (static check; listed as open in
  `implementation_plan.md`)

**Accept when:**

- Docs state the three-class model
- `idField` mismatch fails generation with a named diagnostic

---

## Track C — Explicitly later

Do not start these until A1–A3 and B1–B2 are stable:

- Field-level optimistic patches beyond `pendingSync` / merge refetch
- Multi-device cache sync / conflict resolution
- HMAC integrity on cache records
- Deleting `copy_ref_endpoints`
- Making `build_runner` scan modules (CLI remains the module entry point)
- Long-form sample apps (admin roles, offline fallback walkthroughs)

---

## Suggested order

```text
A1 types/imports
  → A2 cross-module invalidation
  → A3 README / 3.1.0 (done)
B1 can start in parallel with A2
B2 after B1
B3 after B2 (idField check can ship with A1 if cheap)
```

Stop and reassess version number before release: if selector_demo generated
output is unchanged aside from intended annotation renames, ship `3.1.0`.
