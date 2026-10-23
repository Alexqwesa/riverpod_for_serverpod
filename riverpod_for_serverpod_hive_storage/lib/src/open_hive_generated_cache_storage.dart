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
  bool closeOnLogout = false,
}) async {
  if (encryptionCipher != null && encryptionKey != null) {
    throw ArgumentError(
      'Provide either encryptionCipher or encryptionKey, not both.',
    );
  }

  final cipher = encryptionCipher ?? _cipherFromEncryptionKey(encryptionKey);
  final box = await Hive.openBox<String>(
    boxName,
    path: path,
    encryptionCipher: cipher,
  );

  return HiveGeneratedKeyValueStorage(
    box,
    path: path,
    encryptionCipher: cipher,
    closeOnLogout: closeOnLogout,
  );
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
///
/// [closeOnLogout] registers the box with [GeneratedCacheSession.signOut].
/// The next read or write opens it again. Pass false to keep the file open
/// across logout.
Future<HiveGeneratedKeyValueStorage>
    openHiveUserPrivateGeneratedKeyValueStorage({
  String boxName = 'generated_user_private_cache',
  String? path,
  bool closeOnLogout = true,
}) {
  return openHiveGeneratedKeyValueStorage(
    boxName: boxName,
    path: path,
    closeOnLogout: closeOnLogout,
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
///
/// [closeOnLogout] registers the box with [GeneratedCacheSession.signOut].
/// The next read or write opens it again with the same cipher. Pass false to
/// keep the file open across logout.
Future<HiveGeneratedKeyValueStorage> openHiveEncryptedGeneratedKeyValueStorage({
  String boxName = 'generated_encrypted_cache',
  String? path,
  HiveCipher? encryptionCipher,
  List<int>? encryptionKey,
  bool closeOnLogout = true,
}) async {
  if (encryptionCipher == null && encryptionKey == null) {
    throw ArgumentError(_encryptedCacheRequiresKey);
  }
  return openHiveGeneratedKeyValueStorage(
    boxName: boxName,
    path: path,
    encryptionCipher: encryptionCipher,
    encryptionKey: encryptionKey,
    closeOnLogout: closeOnLogout,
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
