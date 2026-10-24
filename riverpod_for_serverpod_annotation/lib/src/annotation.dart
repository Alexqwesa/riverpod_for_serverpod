import 'package:meta/meta.dart';

/// How mutations refresh **single cached entities** (`T` / `T?`) for this type’s
/// `GeneratedEntityCache`, together with [MutationCommand.refetch].
///
/// Stored on the per-entity template from the **first** [CachedQuery] for `entity`,
/// and repeated on **generatedEndpointManifest**.
///
/// ## Full-row replacement only
///
/// Generated code calls `GeneratedEntityCache.putOne` (runtime package), passing the RPC
/// value serialized with **`toJson()`**. That **replaces the entire stored JSON** for that
/// entity id. Nothing compares the previous cache row field-by-field.
///
/// Pair [MutationCommand.refetch] with [RefetchPolicy.mergeReturnedEntity] when you want
/// the mutation **`result`** written into the entity cache; use [RefetchPolicy.byId] when
/// you prefer a separate load-by-id call instead—see [RefetchPolicy].
///
/// ## Choosing a policy
///
/// | Policy | Meaning in generated mutation helpers |
/// |--------|---------------------------------------|
/// | [replaceEntity] | **Default.** When the RPC returns `T`/`T?` matching `entity`, **`putOne(result)`**—full snapshot from the response. |
/// | [refetchById] | Ignore **`result`** for the cache write when possible; **`byIdMethod`** + **`idArg`** load a fresh row, then **`putOne`** that (extra round-trip). |
///
/// Only valid on endpoint methods annotated with [CachedQuery] (`Session` first).
enum CacheMergePolicy {
  /// Reload row via `byIdMethod` + `idArg`, then **`putOne`**—the mutation **`result`**
  /// is **not** used for the cache write even when types match.
  refetchById,

  /// **Default**—when the mutation returns `T`/`T?` matching [CachedQuery.entity], replace
  /// the cached row with **`putOne(result)`** (whole JSON from **`toJson()`**).
  ///
  /// Use when arguments identify the row and the response is the full updated model of the
  /// **same** cached type.
  replaceEntity,
}

/// Which on-device store a [@CachedQuery] uses.
///
/// These are three different boxes. [userPrivate] is not encryption.
/// [encrypted] is Hive AES at rest, not a synonym for “logged-in user”.
/// Tokens, passwords, and session cookies must not be cached at all.
enum CacheDataKind {
  /// Catalog / lookup data. Plaintext, no user namespace, survives logout.
  shared,

  /// Signed-in user's rows. Plaintext, namespaced `user/$id`, cleared on logout.
  userPrivate,

  /// Sensitive rows. Hive AES (platform 32-byte key, not the session token),
  /// namespaced `user/$id`, cleared on logout.
  encrypted,
}

/// Whether a mutation command should mark the local entity cache row as
/// pending-sync before the server responds.
///
/// Use as [MutationCommand.optimistic]. The generator **does** branch on this:
/// [patchLocalCache] enables the pending-sync path in generated mutation
/// command code. It does **not** copy mutation argument values onto cached
/// fields.
///
/// Only valid on endpoint **methods** annotated with [MutationCommand] (first
/// parameter `Session session`).
enum OptimisticPolicy {
  /// No optimistic updates; the generated command waits on the server result.
  none,

  /// Writes the existing cached row back with `pendingSync: true`.
  ///
  /// Fields stay as they were. A failed mutation that is not enqueued
  /// restores `pendingSync: false` on that same previous row. Field-value
  /// patches with rollback are not implemented.
  ///
  /// **Codegen-visible**: affects emitted mutation command logic.
  patchLocalCache,
}

/// When generated mutation commands may automatically retry after transient
/// failures.
///
/// Use as [MutationCommand.retry]. Retry interacts with [MutationCommand.idempotent]
/// and [MutationCommand.idempotencyKeyArg]: non-idempotent retries risk
/// duplicate side effects (the generator warns when “create-like” names retry
/// without an idempotency key). Successful replays may register with
/// `MutationRetryReplayRegistry` from `riverpod_for_serverpod_runtime` for
/// diagnostics.
///
/// Only valid on endpoint **methods** annotated with [MutationCommand].
enum RetryPolicy {
  /// Do not retry automatically.
  none,

  /// Retry only for connection-oriented failures (not arbitrary errors).
  ///
  /// **Codegen-visible**: affects retry wrapping in generated mutation paths.
  connectionOnly,
}

