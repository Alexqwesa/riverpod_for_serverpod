import 'package:riverpod_for_serverpod_runtime/src/cache/cached_entity_record.dart';
import 'package:riverpod_for_serverpod_runtime/src/cache/cached_index_record.dart';
import 'package:riverpod_for_serverpod_runtime/src/cache/generated_cache_storage.dart';

typedef EntityIdReader<T> = Object? Function(T entity);
typedef EntityJsonWriter<T> = Map<String, Object?> Function(T entity);
typedef EntityJsonReader<T> = T Function(Map<String, Object?> json);

/// Result of [GeneratedEntityCache.putList].
///
/// [skippedTooLarge] means the list was not stored and any previous index
/// for that query was removed. The caller still has the full in-memory
/// server response.
enum CacheWriteResult {
  stored,
  skippedTooLarge,
}

/// Entity rows are shared by id. An updated row is visible to every index
/// that already names that id. List **membership and order** are not
/// recalculated: a role change or a newly created row does not add or
/// remove ids on other indexes until those queries refetch.
///
/// [maxItems] is optional. `null` means unlimited. A cap skips storing a
/// longer list ([CacheWriteResult.skippedTooLarge]) and drops that query's
/// old index. The provider still returns the server response. Unlimited
/// lets Hive or memory grow without bound: TTL expires indexes, not entity
/// JSON, and [pendingSync] rows are never evicted.
class GeneratedEntityCache<T> {
  final GeneratedCacheStorage storage;
  final String entityType;
  final int cacheVersion;
  final EntityIdReader<T> idOf;
  final EntityJsonWriter<T> toJson;
  final EntityJsonReader<T> fromJson;
  final int? maxItems;
  final DateTime Function() now;

  const GeneratedEntityCache({
    required this.storage,
    required this.entityType,
    required this.cacheVersion,
    required this.idOf,
    required this.toJson,
    required this.fromJson,
    this.maxItems,
    DateTime Function()? now,
  }) : now = now ?? DateTime.now;

  Future<void> putOne(T entity, {bool pendingSync = false}) async {
    final id = idOf(entity);
    if (id == null) {
      throw ArgumentError.value(entity, 'entity', 'Entity id cannot be null.');
    }
    await _writeEntity(entity, pendingSync: pendingSync);
    await evictLeastRecentlyUsed(retainIds: {'$id'});
  }

  Future<void> _writeEntity(T entity, {bool pendingSync = false}) async {
    final id = idOf(entity);
    if (id == null) {
      throw ArgumentError.value(entity, 'entity', 'Entity id cannot be null.');
    }

    await storage.writeEntity(
      CachedEntityRecord(
        entityType: entityType,
        id: '$id',
        json: toJson(entity),
        updatedAt: now(),
        cacheVersion: cacheVersion,
        pendingSync: pendingSync,
      ),
    );
  }

  Future<T?> getById(Object id) async {
    final record = await storage.readEntity(entityType, '$id');
    if (record == null || record.cacheVersion != cacheVersion) return null;

    final accessed = record.markAccessed(now());
    await storage.writeEntity(accessed);
    return fromJson(accessed.json);
  }

  /// Clears or sets the optimistic / retry [pendingSync] flag without changing
  /// stored JSON (for successful mutations when no refetched entity is merged).
  Future<void> setPendingSync(Object id, bool pendingSync) async {
    final record = await storage.readEntity(entityType, '$id');
    if (record == null || record.cacheVersion != cacheVersion) return;
    await storage.writeEntity(
      CachedEntityRecord(
        entityType: record.entityType,
        id: record.id,
        json: record.json,
        updatedAt: record.updatedAt,
        lastAccessedAt: record.lastAccessedAt,
        cacheVersion: record.cacheVersion,
        pendingSync: pendingSync,
      ),
    );
  }

