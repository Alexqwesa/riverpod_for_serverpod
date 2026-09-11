import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:riverpod_for_serverpod_generator/src/discovery/paths.dart';

class PackageConfigEntry {
  const PackageConfigEntry({
    required this.name,
    required this.rootUri,
    required this.rootPath,
  });

  final String name;
  final Uri rootUri;
  final String rootPath;
}

class PackageConfigIndex {
  const PackageConfigIndex({
    required this.file,
    required this.packages,
  });

  final File file;
  final Map<String, PackageConfigEntry> packages;

  PackageConfigEntry? operator [](String name) => packages[name];

  bool contains(String name) => packages.containsKey(name);
}

/// Walks from [start] toward the filesystem root looking for
/// `.dart_tool/package_config.json`.
File? findPackageConfigFile(Directory start) {
  var dir = start.absolute;
  while (true) {
    final candidate =
        File(p.join(dir.path, '.dart_tool', 'package_config.json'));
    if (candidate.existsSync()) return candidate;
    final parent = dir.parent;
    if (parent.path == dir.path) return null;
    dir = parent;
  }
}

PackageConfigIndex loadPackageConfig(File file) {
  final json = jsonDecode(file.readAsStringSync());
  if (json is! Map) {
    throw FormatException(
      'Invalid package_config.json: expected a JSON object at ${file.path}',
    );
  }
  final rawPackages = json['packages'];
  if (rawPackages is! List) {
    throw FormatException(
      'Invalid package_config.json: missing packages list at ${file.path}',
    );
  }

  final configDirUri = Directory(p.dirname(file.absolute.path)).uri;
  final packages = <String, PackageConfigEntry>{};
  for (final raw in rawPackages) {
    if (raw is! Map) continue;
    final name = raw['name'];
    final rootUriRaw = raw['rootUri'];
    if (name is! String || name.isEmpty) continue;
    if (rootUriRaw is! String || rootUriRaw.isEmpty) continue;
    final rootUri = _resolveRootUri(configDirUri, rootUriRaw);
    packages[name] = PackageConfigEntry(
      name: name,
      rootUri: rootUri,
      rootPath: normalizeFsPath(p.fromUri(rootUri)),
    );
  }

  return PackageConfigIndex(file: file, packages: packages);
}

Uri _resolveRootUri(Uri packageConfigDir, String rootUri) {
  final parsed = Uri.parse(rootUri);
  if (parsed.hasScheme) return parsed;
  return packageConfigDir.resolve(rootUri);
}

PackageConfigIndex? tryLoadPackageConfig(Directory start) {
  final file = findPackageConfigFile(start);
  if (file == null) return null;
  return loadPackageConfig(file);
}
