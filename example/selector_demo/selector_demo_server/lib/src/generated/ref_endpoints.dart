// GENERATED - DO NOT MODIFY
// @dart=3.0

import 'dart:async';
import 'dart:convert';
import 'package:riverpod/riverpod.dart';
import 'package:riverpod_for_serverpod_runtime/riverpod_for_serverpod_runtime.dart';
import 'package:selector_demo_client/src/protocol/protocol.dart';
import 'package:serverpod_auth_client/serverpod_auth_client.dart';
import 'package:riverpod/experimental/mutation.dart' show MutationTarget;

const generatedEndpointManifest = EndpointManifest(
  endpoints: [
    EndpointInfo(
      name: "SelectorEndpoint",
      methods: [
        MethodInfo(
          name: "listParents",
          returnType: "Future<List<ParentSummary>>",
          positionalParams: [],
          namedParams: [],
          cachedQuery: CachedQueryInfo(
            entity: "ParentSummary",
            idField: "id",
            maxItems: null,
            ttl: Duration(minutes: 3),
            dataKind: CacheDataKind.shared,
            byIdMethod: null,
            mergePolicy: CacheMergePolicy.replaceEntity,
            cacheVersion: 1,
            backgroundRefresh: true,
            reportStale: false,
          ),
          mutationCommand: null,
          validateStrings: [],
          validateNumbers: [],
          validateLists: [],
        ),
        MethodInfo(
          name: "listChildren",
          returnType: "Future<List<ChildRow>>",
          positionalParams: [
            ParamInfo(
              name: "parentId",
              type: "String",
              defaultValue: null,
            ),
          ],
          namedParams: [],
          cachedQuery: CachedQueryInfo(
            entity: "ChildRow",
            idField: "id",
            maxItems: null,
            ttl: Duration(minutes: 3),
            dataKind: CacheDataKind.shared,
            byIdMethod: null,
            mergePolicy: CacheMergePolicy.replaceEntity,
            cacheVersion: 1,
            backgroundRefresh: true,
            reportStale: false,
          ),
          mutationCommand: null,
          validateStrings: [],
          validateNumbers: [],
          validateLists: [],
        ),
        MethodInfo(
          name: "getSelection",
          returnType: "Future<SelectionSnapshot>",
          positionalParams: [
            ParamInfo(
              name: "parentId",
              type: "String",
              defaultValue: null,
            ),
          ],
          namedParams: [],
          cachedQuery: CachedQueryInfo(
            entity: "SelectionSnapshot",
            idField: "parentId",
            maxItems: null,
            ttl: Duration(minutes: 3),
            dataKind: CacheDataKind.shared,
            byIdMethod: null,
            mergePolicy: CacheMergePolicy.replaceEntity,
            cacheVersion: 1,
            backgroundRefresh: true,
            reportStale: false,
          ),
          mutationCommand: null,
          validateStrings: [],
          validateNumbers: [],
          validateLists: [],
        ),
        MethodInfo(
          name: "saveSelection",
          returnType: "Future<void>",
          positionalParams: [
            ParamInfo(
              name: "parentId",
              type: "String",
              defaultValue: null,
            ),
            ParamInfo(
              name: "selectedChildIds",
              type: "List<String>",
              defaultValue: null,
            ),
          ],
          namedParams: [],
          cachedQuery: null,
          mutationCommand: MutationCommandInfo(
            affects: "SelectionSnapshot",
            idArg: "parentId",
            idField: "parentId",
            byIdMethod: null,
            invalidate: [
              InvalidateInfo(
                endpoint: "SelectorEndpoint",
                provider: "listChildren",
                argFrom: "parentId",
                family: true,
                kind: InvalidateKind.provider,
              ),
              InvalidateInfo(
                endpoint: "SelectorEndpoint",
                provider: "getSelection",
                argFrom: "parentId",
                family: true,
                kind: InvalidateKind.provider,
              ),
            ],
            optimistic: OptimisticPolicy.none,
            retry: RetryPolicy.connectionOnly,
            refetch: RefetchPolicy.none,
            idempotent: true,
            idempotencyKeyArg: null,
            closeDialog: DialogPolicy.onSuccessOnly,
          ),
          validateStrings: [],
          validateNumbers: [],
          validateLists: [],
        ),
      ],
    ),
  ],
);
final clientProvider = Provider<Client>((ref) {
  const serverUrlFromEnv = String.fromEnvironment('SERVER_URL');
  final serverUrl =
      serverUrlFromEnv.isEmpty ? 'http://localhost:8080/' : serverUrlFromEnv;
  return Client(serverUrl);
});

