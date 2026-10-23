import 'package:riverpod_for_serverpod_runtime/src/cache/generated_cache_storage.dart';
import 'package:riverpod_for_serverpod_runtime/src/cache/generated_key_value_storage.dart';
import 'package:riverpod_for_serverpod_runtime/src/cache/namespaced_generated_cache_storage.dart';

/// Namespace used for per-user `userPrivate` and `encrypted` cache records.
///
/// Example: `user/42`.
String generatedUserCacheNamespace(String userId) {
  final id = userId.trim();
  if (id.isEmpty) {
    throw ArgumentError.value(
      userId,
      'userId',
      'Per-user cache namespace requires a non-empty user id.',
    );
  }
  return 'user/$id';
}

/// Wraps [inner] so entity/index keys are scoped to `user/$userId`.
///
/// Use for both `CacheDataKind.userPrivate` and `CacheDataKind.encrypted`
/// boxes. They must still be **different** underlying stores.
NamespacedGeneratedCacheStorage bindGeneratedUserCache({
  required GeneratedCacheStorage inner,
  required String userId,
}) {
  return NamespacedGeneratedCacheStorage(
    inner: inner,
    namespace: generatedUserCacheNamespace(userId),
  );
}

/// Deletes cache records for `user/$userId` from the underlying KV.
///
/// Does not close the store. [GeneratedCacheSession.signOut] closes stores
/// that registered [GeneratedCacheLogoutCloseable.closeOnLogout] after this
/// returns.
Future<void> unbindGeneratedUserCache({
  required GeneratedKeyValueStorage storage,
  required String userId,
}) {
  return clearGeneratedCacheNamespace(
    storage: storage,
    namespace: generatedUserCacheNamespace(userId),
  );
}
