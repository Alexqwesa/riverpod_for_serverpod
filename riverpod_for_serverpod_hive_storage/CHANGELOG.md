## Unreleased

- Added `openHiveUserPrivateGeneratedKeyValueStorage` (plaintext per-user box).
- Renamed the keyed opener to `openHiveEncryptedGeneratedKeyValueStorage` /
  `openHiveEncryptedGeneratedCacheStorage`. Opening the encrypted box without
  a 32-byte key (or cipher) fails. Do not derive the key from the session
  token. The shared catalog helper stays unencrypted.
- `HiveGeneratedKeyValueStorage.close()` closes the Hive box after logout.

## 3.0.0

- Added the initial Hive key-value storage adapter.
