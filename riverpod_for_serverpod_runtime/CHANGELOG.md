## 4.0.0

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
