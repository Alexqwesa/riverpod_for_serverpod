import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

class ServerpodModuleConfig {
  const ServerpodModuleConfig({
    required this.packageName,
    required this.nickname,
  });

  /// Key from `generator.yaml` `modules:`, e.g. `vsp_identity`.
  final String packageName;
  final String nickname;
}

class ServerpodGeneratorConfig {
  const ServerpodGeneratorConfig({
    required this.file,
    this.type,
    this.nickname,
    this.clientPackagePath,
    this.modules = const [],
  });

  final File file;
  final String? type;
  final String? nickname;
  final String? clientPackagePath;
  final List<ServerpodModuleConfig> modules;
}

File serverpodGeneratorYamlFile(Directory serverRoot) =>
    File(p.join(serverRoot.path, 'config', 'generator.yaml'));

ServerpodGeneratorConfig? tryLoadServerpodGeneratorConfig(
    Directory serverRoot) {
  final file = serverpodGeneratorYamlFile(serverRoot);
  if (!file.existsSync()) return null;
  return loadServerpodGeneratorConfig(file);
}

ServerpodGeneratorConfig loadServerpodGeneratorConfig(File file) {
  final doc = loadYaml(file.readAsStringSync());
  if (doc is! YamlMap) {
    return ServerpodGeneratorConfig(file: file);
  }

  final type = _string(doc['type']);
  final nickname = _string(doc['nickname']);
  final clientPackagePath = _string(doc['client_package_path']);
  final modules = <ServerpodModuleConfig>[];
  final rawModules = doc['modules'];
  if (rawModules is YamlMap) {
    for (final entry in rawModules.entries) {
      final name = entry.key.toString().trim();
      if (name.isEmpty) continue;
      var moduleNickname = name;
      final value = entry.value;
      if (value is YamlMap) {
        moduleNickname = _string(value['nickname']) ?? name;
      } else if (value is String && value.trim().isNotEmpty) {
        moduleNickname = value.trim();
      }
      modules.add(
        ServerpodModuleConfig(packageName: name, nickname: moduleNickname),
      );
    }
  }

  return ServerpodGeneratorConfig(
    file: file,
    type: type,
    nickname: nickname,
    clientPackagePath: clientPackagePath,
    modules: modules,
  );
}

const generatePreferredWhenModulesMessage = '''
This project lists Serverpod modules in config/generator.yaml.
From this root *_server directory, prefer:
  dart run riverpod_for_serverpod_generator generate
That writes lib/ref_endpoints.dart in the root client (not
`serverpod generate`). build_runner scans modules into this package's
lib/src/generated/ref_endpoints.dart; copy_ref_endpoints only copies
that server file. Module-only edits may not retrigger build_runner;
this generate command always rescans.
''';

/// Hint when [copy_ref_endpoints] is run on a project that lists modules.
String? generatePreferredWhenModulesHint(Directory serverRoot) {
  final config = tryLoadServerpodGeneratorConfig(serverRoot);
  if (config == null || config.modules.isEmpty) return null;
  return generatePreferredWhenModulesMessage;
}

String? _string(Object? value) {
  if (value == null) return null;
  final text = value.toString().trim();
  return text.isEmpty ? null : text;
}
