# riverpod_for_serverpod_runtime

Runtime cache primitives used by generated Riverpod providers for Serverpod
endpoints.

This package is intentionally storage-agnostic. Generated code talks to
`GeneratedCacheStorage`; apps can use memory storage in tests and Hive or another
persistent adapter in production.

Current primitives:

- `EndpointManifest` describes generated endpoints, methods, cached queries,
  mutation commands, validation metadata, and parameters.
- `GeneratedEntityCache<T>` stores entities by id and list indexes by query key.
- `CachedEntityRecord` tracks cache version, update time, last access time, and
  `pendingSync`.
- `CachedIndexRecord` tracks index ids, TTL, and cache version.
- `MemoryGeneratedCacheStorage` is useful for tests and non-persistent demos.
- `JsonGeneratedCacheStorage` stores cache records as JSON strings on top of a
  simple `GeneratedKeyValueStorage`.
- `generatedSharedCacheStorageProvider`,
  `generatedUserPrivateCacheStorageProvider`, and
  `generatedEncryptedCacheStorageProvider` provide memory-backed defaults for
  generated cached-query code. Override them in apps to use persistent storage.
- `NamespacedGeneratedCacheStorage` scopes entity/index records by namespace,
  which is used for per-user `userPrivate` and `encrypted` caches.
- `clearGeneratedCacheNamespace` deletes all key-value records in a namespace,
  which is useful during logout.
- `mutationRetryQueueProvider` / `InMemoryMutationRetryQueue` for idempotent
  mutation retries after connection-style failures (used by generated commands).
- `refreshWarningProvider` / `RefreshWarningNotifier` for aggregated failed
  cached-query refresh attempts and queued mutation retry warnings.

`GeneratedEntityCache<T>` supports optional `maxItems` LRU eviction. Pending-sync
records are not evicted automatically. List reads return only fresh indexes by
default, and can opt into stale reads with `allowStale: true` or
`readStaleList()` for offline fallback after a refresh fails.

Cache records expose `toJson`/`fromJson` so persistent storage adapters can store
records as JSON strings. Timestamps are encoded as ISO-8601 strings and TTL is
encoded as microseconds.

## Storage contract

Cache on the device is a **copy of server data**. Authorization stays on the
Serverpod session.

```text
shared                  userPrivate                     encrypted
(work types, enums)     (signed-in user's rows)         (PII / sensitive rows)
        |                        |                              |
   generatedShared…         generatedUserPrivate…          generatedEncrypted…
   plaintext                plaintext + user/$id           Hive AES + user/$id
                                                       do not cache secrets
```

`CacheDataKind` only selects a provider. All three default to separate in-memory
stores. That is not encryption. `userPrivate` is not encryption.

Use `generatedCacheStorageOverrides` so apps do not copy this wiring by hand:

```dart
final sharedStorage = await openHiveGeneratedCacheStorage();
final userPrivateKv = await openHiveUserPrivateGeneratedKeyValueStorage();
final encryptedKv = await openHiveEncryptedGeneratedKeyValueStorage(
  encryptionKey: key, // 32-byte platform key, not the session token
);

final container = ProviderContainer(
  overrides: generatedCacheStorageOverrides(
    sharedStorage: sharedStorage,
    userPrivateKeyValue: userPrivateKv,
    encryptedKeyValue: encryptedKv,
    userId: userId,
  ),
);
```

Mutation retry persistence is stored on the **encrypted** KV while signed in.

Prefer `GeneratedCacheSession` for login/logout. Rebuild `ProviderScope`
after each change — overrides are a snapshot:

```dart
final session = GeneratedCacheSession(
  sharedStorage: sharedStorage,
  userPrivateKeyValue: userPrivateKv,
  encryptedKeyValue: encryptedKv,
);

session.signIn(userId);
// ProviderScope(overrides: session.overrides, ...)

await session.signOut(
  retryQueue: ref.read(mutationRetryQueueProvider),
);
```

`openHiveUserPrivateGeneratedKeyValueStorage` and
`openHiveEncryptedGeneratedKeyValueStorage` register `closeOnLogout` by
default. `signOut` and `switchUser` close those boxes after deleting that
user's keys. The next read or write opens the same files again. Pass
`closeOnLogout: false` when logout should keep a box open.

Signed out, only the shared catalog stays mounted. `switchUser` deletes the
previous user's keys before signing in. Switching back does not restore them.

## Sync Warnings

`refreshWarningProvider` aggregates cache refresh failures and queued mutation
retries into one state object. Generated mutation commands record a queued
mutation warning when a connection-like failure is eligible for retry. The
default `mutationRetryQueueProvider` keeps `queuedMutationCount` synchronized
after queue schedule, retry, cancel, and clear operations. Generated cached
queries clear refresh-failure warnings after a successful remote refresh while
preserving queued mutation warnings.

`staleCacheWarningProvider` is separate and opt-in. Set
`@CachedQuery(reportStale: true)` on a background-refresh query. When that
query serves an expired index, it records `staleObjectCount` (the index id
count) and `isSyncing`. A successful refresh clears that source. A failed
refresh keeps the count and clears `isSyncing`. A still-fresh cache hit does
not touch the notifier. Queries without the flag never do. UI copy while
syncing: `Syncing with server, $n objects still stale`.

```dart
final warning = ref.watch(refreshWarningProvider);

if (warning.hasWarning) {
  final queued = warning.queuedMutationCount;
  final nextRetryAt = warning.nextRetryAt;
}
```
