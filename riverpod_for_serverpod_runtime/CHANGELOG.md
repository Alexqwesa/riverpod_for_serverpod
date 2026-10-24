## 4.0.0

- Mutation persist args are JSON-normalized (`encodeMutationRetryArgs`) so
  typed lists, `DateTime`, nulls, and `toJson()` models survive restart.
- Retry queue writes are serialized, with `flush` / `dispose`. Unknown
  replay `opKey`s stay on disk as `unreplayable`.
- `schedule` of an existing id keeps attempt count and backoff.
- `clearRefreshFailure(sourceKey)` clears one query; generated success
  paths no longer call global `clearRefreshFailures()`.
- `putList` evicts after the index write. Default `maxItems` is unlimited.
  A set cap skips an oversized list (`CacheWriteResult.skippedTooLarge`)
  and drops that query's old index. Eviction keeps `pendingSync` and the
  ids just written. An empty list is a stored miss.
- Removed `generatedCacheStorageProvider`. Cache storage is
  `generatedSharedCacheStorageProvider`,
  `generatedUserPrivateCacheStorageProvider`, and
  `generatedEncryptedCacheStorageProvider`. `secure` is removed.
- Added `generatedCacheStorageOverrides`, `bindGeneratedUserCache`,
  `unbindGeneratedUserCache`, and `GeneratedCacheSession`. Sign-out and user
  switch delete that user's keys and close boxes the per-user openers
  registered. Mutation retry persistence stays on the encrypted store while
  signed in.
- Added opt-in `staleCacheWarningProvider`. Generated queries record it only
  when `@CachedQuery(reportStale: true)`.

## 3.0.0

- Added the initial runtime cache package foundation.
- Added optional `maxItems` LRU eviction for entity records while preserving pending-sync records.
- Added JSON round-trip support for cached entity and index records.
- Added `JsonGeneratedCacheStorage` over a string key-value storage interface to prepare for Hive and other persistent adapters.
