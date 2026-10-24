// GENERATED - DO NOT MODIFY
// @dart=3.0

import 'dart:async';
import 'dart:convert';
import 'package:riverpod/riverpod.dart';
import 'package:riverpod_for_serverpod_runtime/riverpod_for_serverpod_runtime.dart';
import 'package:offline_admin_client/src/protocol/protocol.dart';
import 'package:serverpod_auth_client/serverpod_auth_client.dart';
import 'package:riverpod/misc.dart' show ProviderListenable, ProviderOrFamily;

const generatedEndpointManifest = EndpointManifest(
  endpoints: [
    EndpointInfo(
      name: "AdminEndpoint",
      methods: [
        MethodInfo(
          name: "listStaff",
          returnType: "Future<List<StaffMember>>",
          positionalParams: [
            ParamInfo(
              name: "actorUserId",
              type: "String",
              defaultValue: null,
            ),
          ],
          namedParams: [],
          cachedQuery: CachedQueryInfo(
            entity: "StaffMember",
            idField: "id",
            maxItems: null,
            ttl: Duration(minutes: 3),
            dataKind: CacheDataKind.userPrivate,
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
          name: "listPayroll",
          returnType: "Future<List<PayrollRow>>",
          positionalParams: [
            ParamInfo(
              name: "actorUserId",
              type: "String",
              defaultValue: null,
            ),
          ],
          namedParams: [],
          cachedQuery: CachedQueryInfo(
            entity: "PayrollRow",
            idField: "id",
            maxItems: null,
            ttl: Duration(minutes: 3),
            dataKind: CacheDataKind.encrypted,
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
          name: "setStaffRole",
          returnType: "Future<void>",
          positionalParams: [
            ParamInfo(
              name: "actorUserId",
              type: "String",
              defaultValue: null,
            ),
            ParamInfo(
              name: "staffId",
              type: "String",
              defaultValue: null,
            ),
            ParamInfo(
              name: "role",
              type: "String",
              defaultValue: null,
            ),
          ],
          namedParams: [],
          cachedQuery: null,
          mutationCommand: MutationCommandInfo(
            affects: "StaffMember",
            idArg: "staffId",
            idField: "id",
            byIdMethod: null,
            invalidate: [
              InvalidateInfo(
                endpoint: "AdminEndpoint",
                provider: "listStaff",
                argFrom: "actorUserId",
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
    EndpointInfo(
      name: "CatalogEndpoint",
      methods: [
        MethodInfo(
          name: "listDepartments",
          returnType: "Future<List<Department>>",
          positionalParams: [],
          namedParams: [],
          cachedQuery: CachedQueryInfo(
            entity: "Department",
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
      ],
    ),
    EndpointInfo(
      name: "StaffEndpoint",
      methods: [
        MethodInfo(
          name: "listMyTasks",
          returnType: "Future<List<StaffTask>>",
          positionalParams: [
            ParamInfo(
              name: "userId",
              type: "String",
              defaultValue: null,
            ),
          ],
          namedParams: [],
          cachedQuery: CachedQueryInfo(
            entity: "StaffTask",
            idField: "id",
            maxItems: null,
            ttl: Duration(seconds: 5),
            dataKind: CacheDataKind.userPrivate,
            byIdMethod: null,
            mergePolicy: CacheMergePolicy.replaceEntity,
            cacheVersion: 1,
            backgroundRefresh: true,
            reportStale: true,
          ),
          mutationCommand: null,
          validateStrings: [],
          validateNumbers: [],
          validateLists: [],
        ),
        MethodInfo(
          name: "completeTask",
          returnType: "Future<void>",
          positionalParams: [
            ParamInfo(
              name: "userId",
              type: "String",
              defaultValue: null,
            ),
            ParamInfo(
              name: "taskId",
              type: "String",
              defaultValue: null,
            ),
          ],
          namedParams: [],
          cachedQuery: null,
          mutationCommand: MutationCommandInfo(
            affects: "StaffTask",
            idArg: "taskId",
            idField: "id",
            byIdMethod: null,
            invalidate: [
              InvalidateInfo(
                endpoint: "StaffEndpoint",
                provider: "listMyTasks",
                argFrom: "userId",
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
typedef Reader = T Function<T>(ProviderListenable<T> provider);
typedef ProviderInvalidator = void Function(ProviderOrFamily provider);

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

final class _RefAdminEndpoint_ListStaffCachedReadNotifier
    extends AsyncNotifier<List<StaffMember>> {
  final String actorUserId;

  _RefAdminEndpoint_ListStaffCachedReadNotifier(this.actorUserId);

  Future<List<StaffMember>> _fetchAndUpdate() async {
    final storage =
        await ref.read(generatedUserPrivateCacheStorageProvider.future);
    final cache = GeneratedEntityCache<StaffMember>(
      storage: storage,
      entityType: r'StaffMember',
      cacheVersion: 1,
      idOf: (e) => e.id,
      toJson: (e) => Map<String, Object?>.from(e.toJson()),
      fromJson: StaffMember.fromJson,
      maxItems: null,
    );
    final indexKey =
        r'RefAdminEndpoint.listStaff' + ':' + jsonEncode([actorUserId]);

    final result = await ref.watch(clientProvider).admin.listStaff(actorUserId);
    await cache.putList(indexKey, result, ttl: Duration(minutes: 3));
    ref.cacheFor(const Duration(minutes: 3));
    ref.read(refreshWarningProvider.notifier).clearRefreshFailure(
        r'RefAdminEndpoint.listStaff' + ':' + jsonEncode([actorUserId]));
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
            sourceKey:
                r'RefAdminEndpoint.listStaff' + ':' + jsonEncode([actorUserId]),
            error: e,
          );
    }
  }

  @override
  Future<List<StaffMember>> build() async {
    ref
      ..watch(refUpdateAllGeneratedProviders)
      ..watch(RefAdminEndpoint.refUpdateAll);

    final storage =
        await ref.watch(generatedUserPrivateCacheStorageProvider.future);
    final cache = GeneratedEntityCache<StaffMember>(
      storage: storage,
      entityType: r'StaffMember',
      cacheVersion: 1,
      idOf: (e) => e.id,
      toJson: (e) => Map<String, Object?>.from(e.toJson()),
      fromJson: StaffMember.fromJson,
      maxItems: null,
    );
    final indexKey =
        r'RefAdminEndpoint.listStaff' + ':' + jsonEncode([actorUserId]);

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
            sourceKey:
                r'RefAdminEndpoint.listStaff' + ':' + jsonEncode([actorUserId]),
            error: e,
          );
      rethrow;
    }
  }
}

final class _RefAdminEndpoint_ListPayrollCachedReadNotifier
    extends AsyncNotifier<List<PayrollRow>> {
  final String actorUserId;

  _RefAdminEndpoint_ListPayrollCachedReadNotifier(this.actorUserId);

  Future<List<PayrollRow>> _fetchAndUpdate() async {
    final storage =
        await ref.read(generatedEncryptedCacheStorageProvider.future);
    final cache = GeneratedEntityCache<PayrollRow>(
      storage: storage,
      entityType: r'PayrollRow',
      cacheVersion: 1,
      idOf: (e) => e.id,
      toJson: (e) => Map<String, Object?>.from(e.toJson()),
      fromJson: PayrollRow.fromJson,
      maxItems: null,
    );
    final indexKey =
        r'RefAdminEndpoint.listPayroll' + ':' + jsonEncode([actorUserId]);

    final result =
        await ref.watch(clientProvider).admin.listPayroll(actorUserId);
    await cache.putList(indexKey, result, ttl: Duration(minutes: 3));
    ref.cacheFor(const Duration(minutes: 3));
    ref.read(refreshWarningProvider.notifier).clearRefreshFailure(
        r'RefAdminEndpoint.listPayroll' + ':' + jsonEncode([actorUserId]));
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
            sourceKey: r'RefAdminEndpoint.listPayroll' +
                ':' +
                jsonEncode([actorUserId]),
            error: e,
          );
    }
  }

  @override
  Future<List<PayrollRow>> build() async {
    ref
      ..watch(refUpdateAllGeneratedProviders)
      ..watch(RefAdminEndpoint.refUpdateAll);

    final storage =
        await ref.watch(generatedEncryptedCacheStorageProvider.future);
    final cache = GeneratedEntityCache<PayrollRow>(
      storage: storage,
      entityType: r'PayrollRow',
      cacheVersion: 1,
      idOf: (e) => e.id,
      toJson: (e) => Map<String, Object?>.from(e.toJson()),
      fromJson: PayrollRow.fromJson,
      maxItems: null,
    );
    final indexKey =
        r'RefAdminEndpoint.listPayroll' + ':' + jsonEncode([actorUserId]);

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
            sourceKey: r'RefAdminEndpoint.listPayroll' +
                ':' +
                jsonEncode([actorUserId]),
            error: e,
          );
      rethrow;
    }
  }
}

final class _RefCatalogEndpoint_ListDepartmentsCachedReadNotifier
    extends AsyncNotifier<List<Department>> {
  Future<List<Department>> _fetchAndUpdate() async {
    final storage = await ref.read(generatedSharedCacheStorageProvider.future);
    final cache = GeneratedEntityCache<Department>(
      storage: storage,
      entityType: r'Department',
      cacheVersion: 1,
      idOf: (e) => e.id,
      toJson: (e) => Map<String, Object?>.from(e.toJson()),
      fromJson: Department.fromJson,
      maxItems: null,
    );
    final indexKey = r'RefCatalogEndpoint.listDepartments';

    final result = await ref.watch(clientProvider).catalog.listDepartments();
    await cache.putList(indexKey, result, ttl: Duration(minutes: 3));
    ref.cacheFor(const Duration(minutes: 3));
    ref
        .read(refreshWarningProvider.notifier)
        .clearRefreshFailure(r'RefCatalogEndpoint.listDepartments');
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
            sourceKey: r'RefCatalogEndpoint.listDepartments',
            error: e,
          );
    }
  }

  @override
  Future<List<Department>> build() async {
    ref
      ..watch(refUpdateAllGeneratedProviders)
      ..watch(RefCatalogEndpoint.refUpdateAll);

    final storage = await ref.watch(generatedSharedCacheStorageProvider.future);
    final cache = GeneratedEntityCache<Department>(
      storage: storage,
      entityType: r'Department',
      cacheVersion: 1,
      idOf: (e) => e.id,
      toJson: (e) => Map<String, Object?>.from(e.toJson()),
      fromJson: Department.fromJson,
      maxItems: null,
    );
    final indexKey = r'RefCatalogEndpoint.listDepartments';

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
            sourceKey: r'RefCatalogEndpoint.listDepartments',
            error: e,
          );
      rethrow;
    }
  }
}

final class _RefStaffEndpoint_ListMyTasksCachedReadNotifier
    extends AsyncNotifier<List<StaffTask>> {
  final String userId;

  _RefStaffEndpoint_ListMyTasksCachedReadNotifier(this.userId);

  Future<List<StaffTask>> _fetchAndUpdate() async {
    final storage =
        await ref.read(generatedUserPrivateCacheStorageProvider.future);
    final cache = GeneratedEntityCache<StaffTask>(
      storage: storage,
      entityType: r'StaffTask',
      cacheVersion: 1,
      idOf: (e) => e.id,
      toJson: (e) => Map<String, Object?>.from(e.toJson()),
      fromJson: StaffTask.fromJson,
      maxItems: null,
    );
    final indexKey =
        r'RefStaffEndpoint.listMyTasks' + ':' + jsonEncode([userId]);

    final result = await ref.watch(clientProvider).staff.listMyTasks(userId);
    await cache.putList(indexKey, result, ttl: Duration(seconds: 5));
    ref.cacheFor(const Duration(seconds: 5));
    ref.read(refreshWarningProvider.notifier).clearRefreshFailure(
        r'RefStaffEndpoint.listMyTasks' + ':' + jsonEncode([userId]));
    ref.read(staleCacheWarningProvider.notifier).clearStaleServing(
        r'RefStaffEndpoint.listMyTasks' + ':' + jsonEncode([userId]));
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
            sourceKey:
                r'RefStaffEndpoint.listMyTasks' + ':' + jsonEncode([userId]),
            error: e,
          );
      ref.read(staleCacheWarningProvider.notifier).finishStaleRefresh(
            r'RefStaffEndpoint.listMyTasks' + ':' + jsonEncode([userId]),
          );
    }
  }

  @override
  Future<List<StaffTask>> build() async {
    ref
      ..watch(refUpdateAllGeneratedProviders)
      ..watch(RefStaffEndpoint.refUpdateAll);

    final storage =
        await ref.watch(generatedUserPrivateCacheStorageProvider.future);
    final cache = GeneratedEntityCache<StaffTask>(
      storage: storage,
      entityType: r'StaffTask',
      cacheVersion: 1,
      idOf: (e) => e.id,
      toJson: (e) => Map<String, Object?>.from(e.toJson()),
      fromJson: StaffTask.fromJson,
      maxItems: null,
    );
    final indexKey =
        r'RefStaffEndpoint.listMyTasks' + ':' + jsonEncode([userId]);

    final cachedList = await cache.readList(indexKey, allowStale: true);
    if (cachedList != null) {
      ref.cacheFor(const Duration(seconds: 5));
      final staleCount = await cache.staleObjectCount(indexKey);
      if (staleCount > 0) {
        ref.read(staleCacheWarningProvider.notifier).recordStaleServing(
              sourceKey:
                  r'RefStaffEndpoint.listMyTasks' + ':' + jsonEncode([userId]),
              count: staleCount,
            );
      }
      Future.microtask(() => _refreshInBackground());
      return cachedList;
    }
    try {
      return await _fetchAndUpdate();
    } catch (e, st) {
      ref.read(refreshWarningProvider.notifier).recordFailure(
            sourceKey:
                r'RefStaffEndpoint.listMyTasks' + ':' + jsonEncode([userId]),
            error: e,
          );
      rethrow;
    }
  }
}

abstract class RefAdminEndpoint {
  const RefAdminEndpoint();

  static final NotifierProvider<Counter, int> refUpdateAll =
      NotifierProvider<Counter, int>(Counter.new);

  static final listStaff = AsyncNotifierProvider.family.autoDispose<
      _RefAdminEndpoint_ListStaffCachedReadNotifier, List<StaffMember>, String>(
    _RefAdminEndpoint_ListStaffCachedReadNotifier.new,
    retry: _noProviderRetry,
  );

  static final listStaff0 =
      FutureProvider.autoDispose.family<List<StaffMember>, String>(
    (ref, arg) {
      final actorUserId = arg;
      return ref.watch(RefAdminEndpoint.listStaff(actorUserId).future);
    },
    retry: _noProviderRetry,
  );

  static final listPayroll = AsyncNotifierProvider.family.autoDispose<
      _RefAdminEndpoint_ListPayrollCachedReadNotifier,
      List<PayrollRow>,
      String>(
    _RefAdminEndpoint_ListPayrollCachedReadNotifier.new,
    retry: _noProviderRetry,
  );

  static final listPayroll0 =
      FutureProvider.autoDispose.family<List<PayrollRow>, String>(
    (ref, arg) {
      final actorUserId = arg;
      return ref.watch(RefAdminEndpoint.listPayroll(actorUserId).future);
    },
    retry: _noProviderRetry,
  );

  static void updateAll(Reader read) {
    read(refUpdateAll.notifier).updateAll();
  }

  static void listStaffInvalidate(
    ProviderInvalidator invalidate,
    String args,
  ) {
    invalidate(listStaff(args));
  }

  static void listStaffInvalidateAll(ProviderInvalidator invalidate) {
    invalidate(listStaff);
  }

  static String listStaff0ToListStaffArgs(String args) {
    final actorUserId = args;
    return actorUserId;
  }

  static void listStaff0Invalidate(
    ProviderInvalidator invalidate,
    String args,
  ) {
    invalidate(listStaff(listStaff0ToListStaffArgs(args)));
  }

  static void listPayrollInvalidate(
    ProviderInvalidator invalidate,
    String args,
  ) {
    invalidate(listPayroll(args));
  }

  static void listPayrollInvalidateAll(ProviderInvalidator invalidate) {
    invalidate(listPayroll);
  }

  static String listPayroll0ToListPayrollArgs(String args) {
    final actorUserId = args;
    return actorUserId;
  }

  static void listPayroll0Invalidate(
    ProviderInvalidator invalidate,
    String args,
  ) {
    invalidate(listPayroll(listPayroll0ToListPayrollArgs(args)));
  }

  static void invalidateAfterListStaff(
    Reader read,
    ProviderInvalidator invalidate,
  ) {
    RefAdminEndpoint.updateAll(read);
  }

  static void invalidateAfterListPayroll(
    Reader read,
    ProviderInvalidator invalidate,
  ) {
    RefAdminEndpoint.updateAll(read);
  }

  static void invalidateAfterSetStaffRole(
    Reader read,
    ProviderInvalidator invalidate,
    String actorUserId,
  ) {
    RefAdminEndpoint.updateAll(read);
    RefAdminEndpoint.listStaffInvalidate(invalidate, actorUserId);
  }
}

abstract class RefCatalogEndpoint {
  const RefCatalogEndpoint();

  static final NotifierProvider<Counter, int> refUpdateAll =
      NotifierProvider<Counter, int>(Counter.new);

  static final listDepartments = AsyncNotifierProvider.autoDispose<
      _RefCatalogEndpoint_ListDepartmentsCachedReadNotifier, List<Department>>(
    _RefCatalogEndpoint_ListDepartmentsCachedReadNotifier.new,
    retry: _noProviderRetry,
  );

  static void updateAll(Reader read) {
    read(refUpdateAll.notifier).updateAll();
  }

  static void listDepartmentsInvalidate(ProviderInvalidator invalidate) {
    invalidate(listDepartments);
  }

  static void listDepartmentsInvalidateAll(ProviderInvalidator invalidate) {
    invalidate(listDepartments);
  }

  static void invalidateAfterListDepartments(
    Reader read,
    ProviderInvalidator invalidate,
  ) {
    RefCatalogEndpoint.updateAll(read);
  }
}

abstract class RefStaffEndpoint {
  const RefStaffEndpoint();

  static final NotifierProvider<Counter, int> refUpdateAll =
      NotifierProvider<Counter, int>(Counter.new);

  static final listMyTasks = AsyncNotifierProvider.family.autoDispose<
      _RefStaffEndpoint_ListMyTasksCachedReadNotifier, List<StaffTask>, String>(
    _RefStaffEndpoint_ListMyTasksCachedReadNotifier.new,
    retry: _noProviderRetry,
  );

  static final listMyTasks0 =
      FutureProvider.autoDispose.family<List<StaffTask>, String>(
    (ref, arg) {
      final userId = arg;
      return ref.watch(RefStaffEndpoint.listMyTasks(userId).future);
    },
    retry: _noProviderRetry,
  );

  static void updateAll(Reader read) {
    read(refUpdateAll.notifier).updateAll();
  }

  static void listMyTasksInvalidate(
    ProviderInvalidator invalidate,
    String args,
  ) {
    invalidate(listMyTasks(args));
  }

  static void listMyTasksInvalidateAll(ProviderInvalidator invalidate) {
    invalidate(listMyTasks);
  }

  static String listMyTasks0ToListMyTasksArgs(String args) {
    final userId = args;
    return userId;
  }

  static void listMyTasks0Invalidate(
    ProviderInvalidator invalidate,
    String args,
  ) {
    invalidate(listMyTasks(listMyTasks0ToListMyTasksArgs(args)));
  }

  static void invalidateAfterListMyTasks(
    Reader read,
    ProviderInvalidator invalidate,
  ) {
    RefStaffEndpoint.updateAll(read);
  }

  static void invalidateAfterCompleteTask(
    Reader read,
    ProviderInvalidator invalidate,
    String userId,
  ) {
    RefStaffEndpoint.updateAll(read);
    RefStaffEndpoint.listMyTasksInvalidate(invalidate, userId);
  }
}

abstract final class RefAdminEndpointCommands {
  static const DialogPolicy dialogPolicyAfterSetStaffRole =
      DialogPolicy.onSuccessOnly;

  static Future<void> setStaffRole(Reader read, ProviderInvalidator invalidate,
      String actorUserId, String staffId, String role) async {
    try {
      await read(clientProvider).admin.setStaffRole(actorUserId, staffId, role);
      RefAdminEndpoint.invalidateAfterSetStaffRole(
          read, invalidate, actorUserId);
    } catch (e, st) {
      final __enqueue = mutationFailureShouldEnqueue(
        error: e,
        idempotent: true,
        retryEnabled: true,
      );
      if (__enqueue) {
        final retrySnapshot = read(mutationRetryQueueProvider).schedule(
          id: 'project:AdminEndpoint.setStaffRole.$staffId',
          idempotent: true,
          label: r'setStaffRole',
          persistPayload: MutationRetryPersistedPayload(
            opKey: r'project:AdminEndpoint.setStaffRole',
            args: encodeMutationRetryArgs({
              r'actorUserId': actorUserId,
              r'staffId': staffId,
              r'role': role
            }),
          ),
          run: () async {
            await read(clientProvider)
                .admin
                .setStaffRole(actorUserId, staffId, role);
            RefAdminEndpoint.invalidateAfterSetStaffRole(
                read, invalidate, actorUserId);
          },
        );
        read(refreshWarningProvider.notifier).recordQueuedMutation(
          mutationId: retrySnapshot.id,
          queuedMutationCount: read(mutationRetryQueueProvider).length,
          error: e,
          nextRetryAt: retrySnapshot.nextRetryAt,
        );
      }
      rethrow;
    }
  }
}

final adminMutationControllerProvider =
    AsyncNotifierProvider<AdminMutationController, void>(
  AdminMutationController.new,
);

final class AdminMutationController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> setStaffRole(
      String actorUserId, String staffId, String role) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await RefAdminEndpointCommands.setStaffRole(
          ref.read, ref.invalidate, actorUserId, staffId, role);
    });
  }
}

