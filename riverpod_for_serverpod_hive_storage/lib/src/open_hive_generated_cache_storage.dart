import 'package:hive/hive.dart';
import 'package:riverpod_for_serverpod_runtime/riverpod_for_serverpod_runtime.dart';

import 'hive_generated_key_value_storage.dart';

/// Opens the unencrypted **public catalog** box.
///
/// Do not pass [encryptionKey] here. User-private cache uses
/// [openHiveSecureGeneratedKeyValueStorage].
Future<HiveGeneratedKeyValueStorage> openHiveGeneratedKeyValueStorage({
  String boxName = 'generated_cache',
  String? path,
  HiveCipher? encryptionCipher,
  List<int>? encryptionKey,
}) async {
  if (encryptionCipher != null && encryptionKey != null) {
    throw ArgumentError(
      'Provide either encryptionCipher or encryptionKey, not both.',
    );
  }

  final box = await Hive.openBox<String>(
    boxName,
    path: path,
    encryptionCipher:
        encryptionCipher ?? _cipherFromEncryptionKey(encryptionKey),
  );

  return HiveGeneratedKeyValueStorage(box);
}

Future<JsonGeneratedCacheStorage> openHiveGeneratedCacheStorage({
  String boxName = 'generated_cache',
  String? path,
  HiveCipher? encryptionCipher,
  List<int>? encryptionKey,
}) async {
  final keyValueStorage = await openHiveGeneratedKeyValueStorage(
    boxName: boxName,
    path: path,
    encryptionCipher: encryptionCipher,
    encryptionKey: encryptionKey,
  );

  return JsonGeneratedCacheStorage(keyValueStorage);
}

const hiveAesKeyLength = 32;

const _secureCacheRequiresKey =
    'Secure Hive cache requires a 32-byte encryptionKey (or encryptionCipher). '
    'Provide a platform-stored key; do not derive it from the session token.';

/// Opens the encrypted box for `@CachedQuery(secure: true)`.
///
/// Requires a 32-byte [encryptionKey] (or [encryptionCipher]). The key must
/// come from platform storage, not the session token.
Future<HiveGeneratedKeyValueStorage> openHiveSecureGeneratedKeyValueStorage({
  String boxName = 'generated_secure_cache',
  String? path,
  HiveCipher? encryptionCipher,
  List<int>? encryptionKey,
}) async {
  if (encryptionCipher == null && encryptionKey == null) {
    throw ArgumentError(_secureCacheRequiresKey);
  }
  return openHiveGeneratedKeyValueStorage(
    boxName: boxName,
    path: path,
    encryptionCipher: encryptionCipher,
    encryptionKey: encryptionKey,
  );
}

/// Encrypted JSON cache over [openHiveSecureGeneratedKeyValueStorage].
///
/// Still wrap with [bindGeneratedSecureUserCache] before mounting as
/// `generatedSecureCacheStorageProvider`.
Future<JsonGeneratedCacheStorage> openHiveSecureGeneratedCacheStorage({
  String boxName = 'generated_secure_cache',
  String? path,
  HiveCipher? encryptionCipher,
  List<int>? encryptionKey,
}) async {
  final keyValueStorage = await openHiveSecureGeneratedKeyValueStorage(
    boxName: boxName,
    path: path,
    encryptionCipher: encryptionCipher,
    encryptionKey: encryptionKey,
  );
  return JsonGeneratedCacheStorage(keyValueStorage);
}

HiveAesCipher hiveAesCipherFromKey(List<int> encryptionKey) {
  if (encryptionKey.length != hiveAesKeyLength) {
    throw ArgumentError.value(
      encryptionKey.length,
      'encryptionKey',
      'Hive AES key must be exactly $hiveAesKeyLength bytes. '
          'Provide a platform-stored key; do not derive it from the session token.',
    );
  }
  return HiveAesCipher(encryptionKey);
}

HiveCipher? _cipherFromEncryptionKey(List<int>? encryptionKey) {
  if (encryptionKey == null) {
    return null;
  }
  return hiveAesCipherFromKey(encryptionKey);
}
