# riverpod_for_serverpod_hive_storage

Hive storage adapter for `riverpod_for_serverpod_runtime`.

Cache data on the device is a **copy of server data**. Authorization stays on
the Serverpod session. Hive AES here is device-at-rest, not end-to-end.

Keep three classes of data in separate places:

```text
Public catalog          User-private API data           Secrets
(work types, enums)     (signed-in user's rows)         (tokens, passwords)
        |                        |                              |
   plain Hive box          encrypted + namespaced            do not cache
```

`@CachedQuery(secure: true)` only selects `generatedSecureCacheStorageProvider`.
It does **not** encrypt by itself.

## Public catalog

Do not pass an encryption key. This box stays plaintext:

```dart
final publicStorage = await openHiveGeneratedCacheStorage(
  boxName: 'generated_cache',
);
```

## User-private cache

Open the secure box with a **32-byte platform-stored key**. Do not derive it
from the session token.

```dart
final secureKv = await openHiveSecureGeneratedKeyValueStorage(
  encryptionKey: key, // 32 bytes from platform storage
);

final container = ProviderContainer(
  overrides: [
    ...generatedCacheStorageOverrides(
      publicStorage: publicStorage,
      secureKeyValue: secureKv,
      userId: userId,
    ),
  ],
);
```

That helper:

- mounts the public catalog unencrypted
- namespaces the encrypted box as `user/$userId`
- persists mutation retries on the **secure** KV, not the public box

On logout, clear that user then drop the secure override (see runtime
`unbindGeneratedSecureUserCache`). Closing the Hive box is a login-lifecycle
step, not required just to bind.
