import 'package:riverpod/riverpod.dart';

import 'refresh_warning_state.dart';

class _RefreshFailure {
  const _RefreshFailure({
    required this.count,
    required this.message,
    required this.at,
  });

  final int count;
  final String? message;
  final DateTime at;
}

/// Counts failed refreshes and queued mutations so the UI can show a single
/// sync warning banner or retry affordance.
///
/// Refresh failures are stored **per [sourceKey]**. Generated cached-query
/// success paths call [clearRefreshFailure] for that query only.
/// [clearRefreshFailures] still zeros every refresh source; it is not used
/// by generated per-query success.
class RefreshWarningNotifier extends Notifier<RefreshWarningState> {
  final Map<String, _RefreshFailure> _failures = {};

  @override
  RefreshWarningState build() {
    _failures.clear();
    return const RefreshWarningState();
  }

  void recordFailure({required String sourceKey, Object? error}) {
    final prev = _failures[sourceKey];
    _failures[sourceKey] = _RefreshFailure(
      count: (prev?.count ?? 0) + 1,
      message: error?.toString(),
      at: DateTime.now(),
    );
    _emit();
  }

  void recordQueuedMutation({
    required String mutationId,
    required int queuedMutationCount,
    Object? error,
    DateTime? nextRetryAt,
  }) {
    final prev = state;
    state = RefreshWarningState(
      failedRefreshCount: prev.failedRefreshCount,
      queuedMutationCount: queuedMutationCount,
      lastSourceKey: prev.lastSourceKey,
      lastMessage: error?.toString() ?? prev.lastMessage,
      lastFailureAt: DateTime.now(),
      lastMutationId: mutationId,
      nextRetryAt: nextRetryAt,
    );
  }

  void setQueuedMutationCount(
    int queuedMutationCount, {
    DateTime? nextRetryAt,
  }) {
    final prev = state;
    state = RefreshWarningState(
      failedRefreshCount: prev.failedRefreshCount,
      queuedMutationCount: queuedMutationCount,
      lastSourceKey: prev.lastSourceKey,
      lastMessage: prev.lastMessage,
      lastFailureAt: prev.lastFailureAt,
      lastMutationId: queuedMutationCount == 0 ? null : prev.lastMutationId,
      nextRetryAt: queuedMutationCount == 0 ? null : nextRetryAt,
    );
  }

  /// Clears one cached-query source. Generated success paths use this.
  void clearRefreshFailure(String sourceKey) {
    if (_failures.remove(sourceKey) == null) return;
    _emit();
  }

  /// Clears every refresh failure. Does not touch queued mutations.
  void clearRefreshFailures() {
    if (_failures.isEmpty &&
        state.lastSourceKey == null &&
        state.failedRefreshCount == 0) {
      return;
    }
    _failures.clear();
    _emit();
  }

  void clear() {
    _failures.clear();
    state = const RefreshWarningState();
  }

  void _emit() {
    final prev = state;
    var total = 0;
    String? lastKey;
    String? lastMessage;
    DateTime? lastAt;
    for (final entry in _failures.entries) {
      total += entry.value.count;
      if (lastAt == null || entry.value.at.isAfter(lastAt)) {
        lastAt = entry.value.at;
        lastKey = entry.key;
        lastMessage = entry.value.message;
      }
    }
    state = RefreshWarningState(
      failedRefreshCount: total,
      queuedMutationCount: prev.queuedMutationCount,
      lastSourceKey: lastKey,
      lastMessage: lastMessage,
      lastFailureAt: lastAt,
      lastMutationId: prev.lastMutationId,
      nextRetryAt: prev.nextRetryAt,
    );
  }
}

/// Shared notifier counting failed [@CachedQuery] refreshes.
final refreshWarningProvider =
    NotifierProvider<RefreshWarningNotifier, RefreshWarningState>(
  RefreshWarningNotifier.new,
);
