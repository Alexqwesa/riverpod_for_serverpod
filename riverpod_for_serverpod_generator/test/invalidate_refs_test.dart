import 'package:riverpod_for_serverpod_generator/src/discovery/generator_exception.dart';
import 'package:riverpod_for_serverpod_generator/src/generation/invalidate_refs.dart';
import 'package:riverpod_for_serverpod_generator/src/model/endpoint_meta.dart';
import 'package:riverpod_for_serverpod_generator/src/model/endpoint_source.dart';
import 'package:riverpod_for_serverpod_generator/src/types.dart';
import 'package:test/test.dart';

void main() {
  group('parseEndpointReference', () {
    test('treats a bare name as same-scope and normalizes Endpoint suffix', () {
      expect(parseEndpointReference('User').isSameScope, isTrue);
      expect(parseEndpointReference('User').endpoint, 'UserEndpoint');
      expect(parseEndpointReference('UserEndpoint').endpoint, 'UserEndpoint');
      expect(
          parseEndpointReference('RefUserEndpoint').endpoint, 'UserEndpoint');
    });

    test('parses project and module grammar', () {
      final project = parseEndpointReference('project:WorkTypeEndpoint');
      expect(project.isProject, isTrue);
      expect(project.endpoint, 'WorkTypeEndpoint');

      final module = parseEndpointReference('module:identity:UserEndpoint');
      expect(module.isSameScope, isFalse);
      expect(module.isProject, isFalse);
      expect(module.moduleNickname, 'identity');
      expect(module.endpoint, 'UserEndpoint');
    });

    test('rejects malformed refs', () {
      expect(
        () => parseEndpointReference(''),
        throwsA(isA<GeneratorException>()),
      );
      expect(
        () => parseEndpointReference('module:identity'),
        throwsA(isA<GeneratorException>()),
      );
      expect(
        () => parseEndpointReference('project:'),
        throwsA(isA<GeneratorException>()),
      );
    });
  });

  group('resolveInvalidateTarget', () {
    late EndpointSource root;
    late EndpointSource identity;
    late List<EndpointSource> all;

    setUp(() {
      root = _source(
        kind: EndpointOwnerKind.project,
        serverPackage: 'app_server',
        clientPackage: 'app_client',
        endpoints: [
          _endpoint('RootEndpoint', ['foo']),
          _endpoint('UserEndpoint', ['list']),
        ],
      );
      identity = _source(
        kind: EndpointOwnerKind.module,
        serverPackage: 'identity_server',
        clientPackage: 'identity_client',
        nickname: 'identity',
        endpoints: [
          _endpoint('UserEndpoint', ['syncUsers', 'list']),
        ],
      );
      all = [root, identity];
    });

    test('same-scope UserEndpoint in identity is RefIdentityUserEndpoint', () {
      expect(
        resolveInvalidateTarget(
          raw: 'UserEndpoint',
          currentSource: identity,
          currentEndpoint: identity.endpoints.single,
          currentMethodName: 'syncUsers',
          allSources: all,
        ),
        'RefIdentityUserEndpoint',
      );
    });

    test('module:identity:UserEndpoint from root is RefIdentityUserEndpoint',
        () {
      expect(
        resolveInvalidateTarget(
          raw: 'module:identity:UserEndpoint',
          currentSource: root,
          currentEndpoint: root.endpoints.first,
          currentMethodName: 'foo',
          allSources: all,
        ),
        'RefIdentityUserEndpoint',
      );
    });

    test('project:UserEndpoint from identity is the root RefUserEndpoint', () {
      expect(
        resolveInvalidateTarget(
          raw: 'project:UserEndpoint',
          currentSource: identity,
          currentEndpoint: identity.endpoints.single,
          currentMethodName: 'syncUsers',
          allSources: all,
        ),
        'RefUserEndpoint',
      );
    });

    test('unknown same-scope target names the source method', () {
      expect(
        () => resolveInvalidateTarget(
          raw: 'MissingEndpoint',
          currentSource: identity,
          currentEndpoint: identity.endpoints.single,
          currentMethodName: 'syncUsers',
          allSources: all,
        ),
        throwsA(
          isA<GeneratorException>().having(
            (e) => e.message,
            'message',
            allOf(
              contains('MissingEndpoint'),
              contains('identity:UserEndpoint.syncUsers'),
            ),
          ),
        ),
      );
    });
  });
}

EndpointSource _source({
  required EndpointOwnerKind kind,
  required String serverPackage,
  required String clientPackage,
  required List<EndpointMeta> endpoints,
  String? nickname,
}) {
  return EndpointSource(
    kind: kind,
    serverPackage: serverPackage,
    clientPackage: clientPackage,
    serverRoot: Uri.parse('file:///tmp/$serverPackage'),
    endpoints: endpoints,
    moduleNickname: nickname,
  );
}

EndpointMeta _endpoint(String name, List<String> methods) {
  return EndpointMeta(
    name,
    [
      for (final method in methods)
        MyMethodMeta(method, 'Future<void>', [], [], false, false),
    ],
  );
}