  /// Writes [entities] then the index, then evicts.
  ///
  /// An empty [entities] list is a stored miss: [readList] returns `[]`, not
  /// `null`. Generated nullable queries use that as "known missing".
  ///
  /// When [maxItems] is set and [entities] is longer than that cap, nothing
  /// is written and any existing index for [indexKey] is deleted
  /// ([CacheWriteResult.skippedTooLarge]). Eviction after a successful write
  /// keeps [pendingSync] rows and the ids just written. If those retained
  /// rows already fill the cap, the cache stays over [maxItems] rather than
  /// deleting the new list.
  Future<CacheWriteResult> putList(
    String indexKey,
    List<T> entities, {
    required Duration ttl,
  }) async {
    final limit = maxItems;
    if (limit != null && entities.length > limit) {
      await storage.deleteIndex(entityType, indexKey);
      return CacheWriteResult.skippedTooLarge;
    }

    final ids = <String>[];
    for (final entity in entities) {
      final id = idOf(entity);
      if (id == null) {
        throw ArgumentError.value(
          entity,
          'entities',
          'Entity id cannot be null.',
        );
      }
      ids.add('$id');
      await _writeEntity(entity);
    }

    await storage.writeIndex(
      CachedIndexRecord(
        entityType: entityType,
        indexKey: indexKey,
        ids: ids,
        updatedAt: now(),
        ttl: ttl,
        cacheVersion: cacheVersion,
      ),
    );
    await evictLeastRecentlyUsed(retainIds: ids.toSet());
    return CacheWriteResult.stored;
  }

  Future<List<T>?> readList(
    String indexKey, {
    bool allowStale = false,
  }) async {
    final index = await storage.readIndex(entityType, indexKey);
    if (index == null ||
        index.cacheVersion != cacheVersion ||
        (!allowStale && !index.isFresh(now()))) {
      return null;
    }

    final entities = <T>[];
    for (final id in index.ids) {
      final entity = await getById(id);
      if (entity == null) return null;
      entities.add(entity);
    }
    return entities;
  }

  /// Ids on [indexKey] when that index is past TTL.
  ///
  /// Fresh, missing, and wrong-version indexes count as 0. Reads the index
  /// only, not entity JSON.
  Future<int> staleObjectCount(String indexKey) async {
    final index = await storage.readIndex(entityType, indexKey);
    if (index == null ||
        index.cacheVersion != cacheVersion ||
        index.isFresh(now())) {
      return 0;
    }
    return index.ids.length;
  }

  Future<List<T>?> readStaleList(String indexKey) {
    return readList(indexKey, allowStale: true);
  }

  /// Drops LRU rows that are not [pendingSync] and not in [retainIds].
  ///
  /// [pendingSync] is kept so an in-flight mutation is not discarded. A
  /// just-written [putList] / [putOne] passes its ids as [retainIds] so a
  /// cap already filled with pending rows cannot evict the new list.
  /// Leftover overflow stays until pending rows clear.
  Future<void> evictLeastRecentlyUsed({Set<String>? retainIds}) async {
    final limit = maxItems;
    if (limit == null) return;
    if (limit < 1) {
      throw ArgumentError.value(
          limit, 'maxItems', 'maxItems must be at least 1.');
    }

    final records = await storage.readEntitiesByType(entityType);
    final currentVersionRecords = [
      for (final record in records)
        if (record.cacheVersion == cacheVersion) record,
    ];
    if (currentVersionRecords.length <= limit) return;

    final retain = retainIds ?? const <String>{};
    final evictable = [
      for (final record in currentVersionRecords)
        if (!record.pendingSync && !retain.contains(record.id)) record,
    ]..sort((a, b) => a.lastAccessedAt.compareTo(b.lastAccessedAt));

    var overflow = currentVersionRecords.length - limit;
    for (final record in evictable) {
      if (overflow <= 0) break;
      await storage.deleteEntity(entityType, record.id);
      overflow--;
    }
  }
}
