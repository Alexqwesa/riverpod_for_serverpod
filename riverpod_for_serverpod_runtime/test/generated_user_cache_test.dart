import 'package:riverpod/riverpod.dart';
import 'package:riverpod_for_serverpod_runtime/riverpod_for_serverpod_runtime.dart';
import 'package:test/test.dart';

void main() {
  group('generatedUserCacheNamespace', () {
    test('prefixes a trimmed user id', () {
      expect(generatedUserCacheNamespace(' 42 '), 'user/42');
    });

    test('rejects an empty user id', () {
      expect(() => generatedUserCacheNamespace('  '), throwsArgumentError);
    });
  });

  group('generatedCacheStorageOverrides', () {
    test('shared, user-private, and encrypted writes stay isolated', () async {
      final sharedKv = MemoryGeneratedKeyValueStorage();
      final userPrivateKv = MemoryGeneratedKeyValueStorage();
      final encryptedKv = MemoryGeneratedKeyValueStorage();
      final container = ProviderContainer(
        overrides: generatedCacheStorageOverrides(
          sharedStorage: JsonGeneratedCacheStorage(sharedKv),
          userPrivateKeyValue: userPrivateKv,
          encryptedKeyValue: encryptedKv,
          userId: 'a',
        ),
      );
      addTearDown(container.dispose);

      final shared =
          await container.read(generatedSharedCacheStorageProvider.future);
      final userPrivate =
          await container.read(generatedUserPrivateCacheStorageProvider.future);
      final encrypted =
          await container.read(generatedEncryptedCacheStorageProvider.future);

      Future<void> write(
        GeneratedCacheStorage storage,
        String name,
      ) {
        return storage.writeEntity(
          CachedEntityRecord(
            entityType: 'WorkType',
            id: '1',
            json: {'id': 1, 'name': name},
            updatedAt: DateTime.utc(2026),
            cacheVersion: 1,
          ),
        );
      }

      await write(shared, 'shared');
      await write(userPrivate, 'user');
      await write(encrypted, 'secret');

      expect(
        (await shared.readEntity('WorkType', '1'))!.json['name'],
        'shared',
      );
      expect(
        (await userPrivate.readEntity('WorkType', '1'))!.json['name'],
        'user',
      );
      expect(
        (await encrypted.readEntity('WorkType', '1'))!.json['name'],
        'secret',
      );
      expect(
        await JsonGeneratedCacheStorage(userPrivateKv)
            .readEntity('WorkType', '1'),
        isNull,
      );
      expect(
        await JsonGeneratedCacheStorage(encryptedKv)
            .readEntity('WorkType', '1'),
        isNull,
      );
    });

    test('user A cannot read user B after bind', () async {
      final kv = MemoryGeneratedKeyValueStorage();
      final userA = bindGeneratedUserCache(
        inner: JsonGeneratedCacheStorage(kv),
        userId: 'a',
      );
      final userB = bindGeneratedUserCache(
        inner: JsonGeneratedCacheStorage(kv),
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
      final kv = MemoryGeneratedKeyValueStorage();
      final userA = bindGeneratedUserCache(
        inner: JsonGeneratedCacheStorage(kv),
        userId: 'a',
      );
      final userB = bindGeneratedUserCache(
        inner: JsonGeneratedCacheStorage(kv),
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

      await unbindGeneratedUserCache(storage: kv, userId: 'a');

      expect(await userA.readEntity('Note', '1'), isNull);
      expect(await userB.readEntity('Note', '1'), isNotNull);
    });

    test('puts mutation retry persistence on the encrypted KV', () async {
      final userPrivateKv = MemoryGeneratedKeyValueStorage();
      final encryptedKv = MemoryGeneratedKeyValueStorage();
      final container = ProviderContainer(
        overrides: generatedCacheStorageOverrides(
          sharedStorage: JsonGeneratedCacheStorage(
            MemoryGeneratedKeyValueStorage(),
          ),
          userPrivateKeyValue: userPrivateKv,
          encryptedKeyValue: encryptedKv,
          userId: 'a',
        ),
      );
      addTearDown(container.dispose);

      expect(
        container.read(mutationRetryPersistenceStorageProvider),
        same(encryptedKv),
      );
    });
  });
}