/// What to do with entity/list providers after a mutation succeeds.
///
/// Use as [MutationCommand.refetch]. The generator emits logic that follows
/// this policy when refreshing caches; pairing with [MutationCommand.idArg],
/// [MutationCommand.idField], and [MutationCommand.byIdMethod] must be
/// consistent—invalid combinations are diagnosed at build time.
///
/// Only valid on endpoint **methods** annotated with [MutationCommand].
enum RefetchPolicy {
  /// Do not refetch related cached reads after success beyond explicit
  /// invalidations.
  none,

  /// Refetch the affected entity using `byIdMethod` and `idArg` /
  /// `idField`.
  byId,

  /// Prefer refreshing entity cache from the mutation **`result`** when types align,
  /// instead of only invalidating list providers.
  ///
  /// **Not field-level merge:** generated helpers call `GeneratedEntityCache.putOne`,
  /// which **replaces the whole cached JSON** from **`result.toJson()`**. Pick
  /// [RefetchPolicy.byId] when you always want a separate load.
  mergeReturnedEntity,
}

/// Hint for UI layers about closing dialogs or sheets after a mutation.
///
/// Use as [MutationCommand.closeDialog]. Recorded in **generatedEndpointManifest**
/// and also exposed per command as
/// `Ref…Commands.dialogPolicyAfter<MethodName>` (a `static const DialogPolicy`)
/// so Flutter code can branch without parsing the manifest. The generator does
/// **not** call `Navigator.pop` or similar—UI remains responsible for navigation.
///
/// Only valid on endpoint **methods** annotated with [MutationCommand].
enum DialogPolicy {
  /// Do not treat success as an automatic close signal from generated code alone.
  never,

  /// Typical default: UI may close a dialog after confirming success.
  onSuccessOnly,
}

/// Marks an endpoint read as a cached Riverpod query backed by
/// `riverpod_for_serverpod_runtime` entity storage.
///
/// **Where:** only on Serverpod endpoint **methods** whose first parameter is
/// `Session session`, returning a `Future` (typically lists or entity rows).
///
/// **Codegen:** drives cache keys, TTL/`cacheFor`, [dataKind] storage,
/// `GeneratedEntityCache` wiring, and whether the provider uses stale-while-
/// revalidate ([backgroundRefresh]) vs a plain `FutureProvider`. [mergePolicy]
/// is folded into the per-entity cache template and affects how **mutations**
/// whose [MutationCommand.affects] matches this entity refresh local rows after success,
/// together with [MutationCommand.refetch]; see [CacheMergePolicy].
///
/// [byIdMethod] and related fields are validated by the generator and appear in
/// the manifest.
///
/// ```dart
/// @CachedQuery(entity: User, idField: 'id')
/// Future<List<User>> listUsers(Session session) async { ... }
/// ```
///
/// Family reads pass business arguments after `session`; `provider` names used
/// in [Invalidate] must match this **method name** (e.g. `listChildren`):
///
/// ```dart
/// @CachedQuery(entity: Child, idField: 'id')
/// Future<List<Child>> listChildren(Session session, String parentId) async {
///   ...
/// }
/// ```
@immutable
class CachedQuery {
  /// Dart type of rows stored in the generated entity cache (must match
  /// protocol / model types used in the method return type).
  final Type entity;

  /// Name of the id field on [entity] used for cache keys and merge helpers.
  ///
  /// Defaults to `'id'`.
  final String idField;

  /// Optional LRU cap on distinct entity rows for this type.
  ///
  /// `null` (the default) means unlimited. A number skips storing a
  /// longer list (`CacheWriteResult.skippedTooLarge`) and drops that
  /// query's old index. The caller still receives the full server response.
  ///
  /// Unlimited is dangerous: every query and family instance keeps writing
  /// rows, TTL expires indexes but not entity JSON, and `pendingSync` rows
  /// are never evicted. Hive or memory can grow without bound.
  final int? maxItems;

  /// Duration for entity-index TTL and generated `ref.cacheFor` after a
  /// successful fetch. Prefer this over a separate [@KeepAliveFor] on the same
  /// `@CachedQuery` method.
  final Duration ttl;

  /// Which on-device store generated providers read and write.
  ///
  /// Defaults to [CacheDataKind.shared]. See [CacheDataKind].
  final CacheDataKind dataKind;

  /// Optional endpoint **method name** on the same class used to load a single
  /// entity by id (for refetch / merge flows). Must match a real method name if
  /// set.
  ///
  /// Also recorded in the manifest; pairing with refetch policies is validated
  /// by the generator.
  final String? byIdMethod;

