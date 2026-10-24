import 'dart:io';

import 'package:riverpod_for_serverpod_generator/src/analyzer/endpoint_scanner.dart';
import 'package:riverpod_for_serverpod_generator/src/discovery/paths.dart';
import 'package:riverpod_for_serverpod_generator/src/discovery/serverpod_config.dart';
import 'package:riverpod_for_serverpod_generator/src/discovery/serverpod_module.dart';
import 'package:riverpod_for_serverpod_generator/src/discovery/serverpod_project.dart';
import 'package:riverpod_for_serverpod_generator/src/generation/aggregate.dart';
import 'package:riverpod_for_serverpod_generator/src/generation/invalidate_refs.dart';
import 'package:riverpod_for_serverpod_generator/src/model/endpoint_meta.dart';
import 'package:riverpod_for_serverpod_generator/src/model/endpoint_source.dart';

/// Bound endpoint sources for one generation run.
class CollectedEndpointSources {
  const CollectedEndpointSources({
    required this.sources,
    required this.protocolRoots,
    required this.serverPackageName,
    required this.clientPackageName,
    this.clientDir,
    this.skippedAsModulePackage = false,
    this.includesModules = false,
  });

  /// Root source first, then each configured module.
  final List<EndpointSource> sources;
  final List<Directory> protocolRoots;
  final String serverPackageName;
  final String clientPackageName;
  final Directory? clientDir;

  /// True when this package is `type: module` and should not emit on its own.
  final bool skippedAsModulePackage;
  final bool includesModules;

  bool get isEmpty => sources.every((source) => source.endpoints.isEmpty);

  List<(String nickname, String packageName, int endpointCount)>
      get moduleSummaries => [
            for (final source in sources)
              if (source.kind == EndpointOwnerKind.module &&
                  source.moduleNickname != null)
                (
                  source.moduleNickname!,
                  source.serverPackage,
                  source.endpoints.length,
                ),
          ];
}

bool isServerpodModulePackage(ServerpodGeneratorConfig? config) =>
    config?.type == 'module';

/// Root + configured modules. [rootEndpoints] skips a disk scan of the root.
Future<CollectedEndpointSources> collectSourcesForDiscoveredProject(
  ServerpodProject project, {
  List<EndpointMeta>? rootEndpoints,
}) async {
  final endpoints =
      rootEndpoints ?? await scanEndpoints(packageRoot: project.serverRoot);
  final rootSource = EndpointSource(
    kind: EndpointOwnerKind.project,
    serverPackage: project.serverPackageName,
    clientPackage: project.client.packageName,
    serverRoot: directoryUri(project.serverRoot),
    endpoints: endpoints,
  );

  final moduleSources = <EndpointSource>[];
  final packageRoots = <Directory>[project.serverRoot];
  for (final module in project.modules) {
    final serverRoot = Directory(moduleServerRootPath(module));
    packageRoots.add(serverRoot);
    moduleSources.add(
      EndpointSource(
        kind: EndpointOwnerKind.module,
        serverPackage: module.packageName,
        clientPackage: module.clientPackageName,
        serverRoot: directoryUri(serverRoot),
        moduleNickname: module.nickname,
        endpoints: await scanEndpoints(packageRoot: serverRoot),
      ),
    );
  }

  final bound = bindEndpointSources([rootSource, ...moduleSources]);
  validateAggregatedSources(bound);

  return CollectedEndpointSources(
    sources: bound,
    protocolRoots: packageRoots,
    serverPackageName: project.serverPackageName,
    clientPackageName: project.client.packageName,
    clientDir: project.client.directory,
    includesModules: project.modules.isNotEmpty,
  );
}

/// Current package only. Used by `build_runner` when no modules are listed.
Future<CollectedEndpointSources> collectSourcesForSinglePackage({
  required Directory serverDir,
  required String serverPackageName,
  required String clientPackageName,
  List<EndpointMeta>? rootEndpoints,
  Directory? clientDir,
}) async {
  final endpoints =
      rootEndpoints ?? await scanEndpoints(packageRoot: serverDir);
  final source = bindEndpointSource(
    EndpointSource(
      kind: EndpointOwnerKind.project,
      serverPackage: serverPackageName,
      clientPackage: clientPackageName,
      serverRoot: directoryUri(serverDir),
      endpoints: endpoints,
    ),
  );
  validateAggregatedSources([source]);
  return CollectedEndpointSources(
    sources: [source],
    protocolRoots: [serverDir],
    serverPackageName: serverPackageName,
    clientPackageName: clientPackageName,
    clientDir: clientDir,
  );
}
