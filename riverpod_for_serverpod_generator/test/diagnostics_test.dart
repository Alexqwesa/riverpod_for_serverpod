import 'package:riverpod_for_serverpod_generator/src/diagnostics.dart';
import 'package:riverpod_for_serverpod_generator/src/types.dart';
import 'package:test/test.dart';

void main() {
  group('validateEndpointManifest', () {
    test('reports conflicting query and mutation annotations', () {
      const manifest = EndpointManifestMeta([
        EndpointManifestEntry(
          name: 'AdminEndpoint',
          methods: [
            MethodManifestEntry(
              name: 'bad',
              returnType: 'Future<UserSummary>',
              positionalParams: [],
              namedParams: [],
              cachedQuery: CachedQueryMeta(entity: 'UserSummary'),
              mutationCommand: MutationCommandMeta(affects: 'UserSummary'),
            ),
          ],
        ),
      ]);

      final diagnostics = validateEndpointManifest(manifest);

      expect(
          diagnostics.map((d) => d.code), contains('conflicting_annotations'));
      expect(diagnostics.first.severity, ManifestDiagnosticSeverity.error);
      expect(diagnostics.first.displayMessage, contains('AdminEndpoint.bad'));
    });

    test(
        'reports unsupported cached query return types and invalid cache config',
        () {
      const manifest = EndpointManifestMeta([
        EndpointManifestEntry(
          name: 'IssueEndpoint',
          methods: [
            MethodManifestEntry(
              name: 'pagedIssues',
              returnType: 'Future<Page<Issue>>',
              positionalParams: [],
              namedParams: [],
              cachedQuery: CachedQueryMeta(
                entity: 'Issue',
                maxItems: 0,
                cacheVersion: 0,
              ),
            ),
          ],
        ),
      ]);

      final codes = validateEndpointManifest(manifest).map((d) => d.code);

      expect(codes, contains('unsupported_cached_return_type'));
      expect(codes, contains('invalid_cache_max_items'));
      expect(codes, contains('invalid_cache_version'));
    });

    test('warns when cached query uses user-private storage', () {
      const manifest = EndpointManifestMeta([
        EndpointManifestEntry(
          name: 'AdminEndpoint',
          methods: [
            MethodManifestEntry(
              name: 'myNotes',
              returnType: 'Future<List<Note>>',
              positionalParams: [],
              namedParams: [],
              cachedQuery: CachedQueryMeta(
                entity: 'Note',
                dataKind: 'CacheDataKind.userPrivate',
              ),
            ),
          ],
        ),
      ]);

      final diagnostics = validateEndpointManifest(manifest);
      expect(
        diagnostics.map((d) => d.code),
        contains('user_private_cached_query_requires_override'),
      );
    });

    test('warns when cached query uses encrypted storage', () {
      const manifest = EndpointManifestMeta([
        EndpointManifestEntry(
          name: 'AdminEndpoint',
          methods: [
            MethodManifestEntry(
              name: 'secretList',
              returnType: 'Future<List<UserSummary>>',
              positionalParams: [],
              namedParams: [],
              cachedQuery: CachedQueryMeta(
                entity: 'UserSummary',
                dataKind: 'CacheDataKind.encrypted',
              ),
            ),
          ],
        ),
      ]);

      final diagnostics = validateEndpointManifest(manifest);
      expect(
        diagnostics.map((d) => d.code),
        contains('encrypted_cached_query_requires_override'),
      );
    });

    test('errors when CachedQuery still uses removed secure argument', () {
      const manifest = EndpointManifestMeta([
        EndpointManifestEntry(
          name: 'AdminEndpoint',
          methods: [
            MethodManifestEntry(
              name: 'legacy',
              returnType: 'Future<List<UserSummary>>',
              positionalParams: [],
              namedParams: [],
              cachedQuery: CachedQueryMeta(
                entity: 'UserSummary',
                dataKind: 'INVALID_secure_argument',
              ),
            ),
          ],
        ),
      ]);

      final diagnostics = validateEndpointManifest(manifest);
      expect(
        diagnostics.map((d) => d.code),
        contains('secure_argument_removed'),
      );
    });

    test('errors when the same entity uses two data kinds', () {
      const manifest = EndpointManifestMeta([
        EndpointManifestEntry(
          name: 'AdminEndpoint',
          methods: [
            MethodManifestEntry(
              name: 'listShared',
              returnType: 'Future<List<Note>>',
              positionalParams: [],
              namedParams: [],
              cachedQuery: CachedQueryMeta(
                entity: 'Note',
                dataKind: 'CacheDataKind.shared',
              ),
            ),
            MethodManifestEntry(
              name: 'listPrivate',
              returnType: 'Future<List<Note>>',
              positionalParams: [],
              namedParams: [],
              cachedQuery: CachedQueryMeta(
                entity: 'Note',
                dataKind: 'CacheDataKind.userPrivate',
              ),
            ),
          ],
        ),
      ]);

      final diagnostics = validateEndpointManifest(manifest);
      expect(
        diagnostics.map((d) => d.code),
        contains('cached_query_data_kind_conflict'),
      );
    });

    test('reports mutation retry and bool refetch risks', () {
      const manifest = EndpointManifestMeta([
        EndpointManifestEntry(
          name: 'AdminEndpoint',
          methods: [
            MethodManifestEntry(
              name: 'updateRole',
              returnType: 'Future<bool>',
              positionalParams: [],
              namedParams: [],
              mutationCommand: MutationCommandMeta(
                affects: 'UserSummary',
                retry: 'RetryPolicy.connectionOnly',
                idempotent: false,
                idempotencyKeyArg: 'clientRequestId',
                refetch: 'RefetchPolicy.byId',
              ),
            ),
          ],
        ),
      ]);

      final codes = validateEndpointManifest(manifest).map((d) => d.code);

      expect(codes, contains('retry_requires_idempotent'));
      expect(codes, contains('idempotency_key_without_idempotent'));
      expect(codes, contains('bool_mutation_requires_by_id'));
    });

    test('warns when create retry has no idempotency key', () {
      const manifest = EndpointManifestMeta([
        EndpointManifestEntry(
          name: 'IssueEndpoint',
          methods: [
            MethodManifestEntry(
              name: 'createIssue',
              returnType: 'Future<Issue>',
              positionalParams: [],
              namedParams: [
                MyParamMeta('clientRequestId', 'String', null),
              ],
              mutationCommand: MutationCommandMeta(
                affects: 'Issue',
                retry: 'RetryPolicy.connectionOnly',
                idempotent: true,
                refetch: 'RefetchPolicy.none',
              ),
            ),
          ],
        ),
      ]);

      final diagnostics = validateEndpointManifest(manifest);

      expect(
        diagnostics.map((d) => d.code),
        contains('create_retry_requires_idempotency_key'),
      );
      expect(diagnostics.single.severity, ManifestDiagnosticSeverity.warning);
    });

    test('accepts create mutation retry with idempotency key', () {
      const manifest = EndpointManifestMeta([
        EndpointManifestEntry(
          name: 'IssueEndpoint',
          methods: [
            MethodManifestEntry(
              name: 'createIssue',
              returnType: 'Future<Issue>',
              positionalParams: [],
              namedParams: [
                MyParamMeta('clientRequestId', 'String', null),
              ],
              mutationCommand: MutationCommandMeta(
                affects: 'Issue',
                retry: 'RetryPolicy.connectionOnly',
                idempotent: true,
                idempotencyKeyArg: 'clientRequestId',
                refetch: 'RefetchPolicy.none',
              ),
            ),
            MethodManifestEntry(
              name: 'addIssueDraft',
              returnType: 'Future<Issue>',
              positionalParams: [],
              namedParams: [],
              mutationCommand: MutationCommandMeta(
                affects: 'Issue',
                retry: 'RetryPolicy.none',
                idempotent: false,
                refetch: 'RefetchPolicy.none',
              ),
            ),
          ],
        ),
      ]);

      expect(validateEndpointManifest(manifest), isEmpty);
    });

    test('warns when mutation-like method has no MutationCommand', () {
      const manifest = EndpointManifestMeta([
        EndpointManifestEntry(
          name: 'AdminEndpoint',
          methods: [
            MethodManifestEntry(
              name: 'updateRole',
              returnType: 'Future<void>',
              positionalParams: [],
              namedParams: [],
            ),
          ],
        ),
      ]);

      final diagnostics = validateEndpointManifest(manifest);

      expect(
        diagnostics.map((d) => d.code),
        contains('mutation_like_method_missing_annotation'),
      );
      expect(diagnostics.single.severity, ManifestDiagnosticSeverity.warning);
    });

    test('does not warn for explicitly annotated mutation-like methods', () {
      const manifest = EndpointManifestMeta([
        EndpointManifestEntry(
          name: 'AdminEndpoint',
          methods: [
            MethodManifestEntry(
              name: 'updateRole',
              returnType: 'Future<void>',
              positionalParams: [],
              namedParams: [],
              mutationCommand: MutationCommandMeta(
                affects: 'UserSummary',
                retry: 'RetryPolicy.none',
              ),
            ),
            MethodManifestEntry(
              name: 'setRoleOptions',
              returnType: 'Future<List<Role>>',
              positionalParams: [],
              namedParams: [],
              cachedQuery: CachedQueryMeta(entity: 'Role'),
            ),
          ],
        ),
      ]);

      expect(validateEndpointManifest(manifest), isEmpty);
    });

    test('errors when annotation arguments reference missing parameters', () {
      const manifest = EndpointManifestMeta([
        EndpointManifestEntry(
          name: 'AdminEndpoint',
          methods: [
            MethodManifestEntry(
              name: 'updateRole',
              returnType: 'Future<void>',
              positionalParams: [
                MyParamMeta('userId', 'int', null),
              ],
              namedParams: [],
              mutationCommand: MutationCommandMeta(
                affects: 'UserSummary',
                idArg: 'missingId',
                idempotencyKeyArg: 'missingRequestId',
                idempotent: true,
                retry: 'RetryPolicy.none',
                invalidate: [
                  InvalidateMeta.family(
                    'getUserSummaryById',
                    argFrom: 'missingInvalidateArg',
                  ),
                ],
              ),
              validateStrings: [
                ValidateStringMeta(arg: 'missingString'),
              ],
              validateNumbers: [
                ValidateNumberMeta(arg: 'missingNumber'),
              ],
              validateLists: [
                ValidateListMeta(arg: 'missingList'),
              ],
            ),
          ],
        ),
      ]);

      final diagnostics = validateEndpointManifest(manifest);

      expect(
        diagnostics.map((d) => d.code),
        everyElement('missing_annotation_parameter'),
      );
      expect(diagnostics, hasLength(6));
      expect(
        diagnostics.map((d) => d.severity),
        everyElement(ManifestDiagnosticSeverity.error),
      );
    });

    test('accepts annotation arguments that reference existing parameters', () {
      const manifest = EndpointManifestMeta([
        EndpointManifestEntry(
          name: 'AdminEndpoint',
          methods: [
            MethodManifestEntry(
              name: 'updateRole',
              returnType: 'Future<void>',
              positionalParams: [
                MyParamMeta('userId', 'int', null),
              ],
              namedParams: [
                MyParamMeta('roleName', 'String', null),
                MyParamMeta('clientRequestId', 'String', null),
              ],
              mutationCommand: MutationCommandMeta(
                affects: 'UserSummary',
                idArg: 'userId',
                idempotencyKeyArg: 'clientRequestId',
                idempotent: true,
                retry: 'RetryPolicy.none',
                invalidate: [
                  InvalidateMeta.family(
                    'getUserSummaryById',
                    argFrom: 'userId',
                  ),
                ],
              ),
              validateStrings: [
                ValidateStringMeta(arg: 'roleName'),
              ],
            ),
          ],
        ),
      ]);

      expect(validateEndpointManifest(manifest), isEmpty);
    });

    test('accepts supported safe cached query and mutation metadata', () {
      const manifest = EndpointManifestMeta([
        EndpointManifestEntry(
          name: 'IssueEndpoint',
          methods: [
            MethodManifestEntry(
              name: 'listIssues',
              returnType: 'Future<List<Issue>>',
              positionalParams: [],
              namedParams: [],
              cachedQuery: CachedQueryMeta(entity: 'Issue'),
            ),
            MethodManifestEntry(
              name: 'updateIssue',
              returnType: 'Future<Issue>',
              positionalParams: [],
              namedParams: [],
              mutationCommand: MutationCommandMeta(
                affects: 'Issue',
                retry: 'RetryPolicy.connectionOnly',
                idempotent: true,
              ),
            ),
          ],
        ),
      ]);

      expect(validateEndpointManifest(manifest), isEmpty);
    });

    test('missing idField on a known protocol model fails generation', () {
      const manifest = EndpointManifestMeta([
        EndpointManifestEntry(
          name: 'SelectorEndpoint',
          methods: [
            MethodManifestEntry(
              name: 'listSnapshots',
              returnType: 'Future<List<SelectionSnapshot>>',
              positionalParams: [],
              namedParams: [],
              cachedQuery: CachedQueryMeta(
                entity: 'SelectionSnapshot',
                idField: 'id',
              ),
            ),
            MethodManifestEntry(
              name: 'saveSnapshot',
              returnType: 'Future<SelectionSnapshot>',
              positionalParams: [],
              namedParams: [],
              mutationCommand: MutationCommandMeta(
                affects: 'SelectionSnapshot',
                idField: 'id',
              ),
            ),
          ],
        ),
      ]);

      final diagnostics = validateEndpointManifest(
        manifest,
        protocolFields: const {
          'SelectionSnapshot': {'parentId', 'selectedChildIds'},
        },
      );

      expect(
        diagnostics.where((d) => d.code == 'missing_id_field'),
        hasLength(2),
      );
      expect(diagnostics.first.severity, ManifestDiagnosticSeverity.error);
      expect(
        diagnostics.first.displayMessage,
        contains('idField "id" is not a field of SelectionSnapshot'),
      );
    });

    test('known protocol model with the id field is silent', () {
      const manifest = EndpointManifestMeta([
        EndpointManifestEntry(
          name: 'SelectorEndpoint',
          methods: [
            MethodManifestEntry(
              name: 'listSnapshots',
              returnType: 'Future<List<SelectionSnapshot>>',
              positionalParams: [],
              namedParams: [],
              cachedQuery: CachedQueryMeta(
                entity: 'SelectionSnapshot',
                idField: 'parentId',
              ),
            ),
          ],
        ),
      ]);

      expect(
        validateEndpointManifest(
          manifest,
          protocolFields: const {
            'SelectionSnapshot': {'parentId', 'selectedChildIds'},
          },
        ),
        isEmpty,
      );
    });

    test('unknown model skips the idField check', () {
      const manifest = EndpointManifestMeta([
        EndpointManifestEntry(
          name: 'IssueEndpoint',
          methods: [
            MethodManifestEntry(
              name: 'listIssues',
              returnType: 'Future<List<Issue>>',
              positionalParams: [],
              namedParams: [],
              cachedQuery: CachedQueryMeta(entity: 'Issue', idField: 'key'),
            ),
          ],
        ),
      ]);

      expect(
        validateEndpointManifest(
          manifest,
          protocolFields: const {
            'ParentSummary': {'id', 'title'},
          },
        ),
        isEmpty,
      );
    });

    test('empty idField fails even when the model is unknown', () {
      const manifest = EndpointManifestMeta([
        EndpointManifestEntry(
          name: 'IssueEndpoint',
          methods: [
            MethodManifestEntry(
              name: 'listIssues',
              returnType: 'Future<List<Issue>>',
              positionalParams: [],
              namedParams: [],
              cachedQuery: CachedQueryMeta(entity: 'Issue', idField: ' '),
            ),
          ],
        ),
      ]);

      final diagnostics = validateEndpointManifest(manifest);
      expect(diagnostics.single.code, 'missing_id_field');
      expect(diagnostics.single.severity, ManifestDiagnosticSeverity.error);
    });

    test('secret-like cached query names warn once', () {
      const manifest = EndpointManifestMeta([
        EndpointManifestEntry(
          name: 'AuthEndpoint',
          methods: [
            MethodManifestEntry(
              name: 'listAccessTokens',
              returnType: 'Future<List<AccessToken>>',
              positionalParams: [],
              namedParams: [],
              cachedQuery: CachedQueryMeta(entity: 'AccessToken'),
            ),
            MethodManifestEntry(
              name: 'currentSessionCookie',
              returnType: 'Future<SessionCookie?>',
              positionalParams: [],
              namedParams: [],
              cachedQuery: CachedQueryMeta(entity: 'SessionCookie'),
            ),
            MethodManifestEntry(
              name: 'recoveryCodes',
              returnType: 'Future<List<RecoveryCode>>',
              positionalParams: [],
              namedParams: [],
              cachedQuery: CachedQueryMeta(entity: 'RecoveryCode'),
            ),
            MethodManifestEntry(
              name: 'apiKeys',
              returnType: 'Future<List<ApiKey>>',
              positionalParams: [],
              namedParams: [],
              cachedQuery: CachedQueryMeta(entity: 'ApiKey'),
            ),
            MethodManifestEntry(
              name: 'totpSecret',
              returnType: 'Future<TotpSecret?>',
              positionalParams: [],
              namedParams: [],
              cachedQuery: CachedQueryMeta(entity: 'TotpSecret'),
            ),
            MethodManifestEntry(
              name: 'listSessions',
              returnType: 'Future<List<UserSession>>',
              positionalParams: [],
              namedParams: [],
              cachedQuery: CachedQueryMeta(entity: 'UserSession'),
            ),
          ],
        ),
      ]);

      final diagnostics = validateEndpointManifest(manifest);
      final secret = diagnostics.where((d) => d.code == 'cached_secret');
      expect(secret, hasLength(5));
      expect(
          secret.every((d) => d.severity == ManifestDiagnosticSeverity.warning),
          isTrue);
      expect(
        diagnostics.map((d) => d.method),
        isNot(contains('listSessions')),
      );
    });

    test('reportStale without background refresh warns', () {
      const manifest = EndpointManifestMeta([
        EndpointManifestEntry(
          name: 'IssueEndpoint',
          methods: [
            MethodManifestEntry(
              name: 'listIssues',
              returnType: 'Future<List<Issue>>',
              positionalParams: [],
              namedParams: [],
              cachedQuery: CachedQueryMeta(
                entity: 'Issue',
                backgroundRefresh: false,
                reportStale: true,
              ),
            ),
          ],
        ),
      ]);

      final diagnostics = validateEndpointManifest(manifest);
      expect(
        diagnostics.single.code,
        'report_stale_requires_background_refresh',
      );
      expect(
        diagnostics.single.severity,
        ManifestDiagnosticSeverity.warning,
      );
    });
  });
}
