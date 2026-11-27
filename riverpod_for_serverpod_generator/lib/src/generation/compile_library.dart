import 'package:riverpod_for_serverpod_generator/src/analyzer/protocol_model_fields.dart';
import 'package:riverpod_for_serverpod_generator/src/diagnostics.dart';
import 'package:riverpod_for_serverpod_generator/src/generation/collect_sources.dart';
import 'package:riverpod_for_serverpod_generator/src/generation/riverpod_generator.dart';
import 'package:riverpod_for_serverpod_generator/src/manifest_builder.dart';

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
  final source = buildRiverpodLibrary(
    sources: collected.sources,
    manifest: manifest,
    clientPackageName: collected.clientPackageName,
  );
  return CompiledRefLibrary(source: source, diagnostics: diagnostics);
}
