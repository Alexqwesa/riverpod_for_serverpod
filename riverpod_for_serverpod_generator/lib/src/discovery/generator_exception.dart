import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

class GeneratorException implements Exception {
  GeneratorException(this.message);

  final String message;

  @override
  String toString() => message;
}

String missingRootConfigMessage() => '''
Serverpod generator configuration was not found.

Expected:
  config/generator.yaml

Run the generator from the root Serverpod server package.''';

String unknownModuleMessage({
  required String configuredName,
  required String nickname,
  required String expectedServerPackage,
}) =>
    '''
Unable to resolve Serverpod module `$configuredName`.

Configured nickname: $nickname
Expected server package: $expectedServerPackage

Check pubspec dependencies and .dart_tool/package_config.json.''';

String? readPubspecName(File pubspec) {
  if (!pubspec.existsSync()) return null;
  final doc = loadYaml(pubspec.readAsStringSync());
  if (doc is! YamlMap) return null;
  final name = doc['name'];
  if (name is! String) return null;
  final trimmed = name.trim();
  return trimmed.isEmpty ? null : trimmed;
}

String? readPubspecNameFromDir(Directory packageRoot) =>
    readPubspecName(File(p.join(packageRoot.path, 'pubspec.yaml')));
