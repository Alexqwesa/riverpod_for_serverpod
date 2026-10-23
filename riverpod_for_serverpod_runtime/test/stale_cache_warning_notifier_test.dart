import 'package:riverpod/riverpod.dart';
import 'package:riverpod_for_serverpod_runtime/riverpod_for_serverpod_runtime.dart';
import 'package:test/test.dart';

void main() {
  group('staleCacheWarningProvider', () {
    late ProviderContainer container;
    late StaleCacheWarningNotifier notifier;

    setUp(() {
      container = ProviderContainer();
      notifier = container.read(staleCacheWarningProvider.notifier);
    });

    tearDown(() => container.dispose());

    test('zero does not raise a warning', () {
      notifier.recordStaleServing(sourceKey: 'list', count: 0);

      final state = container.read(staleCacheWarningProvider);
      expect(state.staleObjectCount, 0);
      expect(state.isSyncing, isFalse);
      expect(state.hasWarning, isFalse);
      expect(state.message, isEmpty);
    });

    test('ten stale rows then a completed refresh', () {
      notifier.recordStaleServing(sourceKey: 'list', count: 10);

      var state = container.read(staleCacheWarningProvider);
      expect(state.staleObjectCount, 10);
      expect(state.isSyncing, isTrue);
      expect(
        state.message,
        'Syncing with server, 10 objects still stale',
      );

      notifier.clearStaleServing('list');

      state = container.read(staleCacheWarningProvider);
      expect(state.staleObjectCount, 0);
      expect(state.isSyncing, isFalse);
      expect(state.hasWarning, isFalse);
    });

    test('a failed refresh keeps the count and stops syncing', () {
      notifier.recordStaleServing(sourceKey: 'list', count: 10);
      notifier.finishStaleRefresh('list');

      final state = container.read(staleCacheWarningProvider);
      expect(state.staleObjectCount, 10);
      expect(state.isSyncing, isFalse);
      expect(state.message, '10 objects still stale');
    });

    test('sources add their counts and clear independently', () {
      notifier.recordStaleServing(sourceKey: 'a', count: 4);
      notifier.recordStaleServing(sourceKey: 'b', count: 6);

      expect(container.read(staleCacheWarningProvider).staleObjectCount, 10);

      notifier.clearStaleServing('a');

      final state = container.read(staleCacheWarningProvider);
      expect(state.staleObjectCount, 6);
      expect(state.isSyncing, isTrue);
    });
  });
}
