# riverpod_for_serverpod_hive_storage

Hive storage adapter for `riverpod_for_serverpod_runtime`.

Cache data on the device is a **copy of server data**. Authorization stays on
the Serverpod session. Hive AES here is device-at-rest, not end-to-end.

Keep three stores separate. Secrets (tokens, passwords) are a fourth class
and must not be cached:

```text
shared                  userPrivate                     encrypted
(work types, enums)     (signed-in user's rows)         (PII / sensitive rows)
        |                        |                              |
   plain Hive box          plaintext + user/$id            Hive AES + user/$id
```

`@CachedQuery(dataKind: ...)` only selects the matching provider. It does
**not** encrypt by itself. `userPrivate` is not encryption.

## Shared catalog

Do not pass an encryption key. This box stays plaintext and survives logout:

```dart
final sharedStorage = await openHiveGeneratedCacheStorage(
  boxName: 'generated_cache',
);
```

## User-private cache

Plaintext, namespaced `user/$userId`, cleared on logout:

```dart
final userPrivateKv = await openHiveUserPrivateGeneratedKeyValueStorage();
```

## Encrypted cache

Open with a **32-byte platform-stored key**. Do not derive it from the session
token.

```dart
final encryptedKv = await openHiveEncryptedGeneratedKeyValueStorage(
  encryptionKey: key, // 32 bytes from platform storage
);

final container = ProviderContainer(
  overrides: [
    ...generatedCacheStorageOverrides(
      sharedStorage: sharedStorage,
      userPrivateKeyValue: userPrivateKv,
      encryptedKeyValue: encryptedKv,
      userId: userId,
    ),
  ],
);
```

That helper:

- mounts the shared catalog unencrypted
- namespaces user-private and encrypted boxes as `user/$userId`
- persists mutation retries on the **encrypted** KV, not the shared box

Use `GeneratedCacheSession` for sign-in / logout. On logout it unbinds
`user/$userId` on both per-user stores, drops retry persistence, and closes
boxes those openers registered (`closeOnLogout`, the default). The shared
catalog box stays open. `switchUser` deletes the previous user's keys and
closes those same boxes; the next read opens the files again.

```dart
await session.signOut(
  retryQueue: ref.read(mutationRetryQueueProvider),
);
```
