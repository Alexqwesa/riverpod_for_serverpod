import 'package:riverpod/misc.dart' show Override;
import 'package:riverpod/riverpod.dart';
import 'package:riverpod_for_serverpod_runtime/src/cache/generated_cache_storage.dart';
import 'package:riverpod_for_serverpod_runtime/src/cache/generated_key_value_storage.dart';
import 'package:riverpod_for_serverpod_runtime/src/cache/generated_user_cache.dart';
import 'package:riverpod_for_serverpod_runtime/src/cache/json_generated_cache_storage.dart';
import 'package:riverpod_for_serverpod_runtime/src/cache/memory_generated_cache_storage.dart';
import 'package:riverpod_for_serverpod_runtime/src/retry/in_memory_mutation_retry_queue.dart';

/// Default storage for `CacheDataKind.shared` cached queries.
///
/// Production apps should override this with a persistent adapter such as
/// the Hive storage package. The in-memory default keeps generated code
/// usable in tests and demos without extra setup.
final generatedSharedCacheStorageProvider =
    FutureProvider<GeneratedCacheStorage>((ref) async {
  return MemoryGeneratedCacheStorage();
});

/// Default storage for `CacheDataKind.userPrivate` cached queries.
///
/// `userPrivate` only selects this provider. The default is a separate
/// in-memory store and is **not** encryption. Override with
/// [generatedCacheStorageOverrides] (plain Hive box + `user/$userId`).
final generatedUserPrivateCacheStorageProvider =
    FutureProvider<GeneratedCacheStorage>((ref) async {
  return MemoryGeneratedCacheStorage();
});

/// Default storage for `CacheDataKind.encrypted` cached queries.
///
/// `encrypted` only selects this provider. The default is a separate
/// in-memory store and is **not** encryption. Override with
/// [generatedCacheStorageOverrides] (Hive AES + `user/$userId`).
final generatedEncryptedCacheStorageProvider =
    FutureProvider<GeneratedCacheStorage>((ref) async {
  return MemoryGeneratedCacheStorage();
});

/// Mounts the three cache stores and puts mutation-retry persistence on the
/// **encrypted** key-value store.
///
/// - [sharedStorage] is the unencrypted catalog ([generatedSharedCacheStorageProvider]).
/// - [userPrivateKeyValue] is the plaintext per-user box.
/// - [encryptedKeyValue] must be the AES box (Hive AES with a platform key,
///   not the session token).
/// - Retry queue state is stored on [encryptedKeyValue], never on the shared box.
List<Override> generatedCacheStorageOverrides({
  required GeneratedCacheStorage sharedStorage,
  required GeneratedKeyValueStorage userPrivateKeyValue,
  required GeneratedKeyValueStorage encryptedKeyValue,
  required String userId,
}) {
  final userPrivate = bindGeneratedUserCache(
    inner: JsonGeneratedCacheStorage(userPrivateKeyValue),
    userId: userId,
  );
  final encrypted = bindGeneratedUserCache(
    inner: JsonGeneratedCacheStorage(encryptedKeyValue),
    userId: userId,
  );
  return [
    generatedSharedCacheStorageProvider.overrideWith(
      (ref) async => sharedStorage,
    ),
    generatedUserPrivateCacheStorageProvider.overrideWith(
      (ref) async => userPrivate,
    ),
    generatedEncryptedCacheStorageProvider.overrideWith(
      (ref) async => encrypted,
    ),
    mutationRetryPersistenceStorageProvider
        .overrideWithValue(encryptedKeyValue),
  ];
}