class Counter extends Notifier<int> {
  @override
  int build() => 0;

  void updateAll() => state++;
}

final refUpdateAllGeneratedProviders = NotifierProvider<Counter, int>(
  Counter.new,
);

Duration? _noProviderRetry(int retryCount, Object error) => null;

extension RefCacheForExtension on Ref {
  void cacheFor(Duration duration) {
    if (!mounted) return;
    final link = keepAlive();
    final timer = Timer(duration, link.close);

    onDispose(timer.cancel);
  }
}

final class _RefSelectorEndpoint_ListParentsCachedReadNotifier
    extends AsyncNotifier<List<ParentSummary>> {
  Future<List<ParentSummary>> _fetchAndUpdate() async {
    final storage = await ref.read(generatedSharedCacheStorageProvider.future);
    final cache = GeneratedEntityCache<ParentSummary>(
      storage: storage,
      entityType: r'ParentSummary',
      cacheVersion: 1,
      idOf: (e) => e.id,
      toJson: (e) => Map<String, Object?>.from(e.toJson()),
      fromJson: ParentSummary.fromJson,
      maxItems: null,
    );
    final indexKey = r'RefSelectorEndpoint.listParents';

    final result = await ref.watch(clientProvider).selector.listParents();
    await cache.putList(indexKey, result, ttl: Duration(minutes: 3));
    ref.cacheFor(const Duration(minutes: 3));
    ref
        .read(refreshWarningProvider.notifier)
        .clearRefreshFailure(r'RefSelectorEndpoint.listParents');
    return result;
  }

  Future<void> _refreshInBackground() async {
    try {
      final fresh = await _fetchAndUpdate();
      if (ref.mounted) {
        state = AsyncData(fresh);
      }
    } catch (e, st) {
      ref.read(refreshWarningProvider.notifier).recordFailure(
            sourceKey: r'RefSelectorEndpoint.listParents',
            error: e,
          );
    }
  }

  @override
  Future<List<ParentSummary>> build() async {
    ref
      ..watch(refUpdateAllGeneratedProviders)
      ..watch(RefSelectorEndpoint.refUpdateAll);

    final storage = await ref.watch(generatedSharedCacheStorageProvider.future);
    final cache = GeneratedEntityCache<ParentSummary>(
      storage: storage,
      entityType: r'ParentSummary',
      cacheVersion: 1,
      idOf: (e) => e.id,
      toJson: (e) => Map<String, Object?>.from(e.toJson()),
      fromJson: ParentSummary.fromJson,
      maxItems: null,
    );
    final indexKey = r'RefSelectorEndpoint.listParents';

    final cachedList = await cache.readList(indexKey);
    if (cachedList != null) {
      ref.cacheFor(const Duration(minutes: 3));
      Future.microtask(() => _refreshInBackground());
      return cachedList;
    }
    try {
      return await _fetchAndUpdate();
    } catch (e, st) {
      ref.read(refreshWarningProvider.notifier).recordFailure(
            sourceKey: r'RefSelectorEndpoint.listParents',
            error: e,
          );
      rethrow;
    }
  }
}

