import 'package:riverpod_for_serverpod_generator/src/types.dart';

enum ManifestDiagnosticSeverity {
  warning,
  error,
}

class ManifestDiagnostic {
  final ManifestDiagnosticSeverity severity;
  final String endpoint;
  final String method;
  final String code;
  final String message;

  const ManifestDiagnostic({
    required this.severity,
    required this.endpoint,
    required this.method,
    required this.code,
    required this.message,
  });

  String get displayMessage => '[$code] $endpoint.$method: $message';
}

List<ManifestDiagnostic> validateEndpointManifest(
  EndpointManifestMeta manifest, {
  Map<String, Set<String>> protocolFields = const {},
}) {
  final diagnostics = <ManifestDiagnostic>[];
  for (final endpoint in manifest.endpoints) {
    for (final method in endpoint.methods) {
      diagnostics.addAll(
        _validateMethod(endpoint.name, method, protocolFields),
      );
    }
  }
  diagnostics.addAll(_validateDataKindConflicts(manifest));
  return diagnostics;
}

List<ManifestDiagnostic> _validateMethod(
  String endpoint,
  MethodManifestEntry method,
  Map<String, Set<String>> protocolFields,
) {
  final diagnostics = <ManifestDiagnostic>[];
  final cachedQuery = method.cachedQuery;
  final mutation = method.mutationCommand;

  if (cachedQuery != null && mutation != null) {
    diagnostics.add(
      _diagnostic(
        endpoint,
        method,
        'conflicting_annotations',
        'Use either @CachedQuery or @MutationCommand, not both.',
        severity: ManifestDiagnosticSeverity.error,
      ),
    );
  }

  if (cachedQuery != null) {
    diagnostics.addAll(_validateCachedQuery(endpoint, method, cachedQuery));
    diagnostics.addAll(
      _validateIdField(
        endpoint,
        method,
        modelName: cachedQuery.entity,
        idField: cachedQuery.idField,
        protocolFields: protocolFields,
      ),
    );
    diagnostics.addAll(_validateNotCachedSecret(endpoint, method, cachedQuery));
  }

  if (mutation != null) {
    diagnostics.addAll(_validateMutation(endpoint, method, mutation));
    diagnostics.addAll(
      _validateIdField(
        endpoint,
        method,
        modelName: mutation.affects,
        idField: mutation.idField,
        protocolFields: protocolFields,
      ),
    );
  } else if (cachedQuery == null && _looksLikeMutationName(method.name)) {
    diagnostics.add(
      _diagnostic(
        endpoint,
        method,
        'mutation_like_method_missing_annotation',
        'Method name looks like a mutation. Add @MutationCommand or @DoNotGenerate if this should not be generated as a read provider.',
      ),
    );
  }

  diagnostics.addAll(_validateParameterReferences(endpoint, method));

  return diagnostics;
}

List<ManifestDiagnostic> _validateCachedQuery(
  String endpoint,
  MethodManifestEntry method,
  CachedQueryMeta cachedQuery,
) {
  final diagnostics = <ManifestDiagnostic>[];
  final returnType = _unwrapFuture(method.returnType);

  if (!_isSupportedCachedReturnType(returnType)) {
    diagnostics.add(
      _diagnostic(
        endpoint,
        method,
        'unsupported_cached_return_type',
        'V1 cached queries support T, T?, and List<T>. Found $returnType.',
      ),
    );
  }

  final maxItems = cachedQuery.maxItems;
  if (maxItems != null) {
    if (maxItems < 1) {
      diagnostics.add(
        _diagnostic(
          endpoint,
          method,
          'invalid_cache_max_items',
          'maxItems must be at least 1.',
          severity: ManifestDiagnosticSeverity.error,
        ),
      );
    } else if (maxItems < 10) {
      diagnostics.add(
        _diagnostic(
          endpoint,
          method,
          'small_cache_max_items',
          'maxItems is very small and may evict useful data too aggressively.',
        ),
      );
    }
  }

  if (cachedQuery.cacheVersion < 1) {
    diagnostics.add(
      _diagnostic(
        endpoint,
        method,
        'invalid_cache_version',
        'cacheVersion must be at least 1.',
        severity: ManifestDiagnosticSeverity.error,
      ),
    );
  }

  diagnostics.addAll(_validateCacheDataKind(endpoint, method, cachedQuery));

  if (cachedQuery.reportStale && !cachedQuery.backgroundRefresh) {
    diagnostics.add(
      _diagnostic(
        endpoint,
        method,
        'report_stale_requires_background_refresh',
        'reportStale needs backgroundRefresh so a stale hit can refresh '
            'and clear staleCacheWarningProvider. A one-shot FutureProvider '
            'would leave the count stuck.',
      ),
    );
  }

  return diagnostics;
}

const _knownCacheDataKinds = {
  'CacheDataKind.shared',
  'CacheDataKind.userPrivate',
  'CacheDataKind.encrypted',
};

