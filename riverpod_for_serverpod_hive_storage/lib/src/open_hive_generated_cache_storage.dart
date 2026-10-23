import 'package:hive/hive.dart';
import 'package:riverpod_for_serverpod_runtime/riverpod_for_serverpod_runtime.dart';

import 'hive_generated_key_value_storage.dart';

/// Opens the unencrypted **shared catalog** box.
///
/// Do not pass [encryptionKey] here. Per-user plaintext cache uses
/// [openHiveUserPrivateGeneratedKeyValueStorage]. Sensitive rows use
/// [openHiveEncryptedGeneratedKeyValueStorage].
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

/// Opens the plaintext box for `CacheDataKind.userPrivate`.
///
/// No encryption key. Wrap with [bindGeneratedUserCache] before mounting as
/// `generatedUserPrivateCacheStorageProvider`.
Future<HiveGeneratedKeyValueStorage>
    openHiveUserPrivateGeneratedKeyValueStorage({
  String boxName = 'generated_user_private_cache',
  String? path,
}) {
  return openHiveGeneratedKeyValueStorage(
    boxName: boxName,
    path: path,
  );
}

const hiveAesKeyLength = 32;

const _encryptedCacheRequiresKey =
    'Encrypted Hive cache requires a 32-byte encryptionKey (or encryptionCipher). '
    'Provide a platform-stored key; do not derive it from the session token.';

/// Opens the encrypted box for `CacheDataKind.encrypted`.
///
/// Requires a 32-byte [encryptionKey] (or [encryptionCipher]). The key must
/// come from platform storage, not the session token.
Future<HiveGeneratedKeyValueStorage> openHiveEncryptedGeneratedKeyValueStorage({
  String boxName = 'generated_encrypted_cache',
  String? path,
  HiveCipher? encryptionCipher,
  List<int>? encryptionKey,
}) async {
  if (encryptionCipher == null && encryptionKey == null) {
    throw ArgumentError(_encryptedCacheRequiresKey);
  }
  return openHiveGeneratedKeyValueStorage(
    boxName: boxName,
    path: path,
    encryptionCipher: encryptionCipher,
    encryptionKey: encryptionKey,
  );
}

/// Encrypted JSON cache over [openHiveEncryptedGeneratedKeyValueStorage].
///
/// Still wrap with [bindGeneratedUserCache] before mounting as
/// `generatedEncryptedCacheStorageProvider`.
Future<JsonGeneratedCacheStorage> openHiveEncryptedGeneratedCacheStorage({
  String boxName = 'generated_encrypted_cache',
  String? path,
  HiveCipher? encryptionCipher,
  List<int>? encryptionKey,
}) async {
  final keyValueStorage = await openHiveEncryptedGeneratedKeyValueStorage(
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
