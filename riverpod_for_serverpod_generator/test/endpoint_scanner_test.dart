import 'package:riverpod_for_serverpod_generator/src/analyzer/endpoint_scanner.dart';
import 'package:test/test.dart';

void main() {
  group('scanEndpointsFromSource', () {
    test('finds public Endpoint subclasses with Session methods', () {
      const source = '''
class UserEndpoint extends Endpoint {
  Future<List<User>> list(Session session) async => [];
  Future<void> _private(Session session) async {}
  String notAFuture(Session session) => '';
}

abstract class BaseEndpoint extends Endpoint {
  Future<void> ignored(Session session) async {}
}

class _HiddenEndpoint extends Endpoint {
  Future<void> hidden(Session session) async {}
}

class NotAnEndpoint {
  Future<void> list(Session session) async {}
}
''';
      final endpoints = scanEndpointsFromSource(content: source);
      expect(endpoints, hasLength(1));
      expect(endpoints.single.name, 'UserEndpoint');
      expect(endpoints.single.methods.map((m) => m.name), ['list']);
    });

    test('skips @DoNotGenerate classes and methods', () {
      const source = '''
@DoNotGenerate()
class SkipEndpoint extends Endpoint {
  Future<void> list(Session session) async {}
}

class KeepEndpoint extends Endpoint {
  @DoNotGenerate()
  Future<void> skipped(Session session) async {}
  Future<String> kept(Session session) async => 'ok';
}
''';
      final endpoints = scanEndpointsFromSource(content: source);
      expect(endpoints, hasLength(1));
      expect(endpoints.single.name, 'KeepEndpoint');
      expect(endpoints.single.methods.map((m) => m.name), ['kept']);
    });

    test('attaches libraries from endpoint imports to generated types', () {
      const source = '''
import 'package:org_shared/org_shared.dart';

class OrgEndpoint extends Endpoint {
  Future<List<Department>> listDepartments(Session session) async => [];
}
''';
      final endpoints = scanEndpointsFromSource(content: source);
      final method = endpoints.single.methods.single;
      expect(method.returnGeneratedType?.name, 'Future');
      final listType = method.returnGeneratedType!.typeArguments.single;
      expect(listType.name, 'List');
      expect(listType.typeArguments.single.name, 'Department');
      expect(
        listType.typeArguments.single.library,
        'package:org_shared/org_shared.dart',
      );
    });

    test('stores raw invalidate targets without Ref prefix', () {
      const source = '''
class AdminEndpoint extends Endpoint {
  @RefInvalidate(['UserEndpoint'])
  Future<void> update(Session session) async {}
}
''';
      final endpoints = scanEndpointsFromSource(content: source);
      expect(
        endpoints.single.methods.single.invalidateTargets,
        ['UserEndpoint'],
      );
    });
  });
}
