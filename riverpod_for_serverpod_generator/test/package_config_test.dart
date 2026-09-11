import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:riverpod_for_serverpod_generator/src/discovery/package_config.dart';
import 'package:test/test.dart';

void main() {
  test('resolves relative and file URI package roots', () async {
    final root = await Directory.systemTemp.createTemp('rfs_pkgcfg_');
    addTearDown(() => root.deleteSync(recursive: true));

    final identity = Directory(p.join(root.path, 'modules', 'identity_server'))
      ..createSync(recursive: true);
    final server = Directory(p.join(root.path, 'app_server'))..createSync();
    final toolDir = Directory(p.join(server.path, '.dart_tool'))..createSync();
    final configFile = File(p.join(toolDir.path, 'package_config.json'));

    configFile.writeAsStringSync(
      jsonEncode({
        'configVersion': 2,
        'packages': [
          {
            'name': 'app_server',
            'rootUri': '../',
            'packageUri': 'lib/',
          },
          {
            'name': 'identity_server',
            'rootUri': identity.uri.toString(),
            'packageUri': 'lib/',
          },
        ],
      }),
    );

    final index = loadPackageConfig(configFile);
    expect(
      p.normalize(index['app_server']!.rootPath),
      p.normalize(server.path),
    );
    expect(
      p.normalize(index['identity_server']!.rootPath),
      p.normalize(identity.path),
    );
  });

  test('finds package_config.json by walking parents', () async {
    final root = await Directory.systemTemp.createTemp('rfs_pkgwalk_');
    addTearDown(() => root.deleteSync(recursive: true));
    final toolDir = Directory(p.join(root.path, '.dart_tool'))..createSync();
    File(p.join(toolDir.path, 'package_config.json')).writeAsStringSync(
      jsonEncode({'configVersion': 2, 'packages': []}),
    );
    final nested = Directory(p.join(root.path, 'app_server', 'lib'))
      ..createSync(recursive: true);

    expect(
        findPackageConfigFile(nested)?.path, contains('package_config.json'));
  });
}
