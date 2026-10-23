## Unreleased

- Added `openHiveSecureGeneratedKeyValueStorage` / `openHiveSecureGeneratedCacheStorage`.
  Opening the secure box without a 32-byte key (or cipher) fails. Do not derive
  the key from the session token. The public catalog helper stays unencrypted.

## 3.0.0

- Added the initial Hive key-value storage adapter.