  /// Defaults to [CacheMergePolicy.replaceEntity]: treat a matching **`Future<T>` /
  /// `Future<T?>`** mutation response as the **full** next cache snapshot (`putOne`).
  final CacheMergePolicy mergePolicy;

  /// Bumps cache namespace when you make breaking changes to cached shape or
  /// semantics so stale hive/storage entries are not reused blindly.
  final int cacheVersion;

  /// When true (default), generated provider uses async notifier-style stale-
  /// while-revalidate when supported; when false, behaves closer to a one-shot
  /// auto-dispose `FutureProvider` without background refresh.
  final bool backgroundRefresh;

  /// Opt-in stale **serve + report**, not report-only.
  ///
  /// When true, generated SWR calls `readList(..., allowStale: true)` so an
  /// expired index can be returned offline, then reports that id count on
  /// `staleCacheWarningProvider` and clears it after the background refresh
  /// succeeds. Queries without this flag never pass `allowStale: true`.
  ///
  /// Default is false. A still-fresh cache hit does not report. Requires
  /// [backgroundRefresh]. This is separate from failed-refresh warnings.
  final bool reportStale;

  const CachedQuery({
    required this.entity,
    this.idField = 'id',
    this.maxItems,
    this.ttl = const Duration(minutes: 3),
    this.dataKind = CacheDataKind.shared,
    this.byIdMethod,
    this.mergePolicy = CacheMergePolicy.replaceEntity,
    this.cacheVersion = 1,
    this.backgroundRefresh = true,
    this.reportStale = false,
  });
}

/// Marks an endpoint method as a **mutation**: generates a typed mutation
/// command (and controller hooks) instead of a watched read provider, plus
/// optional cache writes and invalidations.
///
/// **Where:** only on Serverpod endpoint **methods** whose first parameter is
/// `Session session`.
///
/// **Codegen:** drives invalidation lists, optimistic updates, retry/refetch,
/// idempotency wiring, validation around the client call, and a per-method
/// `dialogPolicyAfter…` constant for [closeDialog] (see [DialogPolicy]). The
/// manifest still carries [closeDialog] for introspection.
///
/// ```dart
/// @MutationCommand(
///   affects: User,
///   invalidate: [Invalidate.all('listUsers')],
///   idArg: 'userId',
/// )
/// Future<User?> updateUser(Session session, int userId, String name) async {
///   ...
/// }
/// ```
@immutable
class MutationCommand {
  /// Entity type used for generated cache templates and merge/refetch wiring.
  final Type affects;

  /// Method parameter name holding the primary entity id (must match the Dart
  /// parameter name exactly).
  ///
  /// Used with [byIdMethod], [idField], and [refetch] for targeted refresh.
  final String? idArg;

  /// Field name on [affects] treated as the primary key (`'id'` by default).
  final String idField;

  /// Same meaning as [CachedQuery.byIdMethod]: method name to load one row by
  /// id when refetching.
  final String? byIdMethod;

  /// Cached query providers to invalidate when this mutation succeeds.
  ///
  /// Use [Invalidate.self] or [Invalidate.endpoint] for broad endpoint refresh,
  /// and [Invalidate.provider] for one generated provider. Legacy
  /// [Invalidate.all] / [Invalidate.family] entries target the current
  /// endpoint.
  final List<Invalidate> invalidate;

  /// Whether to patch local entity cache optimistically.
  final OptimisticPolicy optimistic;

  /// Automatic retry behavior for transient failures.
  ///
  /// Prefer [RetryPolicy.none] or supply [idempotencyKeyArg] when retries could
  /// duplicate creates.
  final RetryPolicy retry;

  /// How entity/list caches refresh after a successful mutation.
  final RefetchPolicy refetch;

  /// Declare mutations safe to replay (e.g. PUT-style updates). When false,
  /// aggressive retries can duplicate side effects—see generator diagnostics.
  final bool idempotent;

  /// Parameter name whose value is treated as an idempotency key for retries
  /// (must match a real parameter). Helps safe deduplication for creates.
  final String? idempotencyKeyArg;

  /// Hint for when UI may close a dialog after success; also exposed as
  /// `dialogPolicyAfter<MethodName>` on generated `Ref…Commands`. Does not call
  /// navigation APIs from generated code.
  final DialogPolicy closeDialog;

