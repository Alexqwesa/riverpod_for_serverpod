import 'package:riverpod/riverpod.dart';
import 'package:riverpod_for_serverpod_runtime/riverpod_for_serverpod_runtime.dart';
import 'package:test/test.dart';

void main() {
  group('generated cache storage providers', () {
    test('default shared, user-private, and encrypted stores are separate',
        () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final shared =
          await container.read(generatedSharedCacheStorageProvider.future);
      final userPrivate =
          await container.read(generatedUserPrivateCacheStorageProvider.future);
      final encrypted =
          await container.read(generatedEncryptedCacheStorageProvider.future);

      expect(shared, isA<MemoryGeneratedCacheStorage>());
      expect(userPrivate, isA<MemoryGeneratedCacheStorage>());
      expect(encrypted, isA<MemoryGeneratedCacheStorage>());
      expect(identical(shared, userPrivate), isFalse);
      expect(identical(shared, encrypted), isFalse);
      expect(identical(userPrivate, encrypted), isFalse);
    });

    test('shared, user-private, and encrypted overrides isolate entity writes',
        () async {
      final shared = MemoryGeneratedCacheStorage();
      final userPrivate = MemoryGeneratedCacheStorage();
      final encrypted = MemoryGeneratedCacheStorage();
      final container = ProviderContainer(
        overrides: [
          generatedSharedCacheStorageProvider.overrideWith(
            (ref) async => shared,
          ),
          generatedUserPrivateCacheStorageProvider.overrideWith(
            (ref) async => userPrivate,
          ),
          generatedEncryptedCacheStorageProvider.overrideWith(
            (ref) async => encrypted,
          ),
        ],
      );
      addTearDown(container.dispose);

      Future<GeneratedEntityCache<_TestDoc>> cacheFor(
        FutureProvider<GeneratedCacheStorage> provider,
      ) async {
        final storage = await container.read(provider.future);
        return GeneratedEntityCache<_TestDoc>(
          storage: storage,
          entityType: 'Note',
          cacheVersion: 1,
          idOf: (e) => e.id,
          toJson: (e) => e.toJson(),
          fromJson: _TestDoc.fromJson,
        );
      }

      final sharedCache = await cacheFor(generatedSharedCacheStorageProvider);
      final userPrivateCache =
          await cacheFor(generatedUserPrivateCacheStorageProvider);
      final encryptedCache =
          await cacheFor(generatedEncryptedCacheStorageProvider);

      await sharedCache.putOne(_TestDoc(1, 'shared-only'));
      await userPrivateCache.putOne(_TestDoc(1, 'user-only'));
      await encryptedCache.putOne(_TestDoc(1, 'encrypted-only'));

      expect((await sharedCache.getById(1))!.title, 'shared-only');
      expect((await userPrivateCache.getById(1))!.title, 'user-only');
      expect((await encryptedCache.getById(1))!.title, 'encrypted-only');
    });

    test('can be overridden by apps', () async {
      final storage = MemoryGeneratedCacheStorage();
      final container = ProviderContainer(
        overrides: [
          generatedSharedCacheStorageProvider.overrideWith(
            (ref) async => storage,
          ),
        ],
      );
      addTearDown(container.dispose);

      expect(
        await container.read(generatedSharedCacheStorageProvider.future),
        same(storage),
      );
    });
  });
}

class _TestDoc {
  _TestDoc(this.id, this.title);

  final int id;
  final String title;

  Map<String, Object?> toJson() => {'id': id, 'title': title};

  static _TestDoc fromJson(Map<String, Object?> json) {
    return _TestDoc(json['id']! as int, json['title']! as String);
  }
}
