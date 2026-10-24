import 'package:riverpod/misc.dart' show Override;
import 'package:riverpod/riverpod.dart';
import 'package:riverpod_for_serverpod_runtime/src/cache/generated_cache_storage.dart';
import 'package:riverpod_for_serverpod_runtime/src/cache/generated_cache_storage_providers.dart';
import 'package:riverpod_for_serverpod_runtime/src/cache/generated_key_value_storage.dart';
import 'package:riverpod_for_serverpod_runtime/src/cache/generated_user_cache.dart';
import 'package:riverpod_for_serverpod_runtime/src/cache/memory_generated_cache_storage.dart';
import 'package:riverpod_for_serverpod_runtime/src/retry/in_memory_mutation_retry_queue.dart';
import 'package:riverpod_for_serverpod_runtime/src/retry/mutation_retry_persistence.dart';

/// Login/logout lifecycle for the three generated cache stores.
///
/// Apply [overrides] to a **new** [ProviderContainer] / `ProviderScope` after
/// [signIn], [signOut], or [switchUser]. Riverpod does not update existing
/// container overrides in place.
///
/// ```text
/// signed out  → shared catalog only; per-user providers are empty memory
/// sign in     → bind user-private + encrypted as user/$id
/// logout      → unbind both namespaces, drop retry queue, shared stays
/// ```
class GeneratedCacheSession {
  GeneratedCacheSession({
    required this.sharedStorage,
    required this.userPrivateKeyValue,
    required this.encryptedKeyValue,
  });

  /// Unencrypted catalog. Survives logout.
  final GeneratedCacheStorage sharedStorage;

  /// Plaintext per-user box. Namespaced on sign-in.
  final GeneratedKeyValueStorage userPrivateKeyValue;

  /// AES per-user box. Namespaced on sign-in. Retry persistence lives here
  /// while signed in.
  final GeneratedKeyValueStorage encryptedKeyValue;

  String? _userId;

  /// Current signed-in user, or `null` when signed out.
  String? get userId => _userId;

  bool get isSignedIn => _userId != null;

  /// Provider overrides for the current [userId].
  List<Override> get overrides {
    final userId = _userId;
    if (userId == null) {
      return [
        generatedSharedCacheStorageProvider.overrideWith(
          (ref) async => sharedStorage,
        ),
        generatedUserPrivateCacheStorageProvider.overrideWith(
          (ref) async => MemoryGeneratedCacheStorage(),
        ),
        generatedEncryptedCacheStorageProvider.overrideWith(
          (ref) async => MemoryGeneratedCacheStorage(),
        ),
      ];
    }
    return generatedCacheStorageOverrides(
      sharedStorage: sharedStorage,
      userPrivateKeyValue: userPrivateKeyValue,
      encryptedKeyValue: encryptedKeyValue,
      userId: userId,
    );
  }

  /// Bind per-user stores as `user/$userId`. Does not apply [overrides];
  /// rebuild the container afterward.
  void signIn(String userId) {
    generatedUserCacheNamespace(userId);
    _userId = userId.trim();
  }

  /// Clears that user's cache keys, drops retry state, and returns to signed
  /// out. Shared catalog records are left in [sharedStorage].
  ///
  /// Stores that registered [GeneratedCacheLogoutCloseable.closeOnLogout]
  /// are closed after their keys are deleted. The next read or write opens
  /// the same files again.
  Future<void> signOut({
    InMemoryMutationRetryQueue? retryQueue,
  }) async {
    final userId = _userId;
    if (userId != null) {
      await unbindGeneratedUserCache(
        storage: userPrivateKeyValue,
        userId: userId,
      );
      await unbindGeneratedUserCache(
        storage: encryptedKeyValue,
        userId: userId,
      );
    }
    retryQueue?.clear();
    if (retryQueue != null) {
      await retryQueue.flush();
    }
    await encryptedKeyValue.delete(mutationRetryPersistenceStateKey);
    await _closeRegisteredBox(userPrivateKeyValue);
    await _closeRegisteredBox(encryptedKeyValue);
    _userId = null;
  }

  /// Deletes the current user's cache keys, then signs in [userId].
  ///
  /// Closes registered boxes the same way as [signOut]. Switching back does
  /// not restore those keys; the next read loads them from the server.
  Future<void> switchUser(
    String userId, {
    InMemoryMutationRetryQueue? retryQueue,
  }) async {
    await signOut(retryQueue: retryQueue);
    signIn(userId);
  }

  Future<void> _closeRegisteredBox(GeneratedKeyValueStorage storage) async {
    if (storage is! GeneratedCacheLogoutCloseable) return;
    // Interface types are not promoted by `is`.
    final closable = storage as GeneratedCacheLogoutCloseable;
    if (closable.closeOnLogout) await closable.close();
  }
}
