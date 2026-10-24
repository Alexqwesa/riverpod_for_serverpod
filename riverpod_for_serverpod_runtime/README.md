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

`GeneratedEntityCache<T>` supports optional `maxItems` LRU eviction. The
default is unlimited. A cap skips storing a longer list
(`CacheWriteResult.skippedTooLarge`) and drops that query's old index; the
caller still receives the server response. Unlimited is dangerous: every query
writes more rows, TTL expires indexes but not entity JSON, and pending-sync
rows are never evicted, so Hive or memory can grow without bound.

Entity rows are shared by id. Updating a row is visible to every list that
already names that id. List membership and order are not recalculated until
that query refetches.

Pending-sync records are not evicted. A just-written `putList` / `putOne`
keeps its own ids in that eviction pass, so a cap already filled with
pending rows cannot drop the new list (the cache may stay over the cap).
List reads return only fresh indexes by default, and can opt into stale
reads with `allowStale: true` or `readStaleList()` for offline fallback
after a refresh fails.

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
Operation keys are `project:Endpoint.method` or
`module:<nickname>:Endpoint.method`. Persist args go through
`encodeMutationRetryArgs` so `List<String>`, `DateTime`, nulls, and protocol
`toJson()` models survive restart. Queue writes are serialized; call
`flush()` / `dispose()` before closing the store. Entries whose `opKey` has
no registered replay stay on disk as `unreplayable` until
`discardUnreplayable()` or `clear()`. A second `schedule` of the same id
keeps attempt count and backoff (queue ownership).

`GeneratedEntityCache.putList` writes the index before LRU eviction. When
`maxItems` is set, a longer list returns `skippedTooLarge` and deletes that
index. An empty list is a stored miss (`[]`); a missing index is uncached
(`null`). Nullable generated queries use the empty index for a known-null
result.

`OptimisticPolicy.patchLocalCache` only sets `pendingSync` on the previous
row. It does not patch entity fields.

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
queries call `clearRefreshFailure(sourceKey)` after a successful remote
refresh so one healthy query does not hide another query that is still
broken. `clearRefreshFailures()` still zeros every refresh source; generated
code does not use that global clear. Queued mutation warnings stay.

`staleCacheWarningProvider` is separate and opt-in. Set
`@CachedQuery(reportStale: true)` on a background-refresh query. That flag
also enables `readList(..., allowStale: true)`. When that query serves an
expired index, it records `staleObjectCount` (the index id count) and
`isSyncing`. A successful refresh clears that source. A failed refresh keeps
the count and clears `isSyncing`. A still-fresh cache hit does not touch the
notifier. Queries without the flag never serve expired rows and never touch
the notifier. UI copy while syncing: `Syncing with server, $n objects still
stale`. Family instances use the cache index key (endpoint + method + args),
not the method name alone.

```dart
final warning = ref.watch(refreshWarningProvider);

if (warning.hasWarning) {
  final queued = warning.queuedMutationCount;
  final nextRetryAt = warning.nextRetryAt;
}
```
