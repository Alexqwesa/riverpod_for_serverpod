import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:riverpod_for_serverpod_generator/src/discovery/generator_exception.dart';
import 'package:riverpod_for_serverpod_generator/src/discovery/package_config.dart';
import 'package:riverpod_for_serverpod_generator/src/discovery/paths.dart';
import 'package:riverpod_for_serverpod_generator/src/discovery/serverpod_config.dart';
import 'package:riverpod_for_serverpod_generator/src/serverpod_packages.dart';

class ServerpodModuleDescriptor {
  const ServerpodModuleDescriptor({
    required this.packageName,
    required this.nickname,
    required this.serverPackageRoot,
    required this.clientPackageName,
    this.configuredName,
  });

  /// Resolved Dart server package name, e.g. `vsp_identity_server`.
  final String packageName;
  final String nickname;
  final Uri serverPackageRoot;
  final String clientPackageName;

  /// Original `generator.yaml` modules key, if different from [packageName].
  final String? configuredName;
}

String expectedModuleServerPackage(String configuredName) {
  if (configuredName.endsWith('_server')) return configuredName;
  return '${configuredName}_server';
}

PackageConfigEntry? lookupModuleServerPackage(
  PackageConfigIndex packages,
  String configuredName,
) {
  final expected = expectedModuleServerPackage(configuredName);
  return packages[expected] ??
      packages[configuredName] ??
      packages['${configuredName}_server'];
}

ServerpodModuleDescriptor resolveServerpodModule({
  required ServerpodModuleConfig configured,
  required PackageConfigIndex packages,
}) {
  final expected = expectedModuleServerPackage(configured.packageName);
  final entry = lookupModuleServerPackage(packages, configured.packageName);
  if (entry == null) {
    throw GeneratorException(
      unknownModuleMessage(
        configuredName: configured.packageName,
        nickname: configured.nickname,
        expectedServerPackage: expected,
      ),
    );
  }

  final serverRoot = Directory(entry.rootPath);
  final nickname = _resolveModuleNickname(
    configured: configured,
    serverRoot: serverRoot,
  );
  final clientPackageName = resolveModuleClientPackageName(
    serverPackageName: entry.name,
    serverRoot: serverRoot,
    packages: packages,
  );

  return ServerpodModuleDescriptor(
    packageName: entry.name,
    nickname: nickname,
    serverPackageRoot: Directory(entry.rootPath).uri,
    clientPackageName: clientPackageName,
    configuredName: configured.packageName,
  );
}

List<ServerpodModuleDescriptor> resolveConfiguredModules({
  required List<ServerpodModuleConfig> configured,
  required PackageConfigIndex packages,
}) {
  return [
    for (final module in configured)
      resolveServerpodModule(configured: module, packages: packages),
  ];
}

String _resolveModuleNickname({
  required ServerpodModuleConfig configured,
  required Directory serverRoot,
}) {
  if (configured.nickname.trim().isNotEmpty) {
    return configured.nickname.trim();
  }
  final moduleConfig = tryLoadServerpodGeneratorConfig(serverRoot);
  final fromModule = moduleConfig?.nickname?.trim();
  if (fromModule != null && fromModule.isNotEmpty) return fromModule;
  if (configured.nickname.trim().isNotEmpty) return configured.nickname.trim();
  return configured.packageName;
}

String resolveModuleClientPackageName({
  required String serverPackageName,
  required Directory serverRoot,
  required PackageConfigIndex packages,
}) {
  final moduleConfig = tryLoadServerpodGeneratorConfig(serverRoot);
  final clientPath = moduleConfig?.clientPackagePath;
  if (clientPath != null) {
    final clientDir = Directory(
      resolveMaybeRelative(serverRoot.path, clientPath),
    );
    final name = readPubspecNameFromDir(clientDir);
    if (name != null) return name;
  }

  final derived = deriveClientPackageName(serverPackageName);
  if (packages.contains(derived)) return derived;

  return derived;
}

String moduleServerRootPath(ServerpodModuleDescriptor module) =>
    normalizeFsPath(p.fromUri(module.serverPackageRoot));