abstract final class RefStaffEndpointCommands {
  static const DialogPolicy dialogPolicyAfterCompleteTask =
      DialogPolicy.onSuccessOnly;

  static Future<void> completeTask(Reader read, ProviderInvalidator invalidate,
      String userId, String taskId) async {
    try {
      await read(clientProvider).staff.completeTask(userId, taskId);
      RefStaffEndpoint.invalidateAfterCompleteTask(read, invalidate, userId);
    } catch (e, st) {
      final __enqueue = mutationFailureShouldEnqueue(
        error: e,
        idempotent: true,
        retryEnabled: true,
      );
      if (__enqueue) {
        final retrySnapshot = read(mutationRetryQueueProvider).schedule(
          id: 'project:StaffEndpoint.completeTask.$taskId',
          idempotent: true,
          label: r'completeTask',
          persistPayload: MutationRetryPersistedPayload(
            opKey: r'project:StaffEndpoint.completeTask',
            args:
                encodeMutationRetryArgs({r'userId': userId, r'taskId': taskId}),
          ),
          run: () async {
            await read(clientProvider).staff.completeTask(userId, taskId);
            RefStaffEndpoint.invalidateAfterCompleteTask(
                read, invalidate, userId);
          },
        );
        read(refreshWarningProvider.notifier).recordQueuedMutation(
          mutationId: retrySnapshot.id,
          queuedMutationCount: read(mutationRetryQueueProvider).length,
          error: e,
          nextRetryAt: retrySnapshot.nextRetryAt,
        );
      }
      rethrow;
    }
  }
}

final staffMutationControllerProvider =
    AsyncNotifierProvider<StaffMutationController, void>(
  StaffMutationController.new,
);

final class StaffMutationController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> completeTask(String userId, String taskId) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await RefStaffEndpointCommands.completeTask(
          ref.read, ref.invalidate, userId, taskId);
    });
  }
}

bool _riverpodForServerpodRegisterMutationReplays() {
  MutationRetryReplayRegistry.register(r'project:AdminEndpoint.setStaffRole',
      (ref, args) async {
    await RefAdminEndpointCommands.setStaffRole(
        ref.read,
        ref.invalidate,
        args[r'actorUserId'] as String,
        args[r'staffId'] as String,
        args[r'role'] as String);
  });
  MutationRetryReplayRegistry.register(r'project:StaffEndpoint.completeTask',
      (ref, args) async {
    await RefStaffEndpointCommands.completeTask(ref.read, ref.invalidate,
        args[r'userId'] as String, args[r'taskId'] as String);
  });
  return true;
}

final _riverpodForServerpodMutationReplayReady =
    _riverpodForServerpodRegisterMutationReplays();