List<ManifestDiagnostic> _validateCacheDataKind(
  String endpoint,
  MethodManifestEntry method,
  CachedQueryMeta cachedQuery,
) {
  switch (cachedQuery.dataKind) {
    case 'INVALID_secure_argument':
      return [
        _diagnostic(
          endpoint,
          method,
          'secure_argument_removed',
          'CachedQuery.secure was removed. Use dataKind: CacheDataKind.shared, '
              'CacheDataKind.userPrivate, or CacheDataKind.encrypted. '
              'userPrivate is not encryption.',
          severity: ManifestDiagnosticSeverity.error,
        ),
      ];
    case 'CacheDataKind.userPrivate':
      return [
        _diagnostic(
          endpoint,
          method,
          'user_private_cached_query_requires_override',
          'dataKind: CacheDataKind.userPrivate selects '
              'generatedUserPrivateCacheStorageProvider; it is not encryption. '
              'Override it with openHiveUserPrivateGeneratedKeyValueStorage and '
              'bindGeneratedUserCache. Clear the user namespace on logout. '
              'Keep the shared catalog on generatedSharedCacheStorageProvider.',
        ),
      ];
    case 'CacheDataKind.encrypted':
      return [
        _diagnostic(
          endpoint,
          method,
          'encrypted_cached_query_requires_override',
          'dataKind: CacheDataKind.encrypted selects '
              'generatedEncryptedCacheStorageProvider; the default is still '
              'in-memory. Override it with openHiveEncryptedGeneratedKeyValueStorage '
              '(32-byte platform key, not the session token) and bindGeneratedUserCache. '
              'Persist mutation retries on that encrypted KV. Do not cache tokens or passwords.',
        ),
      ];
    default:
      if (_knownCacheDataKinds.contains(cachedQuery.dataKind)) {
        return const [];
      }
      return [
        _diagnostic(
          endpoint,
          method,
          'unknown_cache_data_kind',
          'Unknown dataKind ${cachedQuery.dataKind}. Use CacheDataKind.shared, '
              'CacheDataKind.userPrivate, or CacheDataKind.encrypted.',
          severity: ManifestDiagnosticSeverity.error,
        ),
      ];
  }
}

List<ManifestDiagnostic> _validateIdField(
  String endpoint,
  MethodManifestEntry method, {
  required String modelName,
  required String idField,
  required Map<String, Set<String>> protocolFields,
}) {
  final field = idField.trim();
  if (field.isEmpty) {
    return [
      _diagnostic(
        endpoint,
        method,
        'missing_id_field',
        'idField is empty for $modelName.',
        severity: ManifestDiagnosticSeverity.error,
      ),
    ];
  }
  final fields = protocolFields[modelName];
  if (fields == null || fields.contains(field)) return const [];
  return [
    _diagnostic(
      endpoint,
      method,
      'missing_id_field',
      'idField "$field" is not a field of $modelName.',
      severity: ManifestDiagnosticSeverity.error,
    ),
  ];
}

/// Tokens, passwords, TOTP, session cookies, and recovery codes.
///
/// Matches whole camel-case words only. A bare `Session` or `User` is silent.
bool _looksLikeCachedSecret(String name) {
  final parts = name
      .split(RegExp(r'[^A-Za-z0-9]+'))
      .expand((chunk) => chunk.split(RegExp(r'(?=[A-Z])')))
      .map((part) => part.toLowerCase())
      .where((part) => part.isNotEmpty)
      .toSet();
  if (parts.isEmpty) return false;
  const secretWords = {
    'password',
    'passwords',
    'token',
    'tokens',
    'totp',
    'otp',
  };
  if (parts.any(secretWords.contains)) return true;
  if (parts.contains('session') && parts.contains('cookie')) return true;
  if (parts.contains('recovery') && parts.contains('code')) return true;
  if (parts.contains('api') && parts.contains('key')) return true;
  return false;
}

List<ManifestDiagnostic> _validateNotCachedSecret(
  String endpoint,
  MethodManifestEntry method,
  CachedQueryMeta cachedQuery,
) {
  final hit = _looksLikeCachedSecret(cachedQuery.entity)
      ? cachedQuery.entity
      : _looksLikeCachedSecret(method.name)
          ? method.name
          : null;
  if (hit == null) return const [];
  return [
    _diagnostic(
      endpoint,
      method,
      'cached_secret',
      'Do not cache tokens, passwords, TOTP, session cookies, or recovery '
          'codes. "$hit" looks like a secret.',
    ),
  ];
}

List<ManifestDiagnostic> _validateDataKindConflicts(
  EndpointManifestMeta manifest,
) {
  final firstKindByEntity = <String, String>{};
  final diagnostics = <ManifestDiagnostic>[];
  for (final endpoint in manifest.endpoints) {
    for (final method in endpoint.methods) {
      final cachedQuery = method.cachedQuery;
      if (cachedQuery == null) continue;
      final existing = firstKindByEntity[cachedQuery.entity];
      if (existing == null) {
        firstKindByEntity[cachedQuery.entity] = cachedQuery.dataKind;
        continue;
      }
      if (existing == cachedQuery.dataKind) continue;
      diagnostics.add(
        _diagnostic(
          endpoint.name,
          method,
          'cached_query_data_kind_conflict',
          'Entity ${cachedQuery.entity} is cached as both $existing and '
              '${cachedQuery.dataKind}. One entity type must use one CacheDataKind.',
          severity: ManifestDiagnosticSeverity.error,
        ),
      );
    }
  }
  return diagnostics;
}

