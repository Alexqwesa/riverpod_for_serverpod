import 'dart:async';
import 'dart:io';

import 'package:build/build.dart';
import 'package:glob/glob.dart';
import 'package:riverpod_for_serverpod_generator/src/analyzer/endpoint_scanner.dart';
import 'package:riverpod_for_serverpod_generator/src/diagnostics.dart';
import 'package:riverpod_for_serverpod_generator/src/discovery/serverpod_config.dart';
import 'package:riverpod_for_serverpod_generator/src/discovery/serverpod_project.dart';
import 'package:riverpod_for_serverpod_generator/src/generation/builder_generation.dart';
import 'package:riverpod_for_serverpod_generator/src/model/endpoint_meta.dart';
import 'package:riverpod_for_serverpod_generator/src/riverpod_pubspec.dart';
import 'package:riverpod_for_serverpod_generator/src/serverpod_packages.dart';

export 'package:riverpod_for_serverpod_generator/src/generation/riverpod_generator.dart'
    show
        buildGeneratedImportLines,
        collectRequiredDartImports,
        emittedRefCacheForExtension,
        normalizeHookTargets;
export 'package:riverpod_for_serverpod_generator/src/serverpod_packages.dart'
    show deriveClientPackageName, deriveFlutterPackageName;

class RefEndpointBuilder implements Builder {
  @override
  Map<String, List<String>> get buildExtensions => const {
        'pubspec.yaml': ['lib/src/generated/ref_endpoints.dart'],
      };

  @override
  FutureOr<void> build(BuildStep buildStep) async {
    final serverPackageName = buildStep.inputId.package;
    final serverDir = resolveServerPackageDir();
    final clientPackageName = resolveBuilderClientPackageName(
      serverDir: serverDir,
      serverPackageName: serverPackageName,
    );

    final configId =
        AssetId(buildStep.inputId.package, 'config/generator.yaml');
    if (await buildStep.canRead(configId)) {
      await buildStep.readAsString(configId);
    }

    final rootEndpoints = <EndpointMeta>[];
    await for (final id in buildStep.findAssets(Glob('lib/**.dart'))) {
      if (id.path.contains('/generated/')) continue;
      final content = await buildStep.readAsString(id);
      rootEndpoints.addAll(
        scanEndpointsFromSource(content: content, path: id.path),
      );
    }

    final serverPubspecYaml = await buildStep.readAsString(buildStep.inputId);
    final result = await runBuilderGeneration(
      serverDir: serverDir,
      serverPackageName: serverPackageName,
      serverPubspecYaml: serverPubspecYaml,
      clientPackageName: clientPackageName,
      rootEndpoints: rootEndpoints,
    );

    if (result.skippedAsModulePackage) {
      log.info(
        'Skipping ${buildStep.inputId.package}: config/generator.yaml '
        'type is module. From the root *_server directory run '
        '`dart run riverpod_for_serverpod_generator generate`.',
      );
      return;
    }

    for (final diagnostic in result.diagnostics) {
      final message = diagnostic.displayMessage;
      switch (diagnostic.severity) {
        case ManifestDiagnosticSeverity.warning:
          log.warning(message);
        case ManifestDiagnosticSeverity.error:
          log.severe(message);
      }
    }

    final source = result.source;
    if (source == null) return;

    if (result.includesModules) {
      log.info(builderScannedModulesMessage);
    }

    final out = AssetId(
      buildStep.inputId.package,
      'lib/src/generated/ref_endpoints.dart',
    );
    await buildStep.writeAsString(out, source);
  }
}

String resolveBuilderClientPackageName({
  required Directory serverDir,
  required String serverPackageName,
}) {
  final derived = deriveClientPackageName(serverPackageName);
  final config = tryLoadServerpodGeneratorConfig(serverDir);
  if (config == null) return derived;

  try {
    final resolved = resolveClientPackage(
      serverRoot: serverDir,
      serverPackageName: serverPackageName,
      config: config,
    );
    if (resolved.usedFallback) {
      log.warning(fallbackClientPackageWarning(derived));
    }
    return resolved.packageName;
  } catch (_) {
    log.warning(fallbackClientPackageWarning(derived));
    return derived;
  }
}
