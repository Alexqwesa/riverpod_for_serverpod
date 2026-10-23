import 'package:riverpod_for_serverpod_runtime/src/cache/generated_cache_storage.dart';
import 'package:riverpod_for_serverpod_runtime/src/cache/generated_key_value_storage.dart';
import 'package:riverpod_for_serverpod_runtime/src/cache/namespaced_generated_cache_storage.dart';

/// Namespace used for per-user private cache records.
///
/// Example: `user/42`.
String generatedSecureUserNamespace(String userId) {
  final id = userId.trim();
  if (id.isEmpty) {
    throw ArgumentError.value(
      userId,
      'userId',
      'Secure cache namespace requires a non-empty user id.',
    );
  }
  return 'user/$id';
}

/// Wraps [inner] so entity/index keys are scoped to `user/$userId`.
NamespacedGeneratedCacheStorage bindGeneratedSecureUserCache({
  required GeneratedCacheStorage inner,
  required String userId,
}) {
  return NamespacedGeneratedCacheStorage(
    inner: inner,
    namespace: generatedSecureUserNamespace(userId),
  );
}

/// Deletes cache records for `user/$userId` from the underlying KV.
///
/// Does not close the Hive box; call this on logout before dropping the
/// secure provider override.
Future<void> unbindGeneratedSecureUserCache({
  required GeneratedKeyValueStorage storage,
  required String userId,
}) {
  return clearGeneratedCacheNamespace(
    storage: storage,
    namespace: generatedSecureUserNamespace(userId),
  );
}

