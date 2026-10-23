import 'package:riverpod/riverpod.dart';
import 'package:riverpod_for_serverpod_runtime/riverpod_for_serverpod_runtime.dart';
import 'package:test/test.dart';

void main() {
  late MemoryGeneratedKeyValueStorage sharedKv;
  late MemoryGeneratedKeyValueStorage userPrivateKv;
  late MemoryGeneratedKeyValueStorage encryptedKv;
  late GeneratedCacheSession session;

  CachedEntityRecord record(String name) {
    return CachedEntityRecord(
      entityType: 'Note',
      id: '1',
      json: {'id': 1, 'name': name},
      updatedAt: DateTime.utc(2026),
      cacheVersion: 1,
    );
  }

  Future<void> write(
    GeneratedCacheStorage storage,
    String name,
  ) {
    return storage.writeEntity(record(name));
  }

  setUp(() {
    sharedKv = MemoryGeneratedKeyValueStorage();
    userPrivateKv = MemoryGeneratedKeyValueStorage();
    encryptedKv = MemoryGeneratedKeyValueStorage();
    session = GeneratedCacheSession(
      sharedStorage: JsonGeneratedCacheStorage(sharedKv),
      userPrivateKeyValue: userPrivateKv,
      encryptedKeyValue: encryptedKv,
    );
  });

  test('signed out keeps shared catalog and empty per-user stores', () async {
    await write(session.sharedStorage, 'catalog');
    final container = ProviderContainer(overrides: session.overrides);
    addTearDown(container.dispose);

    final shared =
        await container.read(generatedSharedCacheStorageProvider.future);
    final userPrivate =
        await container.read(generatedUserPrivateCacheStorageProvider.future);
    final encrypted =
        await container.read(generatedEncryptedCacheStorageProvider.future);

    expect((await shared.readEntity('Note', '1'))!.json['name'], 'catalog');
    expect(await userPrivate.readEntity('Note', '1'), isNull);
    expect(await encrypted.readEntity('Note', '1'), isNull);
    expect(
      container.read(mutationRetryPersistenceStorageProvider),
      isNull,
    );
  });

  test('logout removes that user from both per-user KVs and keeps shared',
      () async {
    session.signIn('a');
    final signedIn = ProviderContainer(overrides: session.overrides);
    addTearDown(signedIn.dispose);

    final shared =
        await signedIn.read(generatedSharedCacheStorageProvider.future);
    final userPrivate =
        await signedIn.read(generatedUserPrivateCacheStorageProvider.future);
    final encrypted =
        await signedIn.read(generatedEncryptedCacheStorageProvider.future);

    await write(shared, 'catalog');
    await write(userPrivate, 'a-private');
    await write(encrypted, 'a-secret');

    final queue = InMemoryMutationRetryQueue(persistenceStorage: encryptedKv);
    queue.schedule(
      id: 'm1',
      idempotent: true,
      persistPayload: const MutationRetryPersistedPayload(
        opKey: 'Note.update',
        args: {'id': 1},
      ),
      run: () async {},
    );
    await Future<void>.delayed(Duration.zero);
    expect(
      await encryptedKv.read(mutationRetryPersistenceStateKey),
      isNotNull,
    );

    await session.signOut(retryQueue: queue);

    expect(session.isSignedIn, isFalse);
    expect(queue.pending, isEmpty);
    expect(await encryptedKv.read(mutationRetryPersistenceStateKey), isNull);
    expect(
      await JsonGeneratedCacheStorage(userPrivateKv).readEntity('Note', '1'),
      isNull,
    );
    expect(
      await JsonGeneratedCacheStorage(encryptedKv).readEntity('Note', '1'),
      isNull,
    );
    expect(
      await session.sharedStorage.readEntity('Note', '1'),
      isNotNull,
    );

    final signedOut = ProviderContainer(overrides: session.overrides);
    addTearDown(signedOut.dispose);
    final sharedAfter =
        await signedOut.read(generatedSharedCacheStorageProvider.future);
    final userPrivateAfter =
        await signedOut.read(generatedUserPrivateCacheStorageProvider.future);

    expect(
      (await sharedAfter.readEntity('Note', '1'))!.json['name'],
      'catalog',
    );
    expect(await userPrivateAfter.readEntity('Note', '1'), isNull);
  });

  test('logout closes stores that registered closeOnLogout', () async {
    final userPrivate = _LogoutKv();
    final encrypted = _LogoutKv();
    final closingSession = GeneratedCacheSession(
      sharedStorage:
          JsonGeneratedCacheStorage(MemoryGeneratedKeyValueStorage()),
      userPrivateKeyValue: userPrivate,
      encryptedKeyValue: encrypted,
    );
    closingSession.signIn('a');

    await closingSession.signOut();

    expect(userPrivate.closeCount, 1);
    expect(encrypted.closeCount, 1);
  });

  test('switchUser does not close stores registered for logout', () async {
    final userPrivate = _LogoutKv();
    final encrypted = _LogoutKv();
    final closingSession = GeneratedCacheSession(
      sharedStorage:
          JsonGeneratedCacheStorage(MemoryGeneratedKeyValueStorage()),
      userPrivateKeyValue: userPrivate,
      encryptedKeyValue: encrypted,
    );
    closingSession.signIn('a');

    await closingSession.switchUser('b');

    expect(userPrivate.closeCount, 0);
    expect(encrypted.closeCount, 0);
    expect(closingSession.userId, 'b');
  });

  test('user switch does not show the previous user cached lists', () async {
    session.signIn('a');
    var container = ProviderContainer(overrides: session.overrides);
    addTearDown(() => container.dispose);

    await write(
      await container.read(generatedUserPrivateCacheStorageProvider.future),
      'a-only',
    );
    await write(session.sharedStorage, 'catalog');

    await session.switchUser('b');
    container.dispose();
    container = ProviderContainer(overrides: session.overrides);

    final userPrivate =
        await container.read(generatedUserPrivateCacheStorageProvider.future);
    final encrypted =
        await container.read(generatedEncryptedCacheStorageProvider.future);
    final shared =
        await container.read(generatedSharedCacheStorageProvider.future);

    expect(await userPrivate.readEntity('Note', '1'), isNull);
    expect(await encrypted.readEntity('Note', '1'), isNull);
    expect((await shared.readEntity('Note', '1'))!.json['name'], 'catalog');

    await write(userPrivate, 'b-only');
    expect(
      (await userPrivate.readEntity('Note', '1'))!.json['name'],
      'b-only',
    );
  });

  test('signIn rejects an empty user id', () {
    expect(() => session.signIn('  '), throwsArgumentError);
    expect(session.isSignedIn, isFalse);
  });
}

class _LogoutKv extends MemoryGeneratedKeyValueStorage
    implements GeneratedCacheLogoutCloseable {
  var closeCount = 0;

  @override
  bool get closeOnLogout => true;

  @override
  Future<void> close() async {
    closeCount++;
  }
}
