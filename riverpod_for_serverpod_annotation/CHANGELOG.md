## 4.0.0

- Removed `@CachedQuery.secure`. Use `dataKind: CacheDataKind.shared`, `userPrivate`, or `encrypted`. There is no `secure` alias. `secure: true` fails generation.
- Added `@KeepAliveFor` as the preferred name for plain read provider keepAlive duration. `@CacheTtl` remains available as a deprecated alias.
- Added `@CachedQuery.reportStale` (default false) for the opt-in stale-sync warning.
  The flag also serves expired cache (`allowStale: true`); it is not report-only.
- Documented that `OptimisticPolicy.patchLocalCache` only sets `pendingSync`.
- `@CachedQuery.maxItems` defaults to unlimited (`null`). A set cap skips
  storing a longer list; the caller still gets the server response.

## 3.0.0

- Aligned the package version with the supported Riverpod `3.x` generator line.
- Documented that Riverpod `2.6.x` users should stay on the `2.6.x` package line/branch.
- Added `@CachedQuery`, `@MutationCommand`, `Invalidate.*`, retry/refetch/optimistic
  policies, and `@ValidateString` / `@ValidateNumber` / `@ValidateList`.
- `@CachedQuery.ttl` drives both entity-index TTL and Riverpod `cacheFor`;
  `@CacheTtl` is for plain (non-cached-query) reads.

## 2.6.0

- Aligned the package version with the supported Riverpod `2.6.x` line.
- Riverpod 3 support will live on a separate future branch/release line.

## 1.0.0

- Initial version.
