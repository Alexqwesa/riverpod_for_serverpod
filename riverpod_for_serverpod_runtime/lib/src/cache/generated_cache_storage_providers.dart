import 'package:riverpod/misc.dart' show Override;
import 'package:riverpod/riverpod.dart';
import 'package:riverpod_for_serverpod_runtime/src/cache/generated_cache_storage.dart';
import 'package:riverpod_for_serverpod_runtime/src/cache/generated_key_value_storage.dart';
import 'package:riverpod_for_serverpod_runtime/src/cache/generated_secure_cache.dart';
import 'package:riverpod_for_serverpod_runtime/src/cache/json_generated_cache_storage.dart';
import 'package:riverpod_for_serverpod_runtime/src/cache/memory_generated_cache_storage.dart';
import 'package:riverpod_for_serverpod_runtime/src/retry/in_memory_mutation_retry_queue.dart';

/// Default storage used by generated cached-query providers.
///
/// Production apps should usually override this provider with a persistent
/// adapter such as the Hive storage package. The in-memory default keeps
/// generated code usable in tests and demos without extra setup.
final generatedCacheStorageProvider =
    FutureProvider<GeneratedCacheStorage>((ref) async {
  return MemoryGeneratedCacheStorage();
});

/// Default storage used by generated cached-query providers for `secure: true`.
///
/// `secure: true` only selects this provider. The default is a separate
/// in-memory store and is **not** encryption. Override with
/// [generatedCacheStorageOverrides] (encrypted Hive box + `user/$userId`
/// namespace). Do not put public catalog data here.
final generatedSecureCacheStorageProvider =
    FutureProvider<GeneratedCacheStorage>((ref) async {
  return MemoryGeneratedCacheStorage();
});

/// Mounts the two cache stores and puts mutation-retry persistence on the
/// **secure** key-value store.
///
/// - [publicStorage] is the unencrypted catalog ([generatedCacheStorageProvider]).
/// - [secureKeyValue] must be the encrypted box (Hive AES with a platform key,
///   not the session token).
/// - Retry queue state is stored on [secureKeyValue], never on the public box.
List<Override> generatedCacheStorageOverrides({
  required GeneratedCacheStorage publicStorage,
  required GeneratedKeyValueStorage secureKeyValue,
  required String userId,
}) {
  final secure = bindGeneratedSecureUserCache(
    inner: JsonGeneratedCacheStorage(secureKeyValue),
    userId: userId,
  );
  return [
    generatedCacheStorageProvider.overrideWith((ref) async => publicStorage),
    generatedSecureCacheStorageProvider.overrideWith((ref) async => secure),
    mutationRetryPersistenceStorageProvider.overrideWithValue(secureKeyValue),
  ];
}
