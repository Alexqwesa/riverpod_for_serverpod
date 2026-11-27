# Riverpod 3 Code Generation

## Ref.cacheFor

Generated `Ref.cacheFor` checks `Ref.mounted` before calling
`keepAlive` and `onDispose`.

```dart
extension RefCacheForExtension on Ref {
  void cacheFor(Duration duration) {
    if (!mounted) return;
    final link = keepAlive();
    final timer = Timer(duration, link.close);

    onDispose(timer.cancel);
  }
}
```

Generated providers call `cacheFor` only after an endpoint request succeeds.
Failed requests are therefore not kept alive as successful cached values.

## Generated Provider Example

```dart
abstract class RefAdminEndpoint {
  static final listRoles = FutureProvider.autoDispose<List<Role>>((ref) async {
    ref
      ..watch(refUpdateAllGeneratedProviders)
      ..watch(refUpdateAll);

    final result = await ref.watch(clientProvider).admin.listRoles();

    ref.cacheFor(const Duration(minutes: 3));

    return result;
  });

  static void invalidateAfterUpdateUsersRole(MutationTarget target) {
    RefAdminEndpoint.updateAll(target);
    RefUserEndpoint.updateAll(target);
  }
}
```

## Riverpod 3 Automatic Retry

Riverpod 3 automatically retries failed providers by default. Generated endpoint
providers disable that behavior with:

```dart
retry: _noProviderRetry
```

Generated mutation commands and the runtime retry queue provide explicit retry
behavior for eligible idempotent mutations.
