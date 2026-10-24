import 'package:recase/recase.dart';
import 'package:riverpod_for_serverpod_generator/src/cached_query_codegen.dart';
import 'package:riverpod_for_serverpod_generator/src/types.dart';

String cachedReadNotifierClassName(MyMethodMeta m) =>
    '_${m.innerProviderName}_${ReCase(m.name).pascalCase}CachedReadNotifier';

/// Emits a `final class ... extends AsyncNotifier<...>` for [@CachedQuery] SWR.
String? buildCachedQueryNotifierSource({
  required MyMethodMeta m,
  required String clientField,
  required String returnType,
  required SwrNotifierHostParams host,
  required String refWatchBlock,
}) {
  if (!useCachedQueryAsyncNotifierSwr(m, returnType)) return null;
  final shape = parseCachedQueryReturnType(returnType)!;
  final className = cachedReadNotifierClassName(m);
  final cq = m.cachedQuery!;
  final ttlExpr = cq.ttl;
  final timeout = m.timeout != null ? '.timeout(const ${m.timeout})' : '';
  final rpc =
      'ref.watch(clientProvider).$clientField.${m.name}(${host.rpcArgs})$timeout';
  final cacheFor = 'ref.cacheFor(const ${keepAliveTtlExpression(m)});';
  final sourceKeyExpr = cachedQueryIndexKeyExpression(m);
  final reportStale = cq.reportStale;
  final clearStale = reportStale
      ? "\n    ref.read(staleCacheWarningProvider.notifier).clearStaleServing($sourceKeyExpr);"
      : '';
  final finishStale = reportStale
      ? '''
      ref.read(staleCacheWarningProvider.notifier).finishStaleRefresh(
            $sourceKeyExpr,
          );'''
      : '';
  final readListArgs = reportStale ? 'indexKey, allowStale: true' : 'indexKey';
  final recordStale = reportStale
      ? '''
      final staleCount = await cache.staleObjectCount(indexKey);
      if (staleCount > 0) {
        ref.read(staleCacheWarningProvider.notifier).recordStaleServing(
              sourceKey: $sourceKeyExpr,
              count: staleCount,
            );
      }
'''
      : '';

  final ctor = host.instanceFields.isEmpty
      ? ''
      : '''
  ${host.instanceFields}

  $className(${host.constructorParams});
''';

  final putBlock = shape.isList
      ? 'await cache.putList(indexKey, result, ttl: $ttlExpr);'
      : shape.valueNullable
          ? 'await cache.putList(indexKey, [if (result != null) result], ttl: $ttlExpr);'
          : 'await cache.putList(indexKey, [result], ttl: $ttlExpr);';

  final cacheOpenWatch = buildEntityCacheOpen(
    m: m,
    shape: shape,
    storageAsyncPrefix: 'ref.watch(',
  );
  final cacheOpenRead = buildEntityCacheOpen(
    m: m,
    shape: shape,
    storageAsyncPrefix: 'ref.read(',
  );

  final cachedReturn = shape.isList
      ? 'cachedList'
      : shape.valueNullable
          ? 'cachedList.isEmpty ? null : cachedList.first'
          : 'cachedList.first';

  final cachedHitCond = shape.isList || shape.valueNullable
      ? 'cachedList != null'
      : 'cachedList != null && cachedList.isNotEmpty';

  final prelude = host.buildParamPrelude.isEmpty
      ? ''
      : '    ${host.buildParamPrelude.trimRight()}\n';

  return '''
final class $className extends AsyncNotifier<$returnType> {
$ctor
  Future<$returnType> _fetchAndUpdate() async {
$cacheOpenRead
    final result = await $rpc;
    $putBlock
    $cacheFor
    ref.read(refreshWarningProvider.notifier).clearRefreshFailure($sourceKeyExpr);$clearStale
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
            sourceKey: $sourceKeyExpr,
            error: e,
          );$finishStale
    }
  }

  @override
  Future<$returnType> build() async {
    $refWatchBlock
$prelude$cacheOpenWatch
    final cachedList = await cache.readList($readListArgs);
    if ($cachedHitCond) {
      $cacheFor
$recordStale      Future.microtask(() => _refreshInBackground());
      return $cachedReturn;
    }
    try {
      return await _fetchAndUpdate();
    } catch (e, st) {
      ref.read(refreshWarningProvider.notifier).recordFailure(
            sourceKey: $sourceKeyExpr,
            error: e,
          );
      rethrow;
    }
  }
}
''';
}
