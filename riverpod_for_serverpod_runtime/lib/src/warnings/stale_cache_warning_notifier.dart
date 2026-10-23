import 'package:riverpod/riverpod.dart';

import 'stale_cache_warning_state.dart';

/// Aggregates opted-in stale cache serves.
///
/// [recordStaleServing] marks [sourceKey] as refreshing with [count] expired
/// ids. [clearStaleServing] drops that source after a successful refresh.
/// [finishStaleRefresh] ends the in-flight flag and keeps the count when the
/// refresh fails.
class StaleCacheWarningNotifier extends Notifier<StaleCacheWarningState> {
  final Map<String, int> _counts = {};
  final Set<String> _syncing = {};

  @override
  StaleCacheWarningState build() {
    _counts.clear();
    _syncing.clear();
    return const StaleCacheWarningState();
  }

  void recordStaleServing({
    required String sourceKey,
    required int count,
  }) {
    if (count <= 0) {
      _counts.remove(sourceKey);
      _syncing.remove(sourceKey);
      _emit();
      return;
    }
    _counts[sourceKey] = count;
    _syncing.add(sourceKey);
    _emit();
  }

  void clearStaleServing(String sourceKey) {
    _counts.remove(sourceKey);
    _syncing.remove(sourceKey);
    _emit();
  }

  void finishStaleRefresh(String sourceKey) {
    _syncing.remove(sourceKey);
    _emit();
  }

  void _emit() {
    var total = 0;
    for (final count in _counts.values) {
      total += count;
    }
    state = StaleCacheWarningState(
      staleObjectCount: total,
      isSyncing: _syncing.isNotEmpty,
    );
  }
}

/// Opt-in stale-serve warning. Generated queries touch this only when
/// `@CachedQuery(reportStale: true)`.
final staleCacheWarningProvider =
    NotifierProvider<StaleCacheWarningNotifier, StaleCacheWarningState>(
  StaleCacheWarningNotifier.new,
);
