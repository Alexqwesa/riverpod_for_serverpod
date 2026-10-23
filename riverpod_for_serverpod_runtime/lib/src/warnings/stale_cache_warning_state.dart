import 'package:meta/meta.dart';

/// Opt-in UI state for cached rows served past TTL.
///
/// Distinct from `RefreshWarningState`, which counts failed refreshes and
/// queued mutations. A still-fresh stale-while-revalidate hit does not
/// update this state.
@immutable
class StaleCacheWarningState {
  const StaleCacheWarningState({
    this.staleObjectCount = 0,
    this.isSyncing = false,
  });

  /// Sum of expired index ids currently being served by opted-in queries.
  final int staleObjectCount;

  /// True while one of those queries still has a background refresh in flight.
  final bool isSyncing;

  bool get hasWarning => staleObjectCount > 0;

  /// `Syncing with server, N objects still stale` while a refresh is in
  /// flight. After a failed refresh the count remains and the syncing word
  /// is dropped.
  String get message {
    if (staleObjectCount <= 0) return '';
    if (isSyncing) {
      return 'Syncing with server, $staleObjectCount objects still stale';
    }
    return '$staleObjectCount objects still stale';
  }
}
