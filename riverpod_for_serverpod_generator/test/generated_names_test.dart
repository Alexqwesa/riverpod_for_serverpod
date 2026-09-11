import 'package:riverpod_for_serverpod_generator/src/generation/generated_names.dart';
import 'package:riverpod_for_serverpod_generator/src/model/endpoint_meta.dart';
import 'package:riverpod_for_serverpod_generator/src/model/endpoint_source.dart';
import 'package:test/test.dart';

EndpointSource projectSource() => EndpointSource(
      kind: EndpointOwnerKind.project,
      serverPackage: 'app_server',
      clientPackage: 'app_client',
      serverRoot: Uri.parse('file:///tmp/app_server/'),
      endpoints: const [EndpointMeta('UserEndpoint', [])],
    );

EndpointSource moduleSource(String nickname, String endpoint) => EndpointSource(
      kind: EndpointOwnerKind.module,
      serverPackage: '${nickname}_server',
      clientPackage: '${nickname}_client',
      serverRoot: Uri.parse('file:///tmp/${nickname}_server/'),
      moduleNickname: nickname,
      endpoints: [EndpointMeta(endpoint, const [])],
    );

void main() {
  test('root endpoints keep backward-compatible names', () {
    final source = projectSource();
    expect(
      generatedEndpointProviderName(source, source.endpoints.single),
      'RefUserEndpoint',
    );
  });

  test('module endpoints are prefixed with the nickname', () {
    final source = moduleSource('identity', 'UserEndpoint');
    expect(
      generatedEndpointProviderName(source, source.endpoints.single),
      'RefIdentityUserEndpoint',
    );
  });

  test('custom nicknames are used instead of package names', () {
    final source = moduleSource('auth', 'UserEndpoint');
    expect(
      generatedEndpointProviderName(source, source.endpoints.single),
      'RefAuthUserEndpoint',
    );
  });

  test('detects generated name collisions across nicknames', () {
    final sources = [
      moduleSource('identity', 'UserEndpoint'),
      moduleSource('identityUser', 'Endpoint'),
    ];
    final collisions = findGeneratedProviderNameCollisions(sources);
    expect(collisions, contains('RefIdentityUserEndpoint'));
    expect(collisions['RefIdentityUserEndpoint'], hasLength(2));
  });
}