final class _RefSelectorEndpoint_ListChildrenCachedReadNotifier
    extends AsyncNotifier<List<ChildRow>> {
  final String parentId;

  _RefSelectorEndpoint_ListChildrenCachedReadNotifier(this.parentId);

  Future<List<ChildRow>> _fetchAndUpdate() async {
    final storage = await ref.read(generatedSharedCacheStorageProvider.future);
    final cache = GeneratedEntityCache<ChildRow>(
      storage: storage,
      entityType: r'ChildRow',
      cacheVersion: 1,
      idOf: (e) => e.id,
      toJson: (e) => Map<String, Object?>.from(e.toJson()),
      fromJson: ChildRow.fromJson,
      maxItems: null,
    );
    final indexKey =
        r'RefSelectorEndpoint.listChildren' + ':' + jsonEncode([parentId]);

    final result =
        await ref.watch(clientProvider).selector.listChildren(parentId);
    await cache.putList(indexKey, result, ttl: Duration(minutes: 3));
    ref.cacheFor(const Duration(minutes: 3));
    ref.read(refreshWarningProvider.notifier).clearRefreshFailure(
        r'RefSelectorEndpoint.listChildren' + ':' + jsonEncode([parentId]));
    return result;
  }

  Future<void> _refreshInBackground() async {
    try {
      final fresh = await _fetchAndUpdate();
      if (ref.mounted) {
        state = AsyncData(fresh);
      }
    } catch (e, st) {
      ref.read(refreshWarningProvider.notifier).recordFailure(
            sourceKey: r'RefSelectorEndpoint.listChildren' +
                ':' +
                jsonEncode([parentId]),
            error: e,
          );
    }
  }

  @override
  Future<List<ChildRow>> build() async {
    ref
      ..watch(refUpdateAllGeneratedProviders)
      ..watch(RefSelectorEndpoint.refUpdateAll);

    final storage = await ref.watch(generatedSharedCacheStorageProvider.future);
    final cache = GeneratedEntityCache<ChildRow>(
      storage: storage,
      entityType: r'ChildRow',
      cacheVersion: 1,
      idOf: (e) => e.id,
      toJson: (e) => Map<String, Object?>.from(e.toJson()),
      fromJson: ChildRow.fromJson,
      maxItems: null,
    );
    final indexKey =
        r'RefSelectorEndpoint.listChildren' + ':' + jsonEncode([parentId]);

    final cachedList = await cache.readList(indexKey);
    if (cachedList != null) {
      ref.cacheFor(const Duration(minutes: 3));
      Future.microtask(() => _refreshInBackground());
      return cachedList;
    }
    try {
      return await _fetchAndUpdate();
    } catch (e, st) {
      ref.read(refreshWarningProvider.notifier).recordFailure(
            sourceKey: r'RefSelectorEndpoint.listChildren' +
                ':' +
                jsonEncode([parentId]),
            error: e,
          );
      rethrow;
    }
  }
}

