import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:riverpod_for_serverpod_generator/src/cli/generate_command.dart';
import 'package:riverpod_for_serverpod_generator/src/discovery/generator_exception.dart';
import 'package:test/test.dart';

import 'support/mini_serverpod_project.dart';

void main() {
  late Directory root;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('rfs_generate_');
  });

  tearDown(() async {
    if (await root.exists()) await root.delete(recursive: true);
  });

  test('--help documents --check and default output', () async {
    final stdout = StringBuffer();
    final code = await runGenerateCommand(
      ['--help'],
      stdout: stdout,
      stderr: StringBuffer(),
    );
    expect(code, 0);
    expect(stdout.toString(), contains('--check'));
    expect(stdout.toString(), contains('lib/ref_endpoints.dart'));
    expect(stdout.toString(), contains('generate'));
    expect(stdout.toString(), contains('*_server'));
  });

  test('single-package project writes RefUserEndpoint calling client.user',
      () async {
    final layout = await MiniServerpodProject.create(
      root,
      includeIdentityModule: false,
    );
    final result = await generateRiverpodEndpoints(
      GenerateOptions(serverDir: layout.serverDir),
    );
    expect(result.exitCode, 0);
    expect(result.source, contains('abstract class RefUserEndpoint'));
    expect(result.source, isNot(contains('modules.')));
    expect(
      result.source,
      contains('ref.watch(clientProvider).user.list()'),
    );
    expect(await layout.clientOutput.exists(), isTrue);
  });

  test('root + path module generates prefixed providers and module RPC calls',
      () async {
    final layout = await MiniServerpodProject.create(root);
    final result = await generateRiverpodEndpoints(
      GenerateOptions(serverDir: layout.serverDir, verbose: true),
    );
    expect(result.exitCode, 0);
    expect(result.source, contains('abstract class RefRootEndpoint'));
    expect(result.source, contains('abstract class RefIdentityAuthEndpoint'));
    expect(result.source, contains('abstract class RefIdentityUserEndpoint'));
    expect(
      result.source,
      contains('ref.watch(clientProvider).root.foo()'),
    );
    expect(
      result.source,
      contains('ref.watch(clientProvider).modules.identity.auth.login'),
    );
    expect(
      result.source,
      contains('ref.watch(clientProvider).modules.identity.user.syncUsers()'),
    );
    expect(result.stdout, contains('identity -> identity_server'));
    expect(await layout.clientOutput.exists(), isTrue);
  });

  test('two modules with the same endpoint class do not collide', () async {
    final layout = await MiniServerpodProject.create(
      root,
      includeReportingModule: true,
    );
    final result = await generateRiverpodEndpoints(
      GenerateOptions(serverDir: layout.serverDir),
    );
    expect(result.exitCode, 0);
    expect(result.source, contains('abstract class RefIdentityUserEndpoint'));
    expect(result.source, contains('abstract class RefReportingUserEndpoint'));
    expect(
      result.source,
      contains('ref.watch(clientProvider).modules.reporting.user.list()'),
    );
  });

  test('custom nickname is used for generated names and RPC path', () async {
    final layout = await MiniServerpodProject.create(
      root,
      identityNickname: 'auth',
    );
    final result = await generateRiverpodEndpoints(
      GenerateOptions(serverDir: layout.serverDir),
    );
    expect(result.exitCode, 0);
    expect(result.source, contains('abstract class RefAuthUserEndpoint'));
    expect(
      result.source,
      contains('ref.watch(clientProvider).modules.auth.user.syncUsers()'),
    );
  });

  test('resolves a module from a file URI outside the project tree', () async {
    final layout = await MiniServerpodProject.create(
      root,
      identityServerRelativePath: 'pub-cache/identity_server-1.0.0',
    );
    expect(layout.identityServer.path, contains('pub-cache'));
    final result = await generateRiverpodEndpoints(
      GenerateOptions(serverDir: layout.serverDir),
    );
    expect(result.exitCode, 0);
    expect(result.source, contains('abstract class RefIdentityUserEndpoint'));
    expect(
      result.source,
      contains('ref.watch(clientProvider).modules.identity.user.syncUsers()'),
    );
  });

  test('writes to a custom client_package_path', () async {
    final layout = await MiniServerpodProject.create(
      root,
      clientRelativePath: '../clients/mobile_api',
    );
    final result = await generateRiverpodEndpoints(
      GenerateOptions(serverDir: layout.serverDir),
    );
    expect(result.exitCode, 0);
    expect(layout.clientOutput.path, contains('mobile_api'));
    expect(await layout.clientOutput.exists(), isTrue);
  });

  test('generation is deterministic', () async {
    final layout = await MiniServerpodProject.create(root);
    final first = await generateRiverpodEndpoints(
      GenerateOptions(serverDir: layout.serverDir),
    );
    final second = await generateRiverpodEndpoints(
      GenerateOptions(serverDir: layout.serverDir),
    );
    expect(second.source, first.source);
  });

  test('--check exits 0 when current and non-zero when stale', () async {
    final layout = await MiniServerpodProject.create(root);
    await generateRiverpodEndpoints(
      GenerateOptions(serverDir: layout.serverDir),
    );
    final current = await generateRiverpodEndpoints(
      GenerateOptions(serverDir: layout.serverDir, check: true),
    );
    expect(current.exitCode, 0);
    expect(await layout.clientOutput.readAsString(), current.source);

    await layout.clientOutput.writeAsString('stale\n');
    final stale = await generateRiverpodEndpoints(
      GenerateOptions(serverDir: layout.serverDir, check: true),
    );
    expect(stale.exitCode, isNot(0));
    expect(await layout.clientOutput.readAsString(), 'stale\n');
  });

  test('fails when generator.yaml is missing', () async {
    final layout = await MiniServerpodProject.create(root);
    await layout.generatorYaml.delete();
    expect(
      () => generateRiverpodEndpoints(
        GenerateOptions(serverDir: layout.serverDir),
      ),
      throwsA(
        isA<GeneratorException>().having(
          (e) => e.message,
          'message',
          contains('config/generator.yaml'),
        ),
      ),
    );
  });

  test('fails when a configured module cannot be resolved', () async {
    final layout =
        await MiniServerpodProject.create(root, includeIdentityModule: false);
    await layout.generatorYaml.writeAsString('''
type: server
client_package_path: ../app_client
modules:
  vsp_identity:
    nickname: identity
''');
    expect(
      () => generateRiverpodEndpoints(
        GenerateOptions(serverDir: layout.serverDir),
      ),
      throwsA(
        isA<GeneratorException>().having(
          (e) => e.message,
          'message',
          contains('Unable to resolve Serverpod module `vsp_identity`'),
        ),
      ),
    );
  });

  test('fails on generated provider name collisions', () async {
    final layout = await MiniServerpodProject.create(
      root,
      includeCollisionModule: true,
    );
    expect(
      () => generateRiverpodEndpoints(
        GenerateOptions(serverDir: layout.serverDir),
      ),
      throwsA(
        isA<GeneratorException>().having(
          (e) => e.message,
          'message',
          contains('Generated provider name collision'),
        ),
      ),
    );
  });

  test('shared-package models are imported from the public barrel', () async {
    final layout = await MiniServerpodProject.create(
      root,
      includeIdentityModule: false,
    );
    await File(
      p.join(layout.serverDir.path, 'lib', 'src', 'root_endpoint.dart'),
    ).writeAsString('''
import 'package:org_shared/org_shared.dart';

class RootEndpoint extends Endpoint {
  Future<List<Department>> listDepartments(Session session) async => [];
}
''');
    final result = await generateRiverpodEndpoints(
      GenerateOptions(serverDir: layout.serverDir),
    );
    expect(result.exitCode, 0);
    expect(
      result.source,
      contains("import 'package:org_shared/org_shared.dart';"),
    );
    expect(result.source,
        contains('FutureProvider.autoDispose<List<Department>>'));
    expect(result.source, isNot(contains('package:org_shared/src/')));
  });

  test('colliding User types from two packages get import aliases', () async {
    final layout = await MiniServerpodProject.create(root);
    await File(
      p.join(layout.serverDir.path, 'lib', 'src', 'root_endpoint.dart'),
    ).writeAsString('''
import '../generated/protocol.dart';

class RootEndpoint extends Endpoint {
  Future<User> me(Session session) async => User();
}

class UserEndpoint extends Endpoint {
  Future<List<String>> list(Session session) async => [];
}
''');
    await File(
      p.join(layout.identityServer.path, 'lib', 'src', 'user_endpoint.dart'),
    ).writeAsString('''
import '../generated/protocol.dart';

class UserEndpoint extends Endpoint {
  Future<User> profile(Session session) async => User();
  Future<void> syncUsers(Session session) async {}
  Future<List<String>> list(Session session) async => [];
}
''');
    final result = await generateRiverpodEndpoints(
      GenerateOptions(serverDir: layout.serverDir),
    );
    expect(result.exitCode, 0);
    expect(
      result.source,
      contains("import 'package:app_client/src/protocol/protocol.dart';"),
    );
    expect(
      result.source,
      contains(
        "import 'package:identity_client/identity_client.dart' as _identity_client;",
      ),
    );
    expect(result.source, contains('FutureProvider.autoDispose<User>'));
    expect(
      result.source,
      contains('FutureProvider.autoDispose<_identity_client.User>'),
    );
    expect(
      result.source,
      isNot(contains("import 'package:app_client/app_client.dart'")),
    );
  });

  test('cross-module invalidation uses module:nickname:Endpoint', () async {
    final layout = await MiniServerpodProject.create(root);
    await File(
      p.join(layout.serverDir.path, 'lib', 'src', 'root_endpoint.dart'),
    ).writeAsString('''
class RootEndpoint extends Endpoint {
  @RefInvalidate(['module:identity:UserEndpoint'])
  Future<String> foo(Session session) async => 'ok';
}

class UserEndpoint extends Endpoint {
  Future<List<String>> list(Session session) async => [];
}
''');
    final result = await generateRiverpodEndpoints(
      GenerateOptions(serverDir: layout.serverDir),
    );
    expect(result.exitCode, 0);
    expect(
      result.source,
      contains('''
  static void invalidateAfterFoo(
    Reader read,
    ProviderInvalidator invalidate,
  ) {
    RefRootEndpoint.updateAll(read);
    RefIdentityUserEndpoint.updateAll(read);
  }'''),
    );
  });

  test('same-scope invalidation uses the module generated class', () async {
    final layout = await MiniServerpodProject.create(root);
    await File(
      p.join(layout.identityServer.path, 'lib', 'src', 'user_endpoint.dart'),
    ).writeAsString('''
class UserEndpoint extends Endpoint {
  Future<List<String>> list(Session session) async => [];

  @RefInvalidate(['UserEndpoint'])
  Future<void> syncUsers(Session session) async {}
}
''');
    final result = await generateRiverpodEndpoints(
      GenerateOptions(serverDir: layout.serverDir),
    );
    expect(
      result.source,
      contains('''
  static void invalidateAfterSyncUsers(
    Reader read,
    ProviderInvalidator invalidate,
  ) {
    RefIdentityUserEndpoint.updateAll(read);
  }'''),
    );
    expect(
      result.source,
      isNot(
        contains('''
    RefUserEndpoint.updateAll(read);
    RefIdentityUserEndpoint.updateAll(read);'''),
      ),
    );
  });

  test('unknown invalidation target names the source method', () async {
    final layout = await MiniServerpodProject.create(root);
    await File(
      p.join(layout.identityServer.path, 'lib', 'src', 'user_endpoint.dart'),
    ).writeAsString('''
class UserEndpoint extends Endpoint {
  @RefInvalidate(['MissingEndpoint'])
  Future<void> syncUsers(Session session) async {}
}
''');
    expect(
      () => generateRiverpodEndpoints(
        GenerateOptions(serverDir: layout.serverDir),
      ),
      throwsA(
        isA<GeneratorException>()
            .having((e) => e.message, 'message', contains('MissingEndpoint'))
            .having(
              (e) => e.message,
              'message',
              contains('identity:UserEndpoint.syncUsers'),
            ),
      ),
    );
  });

  test('unknown module nickname fails generation', () async {
    final layout = await MiniServerpodProject.create(root);
    await File(
      p.join(layout.serverDir.path, 'lib', 'src', 'root_endpoint.dart'),
    ).writeAsString('''
class RootEndpoint extends Endpoint {
  @RefInvalidate(['module:nope:UserEndpoint'])
  Future<String> foo(Session session) async => 'ok';
}
''');
    expect(
      () => generateRiverpodEndpoints(
        GenerateOptions(serverDir: layout.serverDir),
      ),
      throwsA(
        isA<GeneratorException>()
            .having(
              (e) => e.message,
              'message',
              contains('module:nope:UserEndpoint'),
            )
            .having(
              (e) => e.message,
              'message',
              contains('Unknown module nickname: nope'),
            )
            .having(
              (e) => e.message,
              'message',
              contains('RootEndpoint.foo'),
            ),
      ),
    );
  });

  test('malformed invalidation target fails generation', () async {
    final layout = await MiniServerpodProject.create(root);
    await File(
      p.join(layout.serverDir.path, 'lib', 'src', 'root_endpoint.dart'),
    ).writeAsString('''
class RootEndpoint extends Endpoint {
  @RefInvalidate(['module:identity'])
  Future<String> foo(Session session) async => 'ok';
}
''');
    expect(
      () => generateRiverpodEndpoints(
        GenerateOptions(serverDir: layout.serverDir),
      ),
      throwsA(
        isA<GeneratorException>()
            .having(
              (e) => e.message,
              'message',
              contains('Malformed @RefInvalidate target'),
            )
            .having(
              (e) => e.message,
              'message',
              contains('RootEndpoint.foo'),
            ),
      ),
    );
  });
}
