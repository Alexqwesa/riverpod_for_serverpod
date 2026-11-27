## 4.0.0

- Generate Riverpod 3 code for every project.
- Pass a `WidgetRef`, `Ref`, or `ProviderContainer` directly as the
  `MutationTarget` for generated mutation commands and invalidation helpers.

- Mutation replay keys are `project:Endpoint.method` or
  `module:<nickname>:Endpoint.method`. Persist args use
  `encodeMutationRetryArgs`; replay reconstructs lists, dates, nulls, and
  protocol models after JSON decode.
- SWR stale/refresh warning keys use the cache index key (includes family
  arguments). Successful refresh calls `clearRefreshFailure` for that key.
- `reportStale` remains the stale-serve switch (`allowStale: true`), not
  report-only. Nullable cached queries write an empty index for `null`.
- `OptimisticPolicy.patchLocalCache` is documented as pending-sync only.
- `@CachedQuery.maxItems` defaults to unlimited (`null`).

- Generated cache reads use `generatedSharedCacheStorageProvider`,
  `generatedUserPrivateCacheStorageProvider`, or
  `generatedEncryptedCacheStorageProvider`. `CachedQueryInfo.secure` is
  removed. `secure: true` fails generation (`secure_argument_removed`).
- `idField` that is missing on a known `*.spy.yaml` model fails generation
  (`missing_id_field`). Secret-like cached query names warn (`cached_secret`).
- `@CachedQuery(reportStale: true)` emits stale-serve reporting.
  `reportStale` with `backgroundRefresh: false` warns.
  `finishStaleRefresh` is called with a positional source key.
- Recognize `@KeepAliveFor` on plain read endpoint methods while continuing to support the deprecated `@CacheTtl` annotation.
- Add `dart run riverpod_for_serverpod_generator generate` for a root
  Serverpod project with modules. Run it from the root `*_server` directory
  (same style as `serverpod generate`, different tool). Writes one
  `ref_endpoints.dart` into the root client (`--check`, `--verbose`,
  `--output`).
- Module endpoints use `Ref<Nickname><Endpoint>` and `client.modules.<nickname>.<endpoint>()`. Root endpoints stay `Ref<Endpoint>` / `client.<endpoint>()`.
- Resolve model imports across the root client, module clients, and shared packages. Prefix only when two packages export the same type name.
- `@RefInvalidate` bare names stay in the same project/module. Cross-package refs use `project:<Endpoint>` and `module:<nickname>:<Endpoint>`. Unknown or malformed targets fail generation.
- `copy_ref_endpoints` still copies single-package `build_runner` output.
  When `config/generator.yaml` lists modules, it prints that `generate`
  is preferred.
- Root `build_runner` scans modules listed in `config/generator.yaml` into
  the server `ref_endpoints.dart`. `generate` (from the root `*_server`
  directory) writes the root client. `type: module` packages are skipped.

## 3.0.0

- Migrated the generated provider output to the Riverpod `3.x` release line.
- Disabled Riverpod 3's default automatic retry for generated endpoint providers with `retry: _noProviderRetry`.
- Generated `@CachedQuery` providers with `GeneratedEntityCache` (SWR or FutureProvider).
- Generated `@MutationCommand` helpers, mutation controllers, connection retry queue wiring, and validation.
- Mutation commands take `Reader read, ProviderInvalidator invalidate` so apps pass `ref.read, ref.invalidate` without baking `Ref` into the public command API.
- Typed `Invalidate.provider` / `providerFamily` hooks call `…Invalidate(invalidate, …)` correctly.
- `CachedQuery.ttl` drives both entity-index TTL and `ref.cacheFor`.
- Sibling-package Riverpod version detection (`*_flutter` → `*_client` → server).
- `copy_ref_endpoints` can fill missing trio dependencies by default.
- Generated `Ref.cacheFor`: Riverpod 3+ uses `if (!mounted) return`; Riverpod 2-target pubspecs emit a `StateError` try/catch (no `Ref.mounted`).
- Documented that Riverpod `2.6.x` users should stay on the `2.6.x` package line/branch.

## 2.6.0

- Aligned the package version with the supported Riverpod `2.6.x` line.
- Documented that Riverpod 3 support will live on a separate future branch/release line.
- Kept generated provider output targeting Riverpod 2.6 APIs.

## 1.0.1

- Updated the generator internals for newer analyzer and build_runner APIs used with Serverpod 3.4.4.
- No intended generated API redesign; this release is a compatibility fix so existing `ref_endpoints` generation can continue to work.

## 1.0.0

- Initial version.
