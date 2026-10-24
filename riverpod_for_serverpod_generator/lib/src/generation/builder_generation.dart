import 'dart:io';

import 'package:riverpod_for_serverpod_generator/src/diagnostics.dart';
import 'package:riverpod_for_serverpod_generator/src/discovery/serverpod_config.dart';
import 'package:riverpod_for_serverpod_generator/src/discovery/serverpod_project.dart';
import 'package:riverpod_for_serverpod_generator/src/generation/collect_sources.dart';
import 'package:riverpod_for_serverpod_generator/src/generation/compile_library.dart';
import 'package:riverpod_for_serverpod_generator/src/model/endpoint_meta.dart';

/// `build_runner` still writes the server file. `generate` writes the client.
const builderScannedModulesMessage = '''
Scanned Serverpod modules into this package's lib/src/generated/ref_endpoints.dart.
From this root *_server directory, prefer:
  dart run riverpod_for_serverpod_generator generate
That writes the root client file. Module-only edits may not retrigger
build_runner.
''';

class BuilderGenerationResult {
  const BuilderGenerationResult({
    this.source,
    this.skippedAsModulePackage = false,
    this.includesModules = false,
    this.diagnostics = const [],
  });

  /// Null when this package should not emit (`type: module` or no endpoints).
  final String? source;
  final bool skippedAsModulePackage;
  final bool includesModules;
  final List<ManifestDiagnostic> diagnostics;
}

/// Same library as `generate`, written by `build_runner` into the server
/// package.
///
/// When `config/generator.yaml` lists modules, those packages are scanned from
/// disk. `dart run riverpod_for_serverpod_generator generate` still writes
/// the root client file and always rescans.
Future<BuilderGenerationResult> runBuilderGeneration({
  required Directory serverDir,
  required String serverPackageName,
  required String serverPubspecYaml,
  required String clientPackageName,
  List<EndpointMeta> rootEndpoints = const [],
}) async {
  final config = tryLoadServerpodGeneratorConfig(serverDir);
  if (isServerpodModulePackage(config)) {
    return const BuilderGenerationResult(skippedAsModulePackage: true);
  }

  final CollectedEndpointSources collected;
  if (config != null && config.modules.isNotEmpty) {
    final project = discoverServerpodProject(serverDir);
    collected = await collectSourcesForDiscoveredProject(
      project,
      rootEndpoints: rootEndpoints,
    );
  } else {
    collected = await collectSourcesForSinglePackage(
      serverDir: serverDir,
      serverPackageName: serverPackageName,
      clientPackageName: clientPackageName,
      rootEndpoints: rootEndpoints,
    );
  }

  if (collected.isEmpty) {
    return BuilderGenerationResult(
      includesModules: collected.includesModules,
    );
  }

  final compiled = await compileRefEndpointsLibrary(
    collected: collected,
    serverDir: serverDir,
    serverPubspecYaml: serverPubspecYaml,
  );
  return BuilderGenerationResult(
    source: compiled.source,
    includesModules: collected.includesModules,
    diagnostics: compiled.diagnostics,
  );
}
