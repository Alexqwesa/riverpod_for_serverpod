import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:riverpod_for_serverpod_generator/src/analyzer/import_index.dart';
import 'package:riverpod_for_serverpod_generator/src/analyzer/type_parser.dart';
import 'package:riverpod_for_serverpod_generator/src/generation/import_resolver.dart';
import 'package:riverpod_for_serverpod_generator/src/generation/type_import_allocator.dart';
import 'package:riverpod_for_serverpod_generator/src/model/endpoint_source.dart';
import 'package:riverpod_for_serverpod_generator/src/model/generated_type.dart';
import 'package:test/test.dart';

void main() {
  group('ImportIndex', () {
    test('resolves a unique unprefixed import', () {
      final imports = ImportIndex.fromUnit(_unit('''
import '../generated/protocol.dart' show User;
import 'package:org_shared/org_shared.dart' show Department;
'''));
      expect(
        imports.resolveUri('Department'),
        'package:org_shared/org_shared.dart',
      );
      expect(imports.resolveUri('User'), '../generated/protocol.dart');
    });

    test('resolves a prefixed import', () {
      final imports = ImportIndex.fromUnit(_unit('''
import 'package:org_shared/org_shared.dart' as shared;
'''));
      expect(
        imports.resolveUri('Department', prefix: 'shared'),
        'package:org_shared/org_shared.dart',
      );
    });

    test('does not invent a library when two imports could export the name',
        () {
      final imports = ImportIndex.fromUnit(_unit('''
import '../generated/protocol.dart';
import 'package:org_shared/org_shared.dart';
'''));
      expect(imports.resolveUri('User'), isNull);
    });
  });

  group('parseTypeAnnotation', () {
    test('keeps Future/List as dart-core and attaches the model library', () {
      final unit = _unit('''
import 'package:org_shared/org_shared.dart';

class OrgEndpoint extends Endpoint {
  Future<List<Department>> listDepartments(Session session) async => [];
}
''');
      final method = unit.declarations
          .whereType<ClassDeclaration>()
          .first
          .body.members
          .whereType<MethodDeclaration>()
          .first;
      final type = parseTypeAnnotation(
        method.returnType,
        imports: ImportIndex.fromUnit(unit),
      );
      expect(type?.name, 'Future');
      expect(type?.library, isNull);
      expect(type?.typeArguments.single.name, 'List');
      expect(
        type?.typeArguments.single.typeArguments.single.library,
        'package:org_shared/org_shared.dart',
      );
    });
  });

  group('resolveGeneratedLibrary', () {
    final root = _source(
      serverPackage: 'app_server',
      clientPackage: 'app_client',
    );
    final identity = _source(
      serverPackage: 'identity_server',
      clientPackage: 'identity_client',
      nickname: 'identity',
    );

    test('maps relative protocol to the owning client without the barrel', () {
      expect(
        resolveGeneratedLibrary(
          sourceUri: '../generated/protocol.dart',
          owner: root,
          rootClientPackage: 'app_client',
          allSources: [root, identity],
        ),
        'package:app_client/src/protocol/protocol.dart',
      );
      expect(
        resolveGeneratedLibrary(
          sourceUri: '../generated/protocol.dart',
          owner: identity,
          rootClientPackage: 'app_client',
          allSources: [root, identity],
        ),
        'package:identity_client/identity_client.dart',
      );
    });

    test('maps a shared src import to the public barrel', () {
      expect(
        resolveGeneratedLibrary(
          sourceUri: 'package:org_shared/src/protocol/protocol.dart',
          owner: root,
          rootClientPackage: 'app_client',
          allSources: [root],
        ),
        'package:org_shared/org_shared.dart',
      );
    });
  });

  group('TypeImportAllocator', () {
    test('prefixes only the non-preferred colliding library', () {
      const rootUser = GeneratedType(
        name: 'User',
        library: 'package:app_client/src/protocol/protocol.dart',
      );
      const moduleUser = GeneratedType(
        name: 'User',
        library: 'package:identity_client/identity_client.dart',
      );
      const department = GeneratedType(
        name: 'Department',
        library: 'package:org_shared/org_shared.dart',
      );
      final allocator = TypeImportAllocator()
        ..register(rootUser)
        ..register(moduleUser)
        ..register(department)
        ..finalize(
          preferredLibrary: 'package:app_client/src/protocol/protocol.dart',
        );

      expect(allocator.emit(rootUser), 'User');
      expect(allocator.emit(moduleUser), '_identity_client.User');
      expect(allocator.emit(department), 'Department');
      expect(
        allocator.importLines(
          alreadyImported: {
            'package:app_client/src/protocol/protocol.dart',
          },
        ),
        [
          "import 'package:identity_client/identity_client.dart' as _identity_client;",
          "import 'package:org_shared/org_shared.dart';",
        ],
      );
    });
  });
}

CompilationUnit _unit(String source) => parseString(content: source).unit;

EndpointSource _source({
  required String serverPackage,
  required String clientPackage,
  String? nickname,
}) {
  return EndpointSource(
    kind:
        nickname == null ? EndpointOwnerKind.project : EndpointOwnerKind.module,
    serverPackage: serverPackage,
    clientPackage: clientPackage,
    serverRoot: Uri.parse('file:///tmp/$serverPackage'),
    endpoints: const [],
    moduleNickname: nickname,
  );
}
