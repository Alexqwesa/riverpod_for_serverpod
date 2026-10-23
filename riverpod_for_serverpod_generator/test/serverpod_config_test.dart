import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:riverpod_for_serverpod_generator/src/discovery/paths.dart';
import 'package:riverpod_for_serverpod_generator/src/discovery/serverpod_config.dart';
import 'package:test/test.dart';

void main() {
  test('parses client_package_path and module nicknames', () {
    final dir = Directory.systemTemp.createTempSync('rfs_yaml_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File(p.join(dir.path, 'generator.yaml'));
    file.writeAsStringSync('''
type: server
client_package_path: ../../clients/mobile_api
modules:
  vsp_identity:
    nickname: identity
  reporting:
    nickname: reports
''');

    final config = loadServerpodGeneratorConfig(file);
    expect(config.clientPackagePath, '../../clients/mobile_api');
    expect(config.modules, hasLength(2));
    expect(config.modules[0].packageName, 'vsp_identity');
    expect(config.modules[0].nickname, 'identity');
    expect(config.modules[1].packageName, 'reporting');
    expect(config.modules[1].nickname, 'reports');
  });

  test('hints that generate is preferred when modules are listed', () {
    final dir = Directory.systemTemp.createTempSync('rfs_hint_');
    addTearDown(() => dir.deleteSync(recursive: true));
    expect(generatePreferredWhenModulesHint(dir), isNull);

    final file = File(p.join(dir.path, 'config', 'generator.yaml'));
    file.parent.createSync();
    file.writeAsStringSync('''
type: server
client_package_path: ../app_client
''');
    expect(generatePreferredWhenModulesHint(dir), isNull);

    file.writeAsStringSync('''
type: server
client_package_path: ../app_client
modules:
  identity:
    nickname: identity
''');
    expect(
      generatePreferredWhenModulesHint(dir),
      contains('dart run riverpod_for_serverpod_generator generate'),
    );
  });

  test('normalizes Windows relative client_package_path', () {
    final windows = p.Context(style: p.Style.windows);
    expect(
      resolveMaybeRelative(
        r'C:\dev\app_server',
        r'..\clients\mobile_api',
        context: windows,
      ),
      windows.normalize(r'C:\dev\clients\mobile_api'),
    );
    expect(
      resolveMaybeRelative(
        r'C:\dev\app_server',
        r'C:\dev\modules\identity_server',
        context: windows,
      ),
      r'C:\dev\modules\identity_server',
    );
  });
}
