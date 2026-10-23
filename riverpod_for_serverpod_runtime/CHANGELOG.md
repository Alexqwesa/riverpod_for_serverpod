## Unreleased

- Documented the public vs secure cache contract. `secure: true` only selects
  `generatedSecureCacheStorageProvider`; it is not encryption.
- Added `generatedCacheStorageOverrides`, `bindGeneratedSecureUserCache`, and
  `unbindGeneratedSecureUserCache`. Mutation retry persistence is mounted on
  the secure key-value store.
- Requires `riverpod` 3.

## 3.0.0

- Added the initial runtime cache package foundation.
- Added optional `maxItems` LRU eviction for entity records while preserving pending-sync records.
- Added JSON round-trip support for cached entity and index records.
- Added `JsonGeneratedCacheStorage` over a string key-value storage interface to prepare for Hive and other persistent adapters.
