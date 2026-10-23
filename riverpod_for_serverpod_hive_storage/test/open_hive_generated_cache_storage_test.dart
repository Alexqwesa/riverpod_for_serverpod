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
