import 'dart:io';

import 'package:riverpod_for_serverpod_generator/src/analyzer/protocol_model_fields.dart';
import 'package:riverpod_for_serverpod_generator/src/diagnostics.dart';
import 'package:riverpod_for_serverpod_generator/src/generation/collect_sources.dart';
import 'package:riverpod_for_serverpod_generator/src/generation/riverpod_generator.dart';
import 'package:riverpod_for_serverpod_generator/src/manifest_builder.dart';
import 'package:riverpod_for_serverpod_generator/src/riverpod_pubspec.dart';

class CompiledRefLibrary {
  const CompiledRefLibrary({
    required this.source,
    required this.diagnostics,
  });

  final String source;
  final List<ManifestDiagnostic> diagnostics;
}

/// Builds `ref_endpoints.dart` source from already-bound [collected] sources.
Future<CompiledRefLibrary> compileRefEndpointsLibrary({
  required CollectedEndpointSources collected,
  required Directory serverDir,
  required String serverPubspecYaml,
}) async {
  final manifest = buildManifestFromEndpoints([
    for (final source in collected.sources) ...source.endpoints,
  ]);
  final protocolFields = mergeProtocolModelFields([
    for (final root in collected.protocolRoots)
      await readProtocolModelFields(root),
  ]);
  final diagnostics = validateEndpointManifest(
    manifest,
    protocolFields: protocolFields,
  );
  final emitProviderRetry = await resolveEmitProviderRetry(
    serverDir: serverDir,
    serverPackageName: collected.serverPackageName,
    serverPubspecYaml: serverPubspecYaml,
    clientDir: collected.clientDir,
  );
  final source = buildRiverpodLibrary(
    sources: collected.sources,
    manifest: manifest,
    clientPackageName: collected.clientPackageName,
    emitProviderRetry: emitProviderRetry,
  );
  return CompiledRefLibrary(source: source, diagnostics: diagnostics);
}