final class _RefSelectorEndpoint_GetSelectionCachedReadNotifier
    extends AsyncNotifier<SelectionSnapshot> {
  final String parentId;

  _RefSelectorEndpoint_GetSelectionCachedReadNotifier(this.parentId);

  Future<SelectionSnapshot> _fetchAndUpdate() async {
    final storage = await ref.read(generatedSharedCacheStorageProvider.future);
    final cache = GeneratedEntityCache<SelectionSnapshot>(
      storage: storage,
      entityType: r'SelectionSnapshot',
      cacheVersion: 1,
      idOf: (e) => e.parentId,
      toJson: (e) => Map<String, Object?>.from(e.toJson()),
      fromJson: SelectionSnapshot.fromJson,
      maxItems: null,
    );
    final indexKey =
        r'RefSelectorEndpoint.getSelection' + ':' + jsonEncode([parentId]);

    final result =
        await ref.watch(clientProvider).selector.getSelection(parentId);
    await cache.putList(indexKey, [result], ttl: Duration(minutes: 3));
    ref.cacheFor(const Duration(minutes: 3));
    ref.read(refreshWarningProvider.notifier).clearRefreshFailure(
        r'RefSelectorEndpoint.getSelection' + ':' + jsonEncode([parentId]));
    return result;
  }

  Future<void> _refreshInBackground() async {
    try {
      final fresh = await _fetchAndUpdate();
      if (ref.mounted) {
        state = AsyncData(fresh);
      }
    } catch (e, st) {
      ref.read(refreshWarningProvider.notifier).recordFailure(
            sourceKey: r'RefSelectorEndpoint.getSelection' +
                ':' +
                jsonEncode([parentId]),
            error: e,
          );
    }
  }

  @override
  Future<SelectionSnapshot> build() async {
    ref
      ..watch(refUpdateAllGeneratedProviders)
      ..watch(RefSelectorEndpoint.refUpdateAll);

    final storage = await ref.watch(generatedSharedCacheStorageProvider.future);
    final cache = GeneratedEntityCache<SelectionSnapshot>(
      storage: storage,
      entityType: r'SelectionSnapshot',
      cacheVersion: 1,
      idOf: (e) => e.parentId,
      toJson: (e) => Map<String, Object?>.from(e.toJson()),
      fromJson: SelectionSnapshot.fromJson,
      maxItems: null,
    );
    final indexKey =
        r'RefSelectorEndpoint.getSelection' + ':' + jsonEncode([parentId]);

    final cachedList = await cache.readList(indexKey);
    if (cachedList != null && cachedList.isNotEmpty) {
      ref.cacheFor(const Duration(minutes: 3));
      Future.microtask(() => _refreshInBackground());
      return cachedList.first;
    }
    try {
      return await _fetchAndUpdate();
    } catch (e, st) {
      ref.read(refreshWarningProvider.notifier).recordFailure(
            sourceKey: r'RefSelectorEndpoint.getSelection' +
                ':' +
                jsonEncode([parentId]),
            error: e,
          );
      rethrow;
    }
  }
}

abstract class RefSelectorEndpoint {
  const RefSelectorEndpoint();

  static final NotifierProvider<Counter, int> refUpdateAll =
      NotifierProvider<Counter, int>(Counter.new);

  static final listParents = AsyncNotifierProvider.autoDispose<
      _RefSelectorEndpoint_ListParentsCachedReadNotifier, List<ParentSummary>>(
    _RefSelectorEndpoint_ListParentsCachedReadNotifier.new,
    retry: _noProviderRetry,
  );

  static final listChildren = AsyncNotifierProvider.family.autoDispose<
      _RefSelectorEndpoint_ListChildrenCachedReadNotifier,
      List<ChildRow>,
      String>(
    _RefSelectorEndpoint_ListChildrenCachedReadNotifier.new,
    retry: _noProviderRetry,
  );

  static final listChildren0 =
      FutureProvider.autoDispose.family<List<ChildRow>, String>(
    (ref, arg) {
      final parentId = arg;
      return ref.watch(RefSelectorEndpoint.listChildren(parentId).future);
    },
    retry: _noProviderRetry,
  );

  static final getSelection = AsyncNotifierProvider.family.autoDispose<
      _RefSelectorEndpoint_GetSelectionCachedReadNotifier,
      SelectionSnapshot,
      String>(
    _RefSelectorEndpoint_GetSelectionCachedReadNotifier.new,
    retry: _noProviderRetry,
  );

  static final getSelection0 =
      FutureProvider.autoDispose.family<SelectionSnapshot, String>(
    (ref, arg) {
      final parentId = arg;
      return ref.watch(RefSelectorEndpoint.getSelection(parentId).future);
    },
    retry: _noProviderRetry,
  );

  static void updateAll(MutationTarget target) {
    target.container.read(refUpdateAll.notifier).updateAll();
  }

  static void listParentsInvalidate(MutationTarget target) {
    target.container.invalidate(listParents);
  }

  static void listParentsInvalidateAll(MutationTarget target) {
    target.container.invalidate(listParents);
  }

  static void listChildrenInvalidate(
    MutationTarget target,
    String args,
  ) {
    target.container.invalidate(listChildren(args));
  }

  static void listChildrenInvalidateAll(MutationTarget target) {
    target.container.invalidate(listChildren);
  }

  static String listChildren0ToListChildrenArgs(String args) {
    final parentId = args;
    return parentId;
  }

