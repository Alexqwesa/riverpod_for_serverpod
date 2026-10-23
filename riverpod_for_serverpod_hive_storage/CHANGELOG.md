## 4.0.0

- Renamed the keyed opener to `openHiveEncryptedGeneratedKeyValueStorage` /
  `openHiveEncryptedGeneratedCacheStorage`. Opening the encrypted box without
  a 32-byte key (or cipher) fails. Do not derive the key from the session
  token. The shared catalog helper stays unencrypted.
- Added `openHiveUserPrivateGeneratedKeyValueStorage` (plaintext per-user box).
- Per-user openers register `closeOnLogout`. `GeneratedCacheSession.signOut`
  and `switchUser` close those boxes after deleting that user's keys. The
  next read opens the same files again.

## 3.0.0

- Added the initial Hive key-value storage adapter.
