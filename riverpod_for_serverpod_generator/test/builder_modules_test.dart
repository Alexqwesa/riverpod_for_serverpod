import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:riverpod_for_serverpod_generator/src/analyzer/endpoint_scanner.dart';
import 'package:riverpod_for_serverpod_generator/src/cli/generate_command.dart';
import 'package:riverpod_for_serverpod_generator/src/generation/builder_generation.dart';
import 'package:test/test.dart';

import 'support/mini_serverpod_project.dart';

void main() {
  late Directory root;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('rfs_builder_');
  });

  tearDown(() async {
    if (await root.exists()) await root.delete(recursive: true);
  });

  test('build_runner output matches generate when modules are listed',
      () async {
    final layout = await MiniServerpodProject.create(root);
    final generated = await generateRiverpodEndpoints(
      GenerateOptions(serverDir: layout.serverDir),
    );
    final built = await _runBuilder(layout);

    expect(built.skippedAsModulePackage, isFalse);
    expect(built.includesModules, isTrue);
    expect(built.source, generated.source);
    expect(built.source, contains('abstract class RefRootEndpoint'));
    expect(built.source, contains('abstract class RefIdentityUserEndpoint'));
    expect(
      built.source,
      contains('ref.watch(clientProvider).modules.identity.user.syncUsers()'),
    );
  });

  test('single-package build_runner still emits only root endpoints', () async {
    final layout = await MiniServerpodProject.create(
      root,
      includeIdentityModule: false,
    );
    final built = await _runBuilder(layout);

    expect(built.includesModules, isFalse);
    expect(built.source, contains('abstract class RefUserEndpoint'));
    expect(built.source, isNot(contains('modules.')));
    expect(built.source, isNot(contains('RefIdentity')));
  });

  test('skips a type: module package so generate stays the entry point',
      () async {
    final moduleDir = Directory(p.join(root.path, 'identity_server'));
    await moduleDir.create(recursive: true);
    await File(p.join(moduleDir.path, 'pubspec.yaml')).writeAsString('''
name: identity_server
environment:
  sdk: ^3.3.0
''');
    await Directory(p.join(moduleDir.path, 'config')).create();
    await File(p.join(moduleDir.path, 'config', 'generator.yaml'))
        .writeAsString(
      '''
type: module
nickname: identity
''',
    );
    await Directory(p.join(moduleDir.path, 'lib', 'src'))
        .create(recursive: true);
    await File(p.join(moduleDir.path, 'lib', 'src', 'user_endpoint.dart'))
        .writeAsString('''
class UserEndpoint extends Endpoint {
  Future<void> syncUsers(Session session) async {}
}
''');

    final result = await runBuilderGeneration(
      serverDir: moduleDir,
      serverPackageName: 'identity_server',
      serverPubspecYaml:
          await File(p.join(moduleDir.path, 'pubspec.yaml')).readAsString(),
      clientPackageName: 'identity_client',
      rootEndpoints: await scanEndpoints(packageRoot: moduleDir),
    );

    expect(result.skippedAsModulePackage, isTrue);
    expect(result.source, isNull);
    expect(result.includesModules, isFalse);
  });
}

Future<BuilderGenerationResult> _runBuilder(MiniServerpodProject layout) async {
  return runBuilderGeneration(
    serverDir: layout.serverDir,
    serverPackageName: 'app_server',
    serverPubspecYaml: await layout.serverPubspec.readAsString(),
    clientPackageName: 'app_client',
    rootEndpoints: await scanEndpoints(packageRoot: layout.serverDir),
  );
}
