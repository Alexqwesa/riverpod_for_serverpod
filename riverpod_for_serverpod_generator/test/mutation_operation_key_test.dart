import 'package:riverpod_for_serverpod_generator/src/generation/riverpod_generator.dart';
import 'package:riverpod_for_serverpod_generator/src/model/endpoint_meta.dart';
import 'package:riverpod_for_serverpod_generator/src/model/endpoint_source.dart';
import 'package:riverpod_for_serverpod_generator/src/mutation_operation_key.dart';
import 'package:riverpod_for_serverpod_generator/src/mutation_replay_args.dart';
import 'package:riverpod_for_serverpod_generator/src/types.dart';
import 'package:test/test.dart';

void main() {
  group('mutationOperationKey', () {
    test('qualifies root endpoints with project:', () {
      expect(
        mutationOperationKey(
          endpointClassName: 'UserEndpoint',
          methodName: 'syncUsers',
        ),
        'project:UserEndpoint.syncUsers',
      );
    });

    test('includes module nickname so class+method pairs do not collide', () {
      expect(
        mutationOperationKey(
          endpointClassName: 'UserEndpoint',
          methodName: 'syncUsers',
          moduleNickname: 'identity',
        ),
        'module:identity:UserEndpoint.syncUsers',
      );
      expect(
        mutationOperationKey(
          endpointClassName: 'UserEndpoint',
          methodName: 'syncUsers',
          moduleNickname: 'billing',
        ),
        'module:billing:UserEndpoint.syncUsers',
      );
    });
  });

  group('decodeMutationRetryArgExpression', () {
    test('round-trips scalars, nulls, dates, typed lists, and models', () {
      expect(
        decodeMutationRetryArgExpression(const MyParamMeta('n', 'int', null)),
        "(args[r'n'] as num).toInt()",
      );
      expect(
        decodeMutationRetryArgExpression(const MyParamMeta('n', 'int?', null)),
        "args[r'n'] != null ? (args[r'n']! as num).toInt() : null",
      );
      expect(
        decodeMutationRetryArgExpression(
          const MyParamMeta('dueAt', 'DateTime', null),
        ),
        "DateTime.parse(args[r'dueAt'] as String)",
      );
      expect(
        decodeMutationRetryArgExpression(
          const MyParamMeta('dueAt', 'DateTime?', null),
        ),
        "args[r'dueAt'] != null ? DateTime.parse(args[r'dueAt']! as String) : null",
      );
      expect(
        decodeMutationRetryArgExpression(
          const MyParamMeta('tags', 'List<String>', null),
        ),
        "[for (final e in args[r'tags'] as List) e as String]",
      );
      expect(
        decodeMutationRetryArgExpression(
          const MyParamMeta('row', 'StaffTask', null),
        ),
        "StaffTask.fromJson(Map<String, Object?>.from(args[r'row'] as Map))",
      );
    });
  });

  test('replay bootstrap registers module-qualified operation keys', () {
    MyMethodMeta syncUsers() => MyMethodMeta(
          'syncUsers',
          'Future<void>',
          [MyParamMeta('userId', 'int', null)],
          [MyParamMeta('target', 'String', null)],
          true,
          true,
          innerProviderName: 'RefUserEndpoint',
          mutationCommand: const MutationCommandMeta(
            affects: 'User',
            idArg: 'userId',
            idempotent: true,
            retry: 'RetryPolicy.connectionOnly',
          ),
        );

    EndpointSource module(String nickname) => EndpointSource(
          kind: EndpointOwnerKind.module,
          serverPackage: '${nickname}_server',
          clientPackage: '${nickname}_client',
          serverRoot: Uri.parse('file:///tmp/${nickname}_server/'),
          moduleNickname: nickname,
          endpoints: [
            EndpointMeta('UserEndpoint', [syncUsers()])
          ],
        );

    BoundEndpoint bound(String nickname) {
      final source = module(nickname);
      return BoundEndpoint(
        source: source,
        endpoint: source.endpoints.single,
        generatedClassName:
            'Ref${nickname[0].toUpperCase()}${nickname.substring(1)}UserEndpoint',
        clientAccessor: 'modules.$nickname.user',
      );
    }

    final code = buildRiverpodLibraryFromBoundEndpoints(
      endpoints: [bound('identity'), bound('billing')],
      manifest: const EndpointManifestMeta([]),
      clientPackageName: 'app_client',
    );

    expect(
      code,
      contains("r'module:identity:UserEndpoint.syncUsers'"),
    );
    expect(
      code,
      contains("r'module:billing:UserEndpoint.syncUsers'"),
    );
    expect(code, contains('MutationRetryReplayRegistry.register'));
    expect(code, contains('MutationTarget target_'));
    expect(
      code,
      matches(
        r"RefIdentityUserEndpointCommands\.syncUsers\(\s*ref,\s*"
        r"\(args\[r'userId'\] as num\)\.toInt\(\),\s*"
        r"args\[r'target'\] as String",
      ),
    );
    expect(
      code,
      contains(
        "(args[r'userId'] as num).toInt()",
      ),
    );
  });
}
