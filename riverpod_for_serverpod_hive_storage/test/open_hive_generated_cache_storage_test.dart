import 'dart:io';

import 'package:hive/hive.dart';
import 'package:riverpod_for_serverpod_hive_storage/riverpod_for_serverpod_hive_storage.dart';
import 'package:riverpod_for_serverpod_runtime/riverpod_for_serverpod_runtime.dart';
import 'package:test/test.dart';

void main() {
  group('openHiveGeneratedKeyValueStorage', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('rfsp_hive_open_test_');
    });

    tearDown(() async {
      await Hive.close();
      await tempDir.delete(recursive: true);
    });

    test('opens a plain Hive key-value storage', () async {
      final storage = await openHiveGeneratedKeyValueStorage(
        boxName: 'plain_cache',
        path: tempDir.path,
      );

      await storage.write('key', 'value');

      expect(await storage.read('key'), 'value');
    });

    test('opens an encrypted Hive key-value storage', () async {
      final storage = await openHiveGeneratedKeyValueStorage(
        boxName: 'encrypted_cache',
        path: tempDir.path,
        encryptionKey: List<int>.filled(32, 7),
      );

      await storage.write('key', 'secret');

      expect(await storage.read('key'), 'secret');
    });

    test('opens a high-level JSON cache storage', () async {
      final storage = await openHiveGeneratedCacheStorage(
        boxName: 'json_cache',
        path: tempDir.path,
      );

      expect(storage, isA<JsonGeneratedCacheStorage>());
    });

    test('user-private opener does not require a key', () async {
      final storage = await openHiveUserPrivateGeneratedKeyValueStorage(
        boxName: 'user_private',
        path: tempDir.path,
      );

      await storage.write('key', 'value');
      expect(await storage.read('key'), 'value');
    });

    test('encrypted opener fails without a key', () async {
      expect(
        () => openHiveEncryptedGeneratedKeyValueStorage(
          boxName: 'encrypted_missing_key',
          path: tempDir.path,
        ),
        throwsA(
          isA<ArgumentError>().having(
            (e) => e.message,
            'message',
            contains('Encrypted Hive cache requires a 32-byte encryptionKey'),
          ),
        ),
      );
    });

    test('encrypted opener rejects a key that is not 32 bytes', () async {
      expect(
        () => openHiveEncryptedGeneratedKeyValueStorage(
          boxName: 'encrypted_short_key',
          path: tempDir.path,
          encryptionKey: List<int>.filled(16, 1),
        ),
        throwsA(
          isA<ArgumentError>().having(
            (e) => e.message,
            'message',
            contains('exactly 32 bytes'),
          ),
        ),
      );
    });

    test('shared, user-private, and encrypted Hive boxes do not share records',
        () async {
      final shared = await openHiveGeneratedCacheStorage(
        boxName: 'shared_catalog',
        path: tempDir.path,
      );
      final userPrivateKv = await openHiveUserPrivateGeneratedKeyValueStorage(
        boxName: 'user_private',
        path: tempDir.path,
      );
      final encryptedKv = await openHiveEncryptedGeneratedKeyValueStorage(
        boxName: 'encrypted_private',
        path: tempDir.path,
        encryptionKey: List<int>.filled(32, 9),
      );
      final userPrivate = bindGeneratedUserCache(
        inner: JsonGeneratedCacheStorage(userPrivateKv),
        userId: 'a',
      );
      final encrypted = bindGeneratedUserCache(
        inner: JsonGeneratedCacheStorage(encryptedKv),
        userId: 'a',
      );

      await shared.writeEntity(
        CachedEntityRecord(
          entityType: 'WorkType',
          id: '1',
          json: const {'id': 1, 'name': 'catalog'},
          updatedAt: DateTime.utc(2026),
          cacheVersion: 1,
        ),
      );
      await userPrivate.writeEntity(
        CachedEntityRecord(
          entityType: 'WorkType',
          id: '1',
          json: const {'id': 1, 'name': 'user'},
          updatedAt: DateTime.utc(2026),
          cacheVersion: 1,
        ),
      );
      await encrypted.writeEntity(
        CachedEntityRecord(
          entityType: 'WorkType',
          id: '1',
          json: const {'id': 1, 'name': 'private'},
          updatedAt: DateTime.utc(2026),
          cacheVersion: 1,
        ),
      );

      expect(
          (await shared.readEntity('WorkType', '1'))!.json['name'], 'catalog');
      expect((await userPrivate.readEntity('WorkType', '1'))!.json['name'],
          'user');
      expect(
        (await encrypted.readEntity('WorkType', '1'))!.json['name'],
        'private',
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

    test('session logout clears per-user Hive keys, closes boxes, keeps shared',
        () async {
      final shared = await openHiveGeneratedCacheStorage(
        boxName: 'shared_catalog_logout',
        path: tempDir.path,
      );
      final userPrivateKv = await openHiveUserPrivateGeneratedKeyValueStorage(
        boxName: 'user_private_logout',
        path: tempDir.path,
      );
      final encryptedKv = await openHiveEncryptedGeneratedKeyValueStorage(
        boxName: 'encrypted_logout',
        path: tempDir.path,
        encryptionKey: List<int>.filled(32, 4),
      );
      final session = GeneratedCacheSession(
        sharedStorage: shared,
        userPrivateKeyValue: userPrivateKv,
        encryptedKeyValue: encryptedKv,
      );
      session.signIn('a');

      final record = CachedEntityRecord(
        entityType: 'WorkType',
        id: '1',
        json: const {'id': 1, 'name': 'x'},
        updatedAt: DateTime.utc(2026),
        cacheVersion: 1,
      );
      await shared.writeEntity(record);
      await bindGeneratedUserCache(
        inner: JsonGeneratedCacheStorage(userPrivateKv),
        userId: 'a',
      ).writeEntity(
        CachedEntityRecord(
          entityType: 'WorkType',
          id: '1',
          json: const {'id': 1, 'name': 'user'},
          updatedAt: DateTime.utc(2026),
          cacheVersion: 1,
        ),
      );
      await bindGeneratedUserCache(
        inner: JsonGeneratedCacheStorage(encryptedKv),
        userId: 'a',
      ).writeEntity(
        CachedEntityRecord(
          entityType: 'WorkType',
          id: '1',
          json: const {'id': 1, 'name': 'secret'},
          updatedAt: DateTime.utc(2026),
          cacheVersion: 1,
        ),
      );

      await session.signOut();

      expect(userPrivateKv.closeOnLogout, isTrue);
      expect(encryptedKv.closeOnLogout, isTrue);
      expect(userPrivateKv.box.isOpen, isFalse);
      expect(encryptedKv.box.isOpen, isFalse);
      expect(
        (await shared.readEntity('WorkType', '1'))!.json['name'],
        'x',
      );

      final userPrivateReopen =
          await openHiveUserPrivateGeneratedKeyValueStorage(
        boxName: 'user_private_logout',
        path: tempDir.path,
      );
      final encryptedReopen = await openHiveEncryptedGeneratedKeyValueStorage(
        boxName: 'encrypted_logout',
        path: tempDir.path,
        encryptionKey: List<int>.filled(32, 4),
      );
      expect(
        await JsonGeneratedCacheStorage(userPrivateReopen)
            .readEntity('WorkType', '1'),
        isNull,
      );
      expect(
        await JsonGeneratedCacheStorage(encryptedReopen)
            .readEntity('WorkType', '1'),
        isNull,
      );
      expect(await userPrivateKv.read('entity/user/a/WorkType/1'), isNull);
      expect(userPrivateKv.box.isOpen, isTrue);
    });

    test('closeOnLogout false leaves the per-user boxes open', () async {
      final userPrivateKv = await openHiveUserPrivateGeneratedKeyValueStorage(
        boxName: 'user_private_stay_open',
        path: tempDir.path,
        closeOnLogout: false,
      );
      final encryptedKv = await openHiveEncryptedGeneratedKeyValueStorage(
        boxName: 'encrypted_stay_open',
        path: tempDir.path,
        encryptionKey: List<int>.filled(32, 5),
        closeOnLogout: false,
      );
      final session = GeneratedCacheSession(
        sharedStorage: MemoryGeneratedCacheStorage(),
        userPrivateKeyValue: userPrivateKv,
        encryptedKeyValue: encryptedKv,
      );
      session.signIn('a');

      await session.signOut();

      expect(userPrivateKv.box.isOpen, isTrue);
      expect(encryptedKv.box.isOpen, isTrue);
    });

    test('switchUser deletes the previous user and closes the boxes', () async {
      final userPrivateKv = await openHiveUserPrivateGeneratedKeyValueStorage(
        boxName: 'user_private_switch',
        path: tempDir.path,
      );
      final encryptedKv = await openHiveEncryptedGeneratedKeyValueStorage(
        boxName: 'encrypted_switch',
        path: tempDir.path,
        encryptionKey: List<int>.filled(32, 6),
      );
      final session = GeneratedCacheSession(
        sharedStorage: MemoryGeneratedCacheStorage(),
        userPrivateKeyValue: userPrivateKv,
        encryptedKeyValue: encryptedKv,
      );
      session.signIn('a');
      await bindGeneratedUserCache(
        inner: JsonGeneratedCacheStorage(userPrivateKv),
        userId: 'a',
      ).writeEntity(
        CachedEntityRecord(
          entityType: 'WorkType',
          id: '1',
          json: const {'id': 1, 'name': 'a'},
          updatedAt: DateTime.utc(2026),
          cacheVersion: 1,
        ),
      );

      await session.switchUser('b');

      expect(userPrivateKv.box.isOpen, isFalse);
      expect(encryptedKv.box.isOpen, isFalse);
      expect(session.userId, 'b');

      expect(
        await bindGeneratedUserCache(
          inner: JsonGeneratedCacheStorage(userPrivateKv),
          userId: 'a',
        ).readEntity('WorkType', '1'),
        isNull,
      );
      expect(userPrivateKv.box.isOpen, isTrue);
    });

    test('rejects duplicate encryption configuration', () async {
      expect(
        () => openHiveGeneratedKeyValueStorage(
          boxName: 'invalid_cache',
          path: tempDir.path,
          encryptionCipher: HiveAesCipher(List<int>.filled(32, 1)),
          encryptionKey: List<int>.filled(32, 2),
        ),
        throwsArgumentError,
      );
    });
  });
}
