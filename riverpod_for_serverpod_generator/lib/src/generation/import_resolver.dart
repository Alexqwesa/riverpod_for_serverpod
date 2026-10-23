import 'package:riverpod_for_serverpod_generator/src/model/endpoint_source.dart';
import 'package:riverpod_for_serverpod_generator/src/model/generated_type.dart';
import 'package:riverpod_for_serverpod_generator/src/serverpod_packages.dart';

/// Public import used for generated `ref_endpoints.dart` in [clientPackage].
///
/// The root client barrel typically exports `ref_endpoints.dart`, so the root
/// protocol is imported from `src/protocol/protocol.dart` to avoid a cycle.
String clientProtocolImport({
  required String clientPackage,
  required String rootClientPackage,
}) {
  if (clientPackage == rootClientPackage) {
    return 'package:$clientPackage/src/protocol/protocol.dart';
  }
  return 'package:$clientPackage/$clientPackage.dart';
}

/// Maps a type library URI from server endpoint source to a client-side import.
String? resolveGeneratedLibrary({
  required String? sourceUri,
  required EndpointSource owner,
  required String rootClientPackage,
  required List<EndpointSource> allSources,
}) {
  if (sourceUri == null || sourceUri.isEmpty) return null;
  if (sourceUri.startsWith('dart:')) return null;

  final posix = sourceUri.replaceAll('\\', '/');

  if (!posix.startsWith('package:') && _looksLikeProtocol(posix)) {
    return clientProtocolImport(
      clientPackage: owner.clientPackage,
      rootClientPackage: rootClientPackage,
    );
  }

  for (final source in _ownerFirst(owner, allSources)) {
    if (_isServerPackageUri(posix, source.serverPackage) ||
        (posix.startsWith('package:${source.serverPackage}/') &&
            _looksLikeProtocol(posix))) {
      return clientProtocolImport(
        clientPackage: source.clientPackage,
        rootClientPackage: rootClientPackage,
      );
    }
  }

  final packageMatch = RegExp(r'^package:([^/]+)/').firstMatch(posix);
  if (packageMatch == null) return sourceUri;

  final packageName = packageMatch.group(1)!;
  if (packageName == rootClientPackage ||
      packageName == owner.clientPackage ||
      allSources.any((source) => source.clientPackage == packageName)) {
    return clientProtocolImport(
      clientPackage: packageName,
      rootClientPackage: rootClientPackage,
    );
  }
  if (packageName.endsWith('_server')) {
    return clientProtocolImport(
      clientPackage: deriveClientPackageName(packageName),
      rootClientPackage: rootClientPackage,
    );
  }
  if (posix.contains('/src/')) {
    return 'package:$packageName/$packageName.dart';
  }
  return posix;
}

List<EndpointSource> mapSourcesTypeLibraries(
  List<EndpointSource> sources, {
  required String rootClientPackage,
}) {
  return [
    for (final source in sources)
      source.copyWith(
        endpoints: [
          for (final endpoint in source.endpoints)
            endpoint.copyWith(
              methods: [
                for (final method in endpoint.methods)
                  method.mapGeneratedLibraries(
                    (type) => mapTypeLibraries(
                      type: type,
                      owner: source,
                      rootClientPackage: rootClientPackage,
                      allSources: sources,
                    ),
                  ),
              ],
            ),
        ],
      ),
  ];
}

GeneratedType mapTypeLibraries({
  required GeneratedType type,
  required EndpointSource owner,
  required String rootClientPackage,
  required List<EndpointSource> allSources,
}) {
  return type.mapLibrary(
    (library) => resolveGeneratedLibrary(
      sourceUri: library,
      owner: owner,
      rootClientPackage: rootClientPackage,
      allSources: allSources,
    ),
  );
}

bool _looksLikeProtocol(String uri) {
  return uri.endsWith('generated/protocol.dart') ||
      uri.endsWith('/protocol.dart') ||
      uri == 'protocol.dart';
}

bool _isServerPackageUri(String uri, String serverPackage) {
  return uri.startsWith('package:$serverPackage/');
}

Iterable<EndpointSource> _ownerFirst(
  EndpointSource owner,
  List<EndpointSource> allSources,
) sync* {
  yield owner;
  for (final source in allSources) {
    if (identical(source, owner)) continue;
    if (source.serverPackage == owner.serverPackage) continue;
    yield source;
  }
}