List<ManifestDiagnostic> _validateMutation(
  String endpoint,
  MethodManifestEntry method,
  MutationCommandMeta mutation,
) {
  final diagnostics = <ManifestDiagnostic>[];

  if (mutation.retry != 'RetryPolicy.none' && !mutation.idempotent) {
    diagnostics.add(
      _diagnostic(
        endpoint,
        method,
        'retry_requires_idempotent',
        'Automatic retry should only be enabled when idempotent is true.',
      ),
    );
  }

  if (mutation.idempotencyKeyArg != null && !mutation.idempotent) {
    diagnostics.add(
      _diagnostic(
        endpoint,
        method,
        'idempotency_key_without_idempotent',
        'idempotencyKeyArg is ignored unless idempotent is true.',
      ),
    );
  }

  if (mutation.retry != 'RetryPolicy.none' &&
      mutation.idempotent &&
      mutation.idempotencyKeyArg == null &&
      _looksLikeCreateMutationName(method.name)) {
    diagnostics.add(
      _diagnostic(
        endpoint,
        method,
        'create_retry_requires_idempotency_key',
        'Create-like mutations with retry enabled should declare idempotencyKeyArg to avoid duplicate creates after connection loss.',
      ),
    );
  }

  final returnType = _unwrapFuture(method.returnType);
  if (returnType == 'bool' &&
      mutation.refetch == 'RefetchPolicy.byId' &&
      mutation.byIdMethod == null) {
    diagnostics.add(
      _diagnostic(
        endpoint,
        method,
        'bool_mutation_requires_by_id',
        'Bool-returning mutations need byIdMethod when refetch is byId.',
      ),
    );
  }

  return diagnostics;
}

List<ManifestDiagnostic> _validateParameterReferences(
  String endpoint,
  MethodManifestEntry method,
) {
  final diagnostics = <ManifestDiagnostic>[];
  final paramNames = {
    for (final p in method.positionalParams) p.name,
    for (final p in method.namedParams) p.name,
  };

  void requireParam(String annotation, String field, String? arg) {
    if (arg == null || paramNames.contains(arg)) return;
    diagnostics.add(
      _diagnostic(
        endpoint,
        method,
        'missing_annotation_parameter',
        '$annotation.$field references "$arg", but no method parameter has that name.',
        severity: ManifestDiagnosticSeverity.error,
      ),
    );
  }

  final mutation = method.mutationCommand;
  if (mutation != null) {
    requireParam('@MutationCommand', 'idArg', mutation.idArg);
    requireParam(
      '@MutationCommand',
      'idempotencyKeyArg',
      mutation.idempotencyKeyArg,
    );
    for (final invalidate in mutation.invalidate) {
      requireParam('Invalidate.family', 'argFrom', invalidate.argFrom);
    }
  }

  for (final validation in method.validateStrings) {
    requireParam('@ValidateString', 'arg', validation.arg);
  }
  for (final validation in method.validateNumbers) {
    requireParam('@ValidateNumber', 'arg', validation.arg);
  }
  for (final validation in method.validateLists) {
    requireParam('@ValidateList', 'arg', validation.arg);
  }

  return diagnostics;
}

ManifestDiagnostic _diagnostic(
  String endpoint,
  MethodManifestEntry method,
  String code,
  String message, {
  ManifestDiagnosticSeverity severity = ManifestDiagnosticSeverity.warning,
}) {
  return ManifestDiagnostic(
    severity: severity,
    endpoint: endpoint,
    method: method.name,
    code: code,
    message: message,
  );
}

String _unwrapFuture(String raw) {
  final trimmed = raw.trim();
  return trimmed.startsWith('Future<') && trimmed.endsWith('>')
      ? trimmed.substring(7, trimmed.length - 1)
      : trimmed;
}

bool _isSupportedCachedReturnType(String returnType) {
  final trimmed = returnType.trim();
  if (trimmed.startsWith('List<') && trimmed.endsWith('>')) return true;
  if (trimmed.startsWith('Map<')) return false;
  if (trimmed.startsWith('Page<')) return false;
  if (trimmed.contains('<') && !trimmed.startsWith('List<')) return false;
  return true;
}

bool _looksLikeMutationName(String methodName) {
  final normalized = methodName.trim();
  if (normalized.isEmpty) return false;

  const prefixes = [
    'add',
    'archive',
    'assign',
    'change',
    'create',
    'delete',
    'insert',
    'patch',
    'publish',
    'remove',
    'restore',
    'save',
    'set',
    'submit',
    'unarchive',
    'update',
    'upsert',
  ];

  return prefixes.any((prefix) => normalized.startsWith(prefix));
}

bool _looksLikeCreateMutationName(String methodName) {
  final normalized = methodName.trim();
  if (normalized.isEmpty) return false;

  const prefixes = [
    'add',
    'create',
    'insert',
    'submit',
  ];

  return prefixes.any((prefix) => normalized.startsWith(prefix));
}