  const MutationCommand({
    required this.affects,
    this.idArg,
    this.idField = 'id',
    this.byIdMethod,
    this.invalidate = const [],
    this.optimistic = OptimisticPolicy.none,
    this.retry = RetryPolicy.connectionOnly,
    this.refetch = RefetchPolicy.byId,
    this.idempotent = false,
    this.idempotencyKeyArg,
    this.closeDialog = DialogPolicy.onSuccessOnly,
  });
}

/// Target generated providers to invalidate after a mutation succeeds.
///
/// Use inside [MutationCommand.invalidate]. Typed constructors take the
/// Serverpod endpoint class type:
///
/// ```dart
/// Invalidate.self(AdminEndpoint)
/// Invalidate.endpoint(UserEndpoint)
/// Invalidate.provider(UserEndpoint, 'listUsers')
/// Invalidate.providerFamily(UserEndpoint, 'getUserById', argFrom: 'userId')
/// ```
///
/// For [Invalidate.providerFamily], [argFrom] must name a parameter on the
/// **mutation** method; its runtime value is passed as the target provider's
/// family argument when the target provider has a single generated argument.
/// Use [Invalidate.provider] for broad invalidation of every family instance.
///
/// Legacy same-endpoint constructors remain supported:
///
/// ```dart
/// Invalidate.all('listUsers')
/// Invalidate.family('listChildren', argFrom: 'parentId')
/// ```
enum InvalidateKind {
  /// Invalidate one generated provider on an endpoint.
  provider,

  /// Invalidate all generated providers on a target endpoint.
  endpoint,

  /// Invalidate all generated providers on this endpoint.
  self,
}

@immutable
class Invalidate {
  /// Target endpoint class for typed invalidation constructors.
  final Type? endpoint;

  /// Target method name string (matches generated provider identifier).
  final String? provider;

  /// Mutation parameter name supplying the family argument for family
  /// providers.
  final String? argFrom;

  /// True when invalidating a `.family` provider.
  final bool family;

  /// What kind of target this invalidation describes.
  final InvalidateKind kind;

  /// Invalidate all generated providers on the same endpoint.
  ///
  /// The endpoint type is explicit so generated code can verify/refactor names
  /// without stringly typed endpoint lists.
  const Invalidate.self(this.endpoint)
      : provider = null,
        argFrom = null,
        family = false,
        kind = InvalidateKind.self;

  /// Invalidate all generated providers on [endpoint].
  const Invalidate.endpoint(this.endpoint)
      : provider = null,
        argFrom = null,
        family = false,
        kind = InvalidateKind.endpoint;

  /// Invalidate one generated provider on [endpoint].
  ///
  /// [provider] is the Serverpod endpoint method name. When [argFrom] is
  /// omitted, every family instance is invalidated. When [argFrom] is supplied,
  /// the generated hook tries to invalidate the exact single-argument provider
  /// instance using the mutation parameter with that name.
  const Invalidate.provider(this.endpoint, this.provider, {this.argFrom})
      : family = argFrom != null,
        kind = InvalidateKind.provider;

  /// Invalidate one generated family provider instance on [endpoint].
  ///
  /// [provider] is the Serverpod endpoint method name. [argFrom] names the
  /// mutation parameter whose runtime value should be used as the family
  /// argument.
  const Invalidate.providerFamily(
    this.endpoint,
    this.provider, {
    required this.argFrom,
  })  : family = true,
        kind = InvalidateKind.provider;

  /// Legacy same-endpoint broad provider invalidation.
  const Invalidate.all(this.provider)
      : endpoint = null,
        argFrom = null,
        family = false,
        kind = InvalidateKind.provider;

  /// Legacy same-endpoint exact family invalidation.
  const Invalidate.family(this.provider, {required this.argFrom})
      : endpoint = null,
        family = true,
        kind = InvalidateKind.provider;
}

/// Client-side string validation run **before** the generated mutation command
/// invokes the Serverpod client.
///
/// **Where:** place one or more `@ValidateString(...)` annotations on the same
/// endpoint **method** as [MutationCommand] (first parameter `Session session`).
/// Does **not** replace server-side validation.
///
/// [arg] must exactly match a Dart parameter name on that method. The generator
/// emits calls to `validateGenerated*` helpers from
/// `riverpod_for_serverpod_runtime`; failed checks throw at the call site on
/// the client.
@immutable
class ValidateString {
  /// Parameter name to validate (must match the method parameter).
  final String arg;

  /// Require non-empty after trim.
  final bool notEmpty;

