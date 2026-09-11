import 'package:riverpod_for_serverpod_generator/src/analyzer/endpoint_scanner.dart';
import 'package:riverpod_for_serverpod_generator/src/model/endpoint_meta.dart';
import 'package:riverpod_for_serverpod_generator/src/types.dart';

EndpointManifestMeta buildEndpointManifestFromSource({
  required String content,
  String? path,
}) {
  return buildManifestFromEndpoints(
    scanEndpointsFromSource(content: content, path: path),
  );
}

EndpointManifestMeta buildManifestFromEndpoints(
  Iterable<EndpointMeta> endpoints,
) {
  return EndpointManifestMeta([
    for (final endpoint in endpoints)
      EndpointManifestEntry(
        name: endpoint.name,
        methods: [
          for (final method in endpoint.methods)
            MethodManifestEntry(
              name: method.name,
              returnType: method.returnType,
              positionalParams: method.positionalParams,
              namedParams: method.namedParams,
              cachedQuery: method.cachedQuery,
              mutationCommand: method.mutationCommand,
              validateStrings: method.validateStrings,
              validateNumbers: method.validateNumbers,
              validateLists: method.validateLists,
            ),
        ],
      ),
  ]);
}

EndpointManifestMeta mergeManifests(Iterable<EndpointManifestMeta> manifests) {
  return EndpointManifestMeta([
    for (final manifest in manifests) ...manifest.endpoints,
  ]);
}
