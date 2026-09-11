import 'package:riverpod_for_serverpod_generator/src/generation/client_accessor.dart';
import 'package:riverpod_for_serverpod_generator/src/model/endpoint_meta.dart';
import 'package:riverpod_for_serverpod_generator/src/model/endpoint_source.dart';
import 'package:test/test.dart';

void main() {
  test('root endpoints use client.<field>', () {
    final source = EndpointSource(
      kind: EndpointOwnerKind.project,
      serverPackage: 'app_server',
      clientPackage: 'app_client',
      serverRoot: Uri.parse('file:///tmp/app_server/'),
      endpoints: const [EndpointMeta('WorkTypeEndpoint', [])],
    );
    expect(clientAccessorFor(source, 'WorkTypeEndpoint'), 'workType');
  });

  test('module endpoints use client.modules.<nickname>.<field>', () {
    final source = EndpointSource(
      kind: EndpointOwnerKind.module,
      serverPackage: 'identity_server',
      clientPackage: 'identity_client',
      serverRoot: Uri.parse('file:///tmp/identity_server/'),
      moduleNickname: 'identity',
      endpoints: const [EndpointMeta('UserEndpoint', [])],
    );
    expect(clientAccessorFor(source, 'UserEndpoint'), 'modules.identity.user');
  });
}