  static void listChildren0Invalidate(
    MutationTarget target,
    String args,
  ) {
    target.container
        .invalidate(listChildren(listChildren0ToListChildrenArgs(args)));
  }

  static void getSelectionInvalidate(
    MutationTarget target,
    String args,
  ) {
    target.container.invalidate(getSelection(args));
  }

  static void getSelectionInvalidateAll(MutationTarget target) {
    target.container.invalidate(getSelection);
  }

  static String getSelection0ToGetSelectionArgs(String args) {
    final parentId = args;
    return parentId;
  }

  static void getSelection0Invalidate(
    MutationTarget target,
    String args,
  ) {
    target.container
        .invalidate(getSelection(getSelection0ToGetSelectionArgs(args)));
  }

  static void invalidateAfterListParents(MutationTarget target) {
    RefSelectorEndpoint.updateAll(target);
  }

  static void invalidateAfterListChildren(MutationTarget target) {
    RefSelectorEndpoint.updateAll(target);
  }

  static void invalidateAfterGetSelection(MutationTarget target) {
    RefSelectorEndpoint.updateAll(target);
  }

  static void invalidateAfterSaveSelection(
    MutationTarget target,
    String parentId,
  ) {
    RefSelectorEndpoint.updateAll(target);
    RefSelectorEndpoint.listChildrenInvalidate(target, parentId);
    RefSelectorEndpoint.getSelectionInvalidate(target, parentId);
  }
}

abstract final class RefSelectorEndpointCommands {
  static const DialogPolicy dialogPolicyAfterSaveSelection =
      DialogPolicy.onSuccessOnly;

  static Future<void> saveSelection(MutationTarget target, String parentId,
      List<String> selectedChildIds) async {
    final container = target.container;
    try {
      await container
          .read(clientProvider)
          .selector
          .saveSelection(parentId, selectedChildIds);
      RefSelectorEndpoint.invalidateAfterSaveSelection(container, parentId);
    } catch (e, st) {
      final __enqueue = mutationFailureShouldEnqueue(
        error: e,
        idempotent: true,
        retryEnabled: true,
      );
      if (__enqueue) {
        final retrySnapshot =
            container.read(mutationRetryQueueProvider).schedule(
                  id: 'project:SelectorEndpoint.saveSelection.$parentId',
                  idempotent: true,
                  label: r'saveSelection',
                  persistPayload: MutationRetryPersistedPayload(
                    opKey: r'project:SelectorEndpoint.saveSelection',
                    args: encodeMutationRetryArgs({
                      r'parentId': parentId,
                      r'selectedChildIds': selectedChildIds
                    }),
                  ),
                  run: () async {
                    await container
                        .read(clientProvider)
                        .selector
                        .saveSelection(parentId, selectedChildIds);
                    RefSelectorEndpoint.invalidateAfterSaveSelection(
                        container, parentId);
                  },
                );
        container.read(refreshWarningProvider.notifier).recordQueuedMutation(
              mutationId: retrySnapshot.id,
              queuedMutationCount:
                  container.read(mutationRetryQueueProvider).length,
              error: e,
              nextRetryAt: retrySnapshot.nextRetryAt,
            );
      }
      rethrow;
    }
  }
}

final selectorMutationControllerProvider =
    AsyncNotifierProvider<SelectorMutationController, void>(
  SelectorMutationController.new,
);

final class SelectorMutationController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> saveSelection(
      String parentId, List<String> selectedChildIds) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await RefSelectorEndpointCommands.saveSelection(
          ref, parentId, selectedChildIds);
    });
  }
}

bool _riverpodForServerpodRegisterMutationReplays() {
  MutationRetryReplayRegistry.register(
      r'project:SelectorEndpoint.saveSelection', (ref, args) async {
    await RefSelectorEndpointCommands.saveSelection(
        ref,
        args[r'parentId'] as String,
        [for (final e in args[r'selectedChildIds'] as List) e as String]);
  });
  return true;
}

final _riverpodForServerpodMutationReplayReady =
    _riverpodForServerpodRegisterMutationReplays();
