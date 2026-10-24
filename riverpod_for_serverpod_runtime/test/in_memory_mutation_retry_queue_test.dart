import 'package:riverpod/riverpod.dart';
import 'package:riverpod_for_serverpod_runtime/riverpod_for_serverpod_runtime.dart';
import 'package:test/test.dart';

Ref _hydrationRef() {
  late Ref ref;
  final container = ProviderContainer();
  addTearDown(container.dispose);
  container.listen(
    Provider<void>((r) {
      ref = r;
    }),
    (_, __) {},
    fireImmediately: true,
  );
  return ref;
}

void main() {
  group('InMemoryMutationRetryQueue', () {
    tearDown(MutationRetryReplayRegistry.reset);

    test('schedule and retryNow removes entry on success', () async {
      var runs = 0;
      final queue = InMemoryMutationRetryQueue();

      final snapshot = queue.schedule(
        id: 'm1',
        idempotent: true,
        run: () async {
          runs++;
        },
      );

      expect(snapshot.id, 'm1');
      expect(snapshot.nextRetryAt, isNotNull);
      expect(queue.length, 1);

      final r = await queue.retryNow('m1');

      expect(r, MutationRetryAttemptResult.success);
      expect(runs, 1);
      expect(queue.isEmpty, isTrue);
    });

    test('retryNow keeps entry and bumps attempts on failure', () async {
      final queue = InMemoryMutationRetryQueue();
      var runs = 0;

      queue.schedule(
        id: 'm1',
        idempotent: false,
        run: () async {
          runs++;
          throw StateError('network');
        },
      );

      final r = await queue.retryNow('m1',
          failureBackoff: const Duration(minutes: 1));

      expect(r, MutationRetryAttemptResult.failed);
      expect(runs, 1);
      expect(queue.length, 1);

      final snap = queue.pending.single;
      expect(snap.attemptCount, 1);
      expect(snap.lastError, isA<StateError>());
    });

    test('retryNow returns notFound for unknown id', () async {
      final queue = InMemoryMutationRetryQueue();
      expect(
        await queue.retryNow('missing'),
        MutationRetryAttemptResult.notFound,
      );
    });

    test('retryAllReady runs only due entries', () async {
      var time = DateTime.utc(2026, 5, 8, 12);
      final queue = InMemoryMutationRetryQueue(now: () => time);

      var aRuns = 0;
      var bRuns = 0;

      queue.schedule(
        id: 'due',
        idempotent: true,
        run: () async {
          aRuns++;
        },
        initialDelay: Duration.zero,
      );

      queue.schedule(
        id: 'later',
        idempotent: true,
        run: () async {
          bRuns++;
        },
        initialDelay: const Duration(hours: 1),
      );

      final successes = await queue.retryAllReady(at: time);

      expect(successes, 1);
      expect(aRuns, 1);
      expect(bRuns, 0);
      expect(queue.length, 1);
      expect(queue.pending.single.id, 'later');
    });

    test('cancel removes without running', () async {
      var runs = 0;
      final queue = InMemoryMutationRetryQueue();
      queue.schedule(
        id: 'm1',
        idempotent: true,
        run: () async {
          runs++;
        },
      );

      expect(queue.cancel('m1'), isTrue);
      expect(queue.cancel('m1'), isFalse);
      expect(runs, 0);
      expect(queue.isEmpty, isTrue);
    });

    test('non-idempotent entries can still be queued in memory', () async {
      final queue = InMemoryMutationRetryQueue();
      queue.schedule(
        id: 'risky',
        idempotent: false,
        run: () async {},
      );

      expect(queue.pending.single.idempotent, isFalse);
    });

    test('persistPayload requires idempotent', () {
      final queue = InMemoryMutationRetryQueue();
      expect(
        () => queue.schedule(
          id: 'x',
          idempotent: false,
          persistPayload: const MutationRetryPersistedPayload(
            opKey: 'A.b',
            args: {},
          ),
          run: () async {},
        ),
        throwsArgumentError,
      );
    });

    test('persists idempotent entries and hydrates replay runners', () async {
      MutationRetryReplayRegistry.register('E.m', (ref, args) async {
        expect(args['x'], 1);
      });

      final kv = MemoryGeneratedKeyValueStorage();
      final q1 = InMemoryMutationRetryQueue(
        persistenceStorage: kv,
        onChanged: (_) {},
      );

      q1.schedule(
        id: 'a',
        idempotent: true,
        label: 'm',
        persistPayload: const MutationRetryPersistedPayload(
          opKey: 'E.m',
          args: {'x': 1},
        ),
        run: () async {},
      );

      await q1.flush();

      expect(await kv.read(mutationRetryPersistenceStateKey), isNotNull);

      final q2 = InMemoryMutationRetryQueue(
        persistenceStorage: kv,
        onChanged: (_) {},
      );
      await q2.hydrateFromPersistence(_hydrationRef());

      expect(q2.length, 1);
      await q2.retryNow('a');
      expect(q2.isEmpty, isTrue);

      await q2.flush();
      expect(await kv.read(mutationRetryPersistenceStateKey), isNull);
    });

    test('serialized flushes keep the last schedule/cancel write', () async {
      final kv = MemoryGeneratedKeyValueStorage();
      final writes = <String?>[];
      final wrapped = _RecordingKeyValueStorage(kv, writes);
      final queue = InMemoryMutationRetryQueue(persistenceStorage: wrapped);

      queue.schedule(
        id: 'a',
        idempotent: true,
        persistPayload: const MutationRetryPersistedPayload(
          opKey: 'E.m',
          args: {},
        ),
        run: () async {},
      );
      queue.cancel('a');
      await queue.flush();

      expect(writes.last, isNull);
      expect(await kv.read(mutationRetryPersistenceStateKey), isNull);
    });

    test('hydrate keeps unreplayable entries on disk and surfaces them',
        () async {
      final seen = <String>[];
      final kv = MemoryGeneratedKeyValueStorage();
      final q1 = InMemoryMutationRetryQueue(persistenceStorage: kv);
      q1.schedule(
        id: 'ghost',
        idempotent: true,
        persistPayload: const MutationRetryPersistedPayload(
          opKey: 'missing.op',
          args: {'x': 1},
        ),
        run: () async {},
      );
      await q1.flush();

      final q2 = InMemoryMutationRetryQueue(
        persistenceStorage: kv,
        onUnreplayable: (entry) => seen.add(entry.id),
      );
      await q2.hydrateFromPersistence(_hydrationRef());

      expect(q2.length, 0);
      expect(q2.unreplayable.single.id, 'ghost');
      expect(seen, ['ghost']);

      await q2.flush();
      expect(await kv.read(mutationRetryPersistenceStateKey), isNotNull);

      q2.discardUnreplayable();
      await q2.flush();
      expect(q2.unreplayable, isEmpty);
      expect(await kv.read(mutationRetryPersistenceStateKey), isNull);
    });

    test('replay failure after restart keeps queue ownership and backoff',
        () async {
      late InMemoryMutationRetryQueue q2;
      var replayRuns = 0;
      MutationRetryReplayRegistry.register('project:E.m', (ref, args) async {
        replayRuns++;
        q2.schedule(
          id: 'project:E.m.1',
          idempotent: true,
          persistPayload: MutationRetryPersistedPayload(
            opKey: 'project:E.m',
            args: args,
          ),
          run: () async {
            throw StateError('should not replace the in-flight runner');
          },
        );
        throw StateError('offline');
      });

      final kv = MemoryGeneratedKeyValueStorage();
      final q1 = InMemoryMutationRetryQueue(persistenceStorage: kv);
      q1.schedule(
        id: 'project:E.m.1',
        idempotent: true,
        persistPayload: const MutationRetryPersistedPayload(
          opKey: 'project:E.m',
          args: {'id': 1},
        ),
        run: () async {},
      );
      await q1.flush();

      q2 = InMemoryMutationRetryQueue(persistenceStorage: kv);
      await q2.hydrateFromPersistence(_hydrationRef());

      final result = await q2.retryNow(
        'project:E.m.1',
        failureBackoff: const Duration(seconds: 45),
      );

      expect(result, MutationRetryAttemptResult.failed);
      expect(replayRuns, 1);
      expect(q2.length, 1);
      final snap = q2.pending.single;
      expect(snap.id, 'project:E.m.1');
      expect(snap.attemptCount, 1);
      expect(snap.lastError, isA<StateError>());
      expect(snap.nextRetryAt, isNotNull);
    });

    test('onChanged receives pending snapshots after queue changes', () async {
      final changes = <List<String>>[];
      final queue = InMemoryMutationRetryQueue(
        onChanged: (pending) {
          changes.add([for (final snapshot in pending) snapshot.id]);
        },
      );

      queue.schedule(id: 'm1', idempotent: true, run: () async {});
      queue.schedule(id: 'm2', idempotent: true, run: () async {});
      queue.cancel('m1');
      await queue.retryNow('m2');

      expect(changes, [
        ['m1'],
        ['m1', 'm2'],
        ['m2'],
        <String>[],
      ]);
    });
  });
}

class _RecordingKeyValueStorage implements GeneratedKeyValueStorage {
  _RecordingKeyValueStorage(this._inner, this.writes);

  final GeneratedKeyValueStorage _inner;
  final List<String?> writes;

  @override
  Future<String?> read(String key) => _inner.read(key);

  @override
  Future<void> write(String key, String value) async {
    writes.add(value);
    await _inner.write(key, value);
  }

  @override
  Future<void> delete(String key) async {
    writes.add(null);
    await _inner.delete(key);
  }

  @override
  Future<List<String>> keysWithPrefix(String prefix) =>
      _inner.keysWithPrefix(prefix);
}
