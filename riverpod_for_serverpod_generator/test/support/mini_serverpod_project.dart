import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

class MiniServerpodProject {
  MiniServerpodProject({
    required this.serverDir,
    required this.clientOutput,
    required this.generatorYaml,
    required this.identityServer,
  });

  final Directory serverDir;
  final File clientOutput;
  final File generatorYaml;
  final Directory identityServer;

  File get serverPubspec => File(p.join(serverDir.path, 'pubspec.yaml'));

  static Future<MiniServerpodProject> create(
    Directory root, {
    bool includeIdentityModule = true,
    bool includeReportingModule = false,
    bool includeCollisionModule = false,
    String identityNickname = 'identity',
    String clientRelativePath = '../app_client',
    String identityServerRelativePath = 'modules/identity_server',
  }) async {
    final serverDir = Directory(p.join(root.path, 'app_server'));
    final clientDir = clientRelativePath == '../app_client'
        ? Directory(p.join(root.path, 'app_client'))
        : Directory(p.join(root.path, 'clients', 'mobile_api'));
    final identityServer =
        Directory(p.join(root.path, identityServerRelativePath));
    final reportingServer =
        Directory(p.join(root.path, 'modules', 'reporting_server'));
    final collisionServer =
        Directory(p.join(root.path, 'modules', 'identity_user_server'));

    await _writePackage(serverDir, 'app_server');
    await _writePackage(clientDir, p.basename(clientDir.path));
    await Directory(p.join(clientDir.path, 'lib')).create(recursive: true);

    await Directory(p.join(serverDir.path, 'lib', 'src'))
        .create(recursive: true);
    await File(p.join(serverDir.path, 'lib', 'src', 'root_endpoint.dart'))
        .writeAsString('''
class RootEndpoint extends Endpoint {
  Future<String> foo(Session session) async => 'ok';
}

class UserEndpoint extends Endpoint {
  Future<List<String>> list(Session session) async => [];
}
''');

    final modulesYaml = StringBuffer();
    final packages = <String, Directory>{
      'app_server': serverDir,
      p.basename(clientDir.path): clientDir,
    };

    if (includeIdentityModule) {
      await _writePackage(identityServer, 'identity_server');
      await Directory(p.join(identityServer.path, 'lib', 'src'))
          .create(recursive: true);
      await File(
        p.join(identityServer.path, 'lib', 'src', 'auth_endpoint.dart'),
      ).writeAsString('''
class AuthEndpoint extends Endpoint {
  Future<bool> login(Session session, String email) async => true;
}
''');
      await File(
        p.join(identityServer.path, 'lib', 'src', 'user_endpoint.dart'),
      ).writeAsString('''
class UserEndpoint extends Endpoint {
  Future<void> syncUsers(Session session) async {}
  Future<List<String>> list(Session session) async => [];
}
''');
      packages['identity_server'] = identityServer;
      modulesYaml.writeln('''
  identity:
    nickname: $identityNickname
''');
    }

    if (includeReportingModule) {
      await _writePackage(reportingServer, 'reporting_server');
      await Directory(p.join(reportingServer.path, 'lib', 'src'))
          .create(recursive: true);
      await File(
        p.join(reportingServer.path, 'lib', 'src', 'user_endpoint.dart'),
      ).writeAsString('''
class UserEndpoint extends Endpoint {
  Future<List<String>> list(Session session) async => [];
}
''');
      packages['reporting_server'] = reportingServer;
      modulesYaml.writeln('''
  reporting:
    nickname: reporting
''');
    }

    if (includeCollisionModule) {
      await _writePackage(collisionServer, 'identity_user_server');
      await Directory(p.join(collisionServer.path, 'lib', 'src'))
          .create(recursive: true);
      await File(
        p.join(collisionServer.path, 'lib', 'src', 'endpoint.dart'),
      ).writeAsString('''
class Endpoint extends Endpoint {
  Future<void> ping(Session session) async {}
}
''');
      packages['identity_user_server'] = collisionServer;
      modulesYaml.writeln('''
  identity_user:
    nickname: identityUser
''');
    }

    final generatorYaml =
        File(p.join(serverDir.path, 'config', 'generator.yaml'));
    await generatorYaml.parent.create(recursive: true);
    await generatorYaml.writeAsString('''
type: server
client_package_path: $clientRelativePath
modules:
$modulesYaml
''');

    final toolDir = Directory(p.join(serverDir.path, '.dart_tool'));
    await toolDir.create();
    await File(p.join(toolDir.path, 'package_config.json')).writeAsString(
      jsonEncode({
        'configVersion': 2,
        'packages': [
          for (final entry in packages.entries)
            {
              'name': entry.key,
              'rootUri':
                  Directory(p.normalize(entry.value.path)).uri.toString(),
              'packageUri': 'lib/',
            },
        ],
      }),
    );

    return MiniServerpodProject(
      serverDir: serverDir,
      clientOutput: File(p.join(clientDir.path, 'lib', 'ref_endpoints.dart')),
      generatorYaml: generatorYaml,
      identityServer: identityServer,
    );
  }

  static Future<void> _writePackage(Directory dir, String name) async {
    await dir.create(recursive: true);
    await File(p.join(dir.path, 'pubspec.yaml')).writeAsString('''
name: $name
environment:
  sdk: ^3.3.0
''');
  }
}
