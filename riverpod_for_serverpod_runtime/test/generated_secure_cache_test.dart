import 'package:riverpod/riverpod.dart';
import 'package:riverpod_for_serverpod_runtime/riverpod_for_serverpod_runtime.dart';
import 'package:test/test.dart';

void main() {
  group('generatedSecureUserNamespace', () {
    test('prefixes a trimmed user id', () {
      expect(generatedSecureUserNamespace(' 42 '), 'user/42');
    });

    test('rejects an empty user id', () {
      expect(() => generatedSecureUserNamespace('  '), throwsArgumentError);
    });
  });

  group('generatedCacheStorageOverrides', () {
    test('public writes are invisible to the secure store and vice versa',
        () async {
      final publicKv = MemoryGeneratedKeyValueStorage();
      final secureKv = MemoryGeneratedKeyValueStorage();
      final container = ProviderContainer(
        overrides: generatedCacheStorageOverrides(
          publicStorage: JsonGeneratedCacheStorage(publicKv),
          secureKeyValue: secureKv,
          userId: 'a',
        ),
      );
      addTearDown(container.dispose);

      final public = await container.read(generatedCacheStorageProvider.future);
      final secure =
          await container.read(generatedSecureCacheStorageProvider.future);

      await public.writeEntity(
        CachedEntityRecord(
          entityType: 'WorkType',
          id: '1',
          json: const {'id': 1, 'name': 'public'},
          updatedAt: DateTime.utc(2026),
          cacheVersion: 1,
        ),
      );
      await secure.writeEntity(
        CachedEntityRecord(
          entityType: 'WorkType',
          id: '1',
          json: const {'id': 1, 'name': 'private'},
          updatedAt: DateTime.utc(2026),
          cacheVersion: 1,
        ),
      );

      expect(
          (await public.readEntity('WorkType', '1'))!.json['name'], 'public');
      expect(
          (await secure.readEntity('WorkType', '1'))!.json['name'], 'private');
      expect(
        await JsonGeneratedCacheStorage(secureKv).readEntity('WorkType', '1'),
        isNull,
      );
    });

    test('user A cannot read user B after bind', () async {
      final secureKv = MemoryGeneratedKeyValueStorage();
      final userA = bindGeneratedSecureUserCache(
        inner: JsonGeneratedCacheStorage(secureKv),
        userId: 'a',
      );
      final userB = bindGeneratedSecureUserCache(
        inner: JsonGeneratedCacheStorage(secureKv),
        userId: 'b',
      );

      await userA.writeEntity(
        CachedEntityRecord(
          entityType: 'Note',
          id: '1',
          json: const {'id': 1, 'body': 'a-only'},
          updatedAt: DateTime.utc(2026),
          cacheVersion: 1,
        ),
      );

      expect(await userB.readEntity('Note', '1'), isNull);
      expect((await userA.readEntity('Note', '1'))!.json['body'], 'a-only');
    });

    test('unbind clears only that user namespace', () async {
      final secureKv = MemoryGeneratedKeyValueStorage();
      final userA = bindGeneratedSecureUserCache(
        inner: JsonGeneratedCacheStorage(secureKv),
        userId: 'a',
      );
      final userB = bindGeneratedSecureUserCache(
        inner: JsonGeneratedCacheStorage(secureKv),
        userId: 'b',
      );
      final record = CachedEntityRecord(
        entityType: 'Note',
        id: '1',
        json: const {'id': 1},
        updatedAt: DateTime.utc(2026),
        cacheVersion: 1,
      );
      await userA.writeEntity(record);
      await userB.writeEntity(record);

      await unbindGeneratedSecureUserCache(storage: secureKv, userId: 'a');

      expect(await userA.readEntity('Note', '1'), isNull);
      expect(await userB.readEntity('Note', '1'), isNotNull);
    });

    test('puts mutation retry persistence on the secure KV', () async {
      final publicKv = MemoryGeneratedKeyValueStorage();
      final secureKv = MemoryGeneratedKeyValueStorage();
      final container = ProviderContainer(
        overrides: generatedCacheStorageOverrides(
          publicStorage: JsonGeneratedCacheStorage(publicKv),
          secureKeyValue: secureKv,
          userId: 'a',
        ),
      );
      addTearDown(container.dispose);

      expect(
        container.read(mutationRetryPersistenceStorageProvider),
        same(secureKv),
      );
    });
  });
}
