import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:riverpod_for_serverpod_generator/src/discovery/generator_exception.dart';
import 'package:riverpod_for_serverpod_generator/src/discovery/package_config.dart';
import 'package:riverpod_for_serverpod_generator/src/discovery/paths.dart';
import 'package:riverpod_for_serverpod_generator/src/discovery/serverpod_config.dart';
import 'package:riverpod_for_serverpod_generator/src/discovery/serverpod_module.dart';
import 'package:riverpod_for_serverpod_generator/src/serverpod_packages.dart';

class ClientPackageResolution {
  const ClientPackageResolution({
    required this.packageName,
    required this.directory,
    required this.usedFallback,
    this.derivedPackageName,
  });

  final String packageName;
  final Directory directory;
  final bool usedFallback;
  final String? derivedPackageName;
}

class ServerpodProject {
  const ServerpodProject({
    required this.serverRoot,
    required this.serverPackageName,
    required this.client,
    required this.config,
    required this.packageConfig,
    required this.modules,
  });

  final Directory serverRoot;
  final String serverPackageName;
  final ClientPackageResolution client;
  final ServerpodGeneratorConfig config;
  final PackageConfigIndex packageConfig;
  final List<ServerpodModuleDescriptor> modules;
}

/// Discovers the root Serverpod project at [serverRoot].
///
/// Requires `config/generator.yaml`. Throws [GeneratorException] when the
/// project cannot be resolved.
ServerpodProject discoverServerpodProject(
  Directory serverRoot, {
  bool requireConfig = true,
}) {
  final pubspec = File(p.join(serverRoot.path, 'pubspec.yaml'));
  if (!pubspec.existsSync()) {
    throw GeneratorException(
      'Missing pubspec.yaml in ${serverRoot.path}.',
    );
  }
  final serverPackageName = readPubspecName(pubspec);
  if (serverPackageName == null) {
    throw GeneratorException(
      'Unable to determine server package name from pubspec.yaml.',
    );
  }

  final config = tryLoadServerpodGeneratorConfig(serverRoot);
  if (config == null) {
    if (requireConfig) {
      throw GeneratorException(missingRootConfigMessage());
    }
  }

  final packageConfigFile = findPackageConfigFile(serverRoot);
  if (packageConfigFile == null) {
    throw GeneratorException(
      'Unable to find .dart_tool/package_config.json.\n'
      'Run `dart pub get` in the Serverpod project, then retry.',
    );
  }
  final packageConfig = loadPackageConfig(packageConfigFile);

  final resolvedConfig = config ??
      ServerpodGeneratorConfig(
        file: serverpodGeneratorYamlFile(serverRoot),
      );

  final client = resolveClientPackage(
    serverRoot: serverRoot,
    serverPackageName: serverPackageName,
    config: resolvedConfig,
  );

  final modules = resolveConfiguredModules(
    configured: resolvedConfig.modules,
    packages: packageConfig,
  );

  return ServerpodProject(
    serverRoot: serverRoot,
    serverPackageName: serverPackageName,
    client: client,
    config: resolvedConfig,
    packageConfig: packageConfig,
    modules: modules,
  );
}

ClientPackageResolution resolveClientPackage({
  required Directory serverRoot,
  required String serverPackageName,
  required ServerpodGeneratorConfig config,
}) {
  final derived = deriveClientPackageName(serverPackageName);
  final configuredPath = config.clientPackagePath;
  if (configuredPath != null) {
    final dir = Directory(
      resolveMaybeRelative(serverRoot.path, configuredPath),
    );
    if (!dir.existsSync() ||
        !File(p.join(dir.path, 'pubspec.yaml')).existsSync()) {
      throw GeneratorException(
        'Unable to resolve client_package_path `$configuredPath` '
        'from ${serverRoot.path}.',
      );
    }
    final name = readPubspecNameFromDir(dir) ?? derived;
    return ClientPackageResolution(
      packageName: name,
      directory: Directory(normalizeFsPath(dir.path)),
      usedFallback: false,
      derivedPackageName: derived,
    );
  }

  final sibling = siblingPackageDir(serverRoot, derived);
  if (sibling != null) {
    return ClientPackageResolution(
      packageName: derived,
      directory: Directory(normalizeFsPath(sibling.path)),
      usedFallback: true,
      derivedPackageName: derived,
    );
  }

  throw GeneratorException(
    'Unable to resolve client package for `$serverPackageName`.\n'
    'Falling back to derived package name is not possible because '
    '`$derived` was not found next to the server package.',
  );
}

String fallbackClientPackageWarning(String derivedPackageName) => '''
Unable to resolve client_package_path from Serverpod configuration.
Falling back to derived package name: $derivedPackageName.''';