  /// Minimum UTF-8 length (inclusive).
  final int? minLength;

  /// Maximum UTF-8 length (inclusive).
  final int? maxLength;

  /// Optional regular expression pattern string passed to generated validation.
  final String? pattern;

  const ValidateString({
    required this.arg,
    this.notEmpty = false,
    this.minLength,
    this.maxLength,
    this.pattern,
  });
}

/// Client-side numeric validation before the mutation client call.
///
/// Same placement as [ValidateString]: annotate the [MutationCommand] method
/// with `@ValidateNumber(...)`. [arg] must match a real parameter name. Emitted
/// checks use `riverpod_for_serverpod_runtime` helpers; they do not replace
/// server validation.
@immutable
class ValidateNumber {
  /// Parameter name to validate (must match the method parameter).
  final String arg;

  /// Minimum allowed value (inclusive).
  final num? min;

  /// Maximum allowed value (inclusive).
  final num? max;

  const ValidateNumber({
    required this.arg,
    this.min,
    this.max,
  });
}

/// Client-side list validation before the mutation client call.
///
/// Same placement as [ValidateString]: annotate the [MutationCommand] method;
/// [arg] names the list parameter exactly.
@immutable
class ValidateList {
  /// Parameter name to validate (must match the method parameter).
  final String arg;

  /// Require at least one element.
  final bool notEmpty;

  /// Minimum length (inclusive).
  final int? minLength;

  /// Maximum length (inclusive).
  final int? maxLength;

  const ValidateList({
    required this.arg,
    this.notEmpty = false,
    this.minLength,
    this.maxLength,
  });
}

/// Overrides default `cacheFor` duration on a generated **plain** read provider
/// (methods without [@CachedQuery]).
///
/// **Where:** Serverpod endpoint **methods** whose first parameter is
/// `Session session`. For `@CachedQuery` methods, use [CachedQuery.ttl] instead
/// (it drives both entity-index TTL and Riverpod keepAlive).
@immutable
class KeepAliveFor {
  /// Duration applied via generated `ref.cacheFor(value)`.
  final Duration value;

  const KeepAliveFor([this.value = const Duration(minutes: 3)]);
}

/// Legacy name for [KeepAliveFor].
@Deprecated('Use KeepAliveFor instead.')
class CacheTtl extends KeepAliveFor {
  const CacheTtl([super.value = const Duration(minutes: 3)]);
}

/// Overrides default timeout wrapping on generated endpoint calls.
///
/// **Where:** Serverpod endpoint **methods** with `Session` first. The
/// generator applies `.timeout(value)` (or equivalent) around the client
/// invocation as emitted.
@immutable
class Timeout {
  /// Timeout duration for the generated Future.
  final Duration value;

  const Timeout([this.value = const Duration(seconds: 30)]);
}

/// After this mutation succeeds, refresh generated providers for other
/// endpoints (and optionally the current one).
///
/// **Where:** Serverpod endpoint **methods** whose first parameter is
/// `Session session`.
///
/// **Codegen:** emits hooks so `Ref<TargetEndpoint>.updateAll(read)` runs after
/// success. Each entry in [endpoints] may be written as a short class stem like
/// `'UserEndpoint'` or already prefixed `'RefUserEndpoint'`; the generator
/// normalizes to `Ref`-prefixed names.
///
/// When [includeSelf] is false, the hook skips refreshing the current endpoint’s
/// generated `Ref` class (only [endpoints] and other configured targets run).
///
/// ```dart
/// @RefInvalidate(['UserEndpoint'])
/// Future<void> updateRole(Session session, int userId, String role) async {
///   ...
/// }
/// ```
@Deprecated(
    'Use MutationCommand.invalidate with Invalidate.self/endpoint/provider.')
@immutable
class RefInvalidate {
  /// Endpoint class names (`'BankEndpoint'`) or `Ref...` names to refresh.
  final List<String> endpoints;

  /// When false, generated invalidation does not include this endpoint’s own
  /// `updateAll`.
  final bool includeSelf;

  const RefInvalidate(this.endpoints, {this.includeSelf = true});
}

/// Skips code generation for an endpoint class or a single method.
///
/// **Where:** place on a Serverpod `Endpoint` subclass to omit the whole class,
/// or on individual methods to omit just those units (no provider / manifest
/// entries for skipped items).
///
/// Use when a method would otherwise warn as mutation-like or when you handle
/// Riverpod wiring manually.
@immutable
class DoNotGenerate {
  const DoNotGenerate();
}
