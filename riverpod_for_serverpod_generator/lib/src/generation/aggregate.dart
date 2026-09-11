import 'package:riverpod_for_serverpod_generator/src/discovery/generator_exception.dart';
import 'package:riverpod_for_serverpod_generator/src/generation/generated_names.dart';
import 'package:riverpod_for_serverpod_generator/src/generation/invalidate_refs.dart';
import 'package:riverpod_for_serverpod_generator/src/model/endpoint_id.dart';
import 'package:riverpod_for_serverpod_generator/src/model/endpoint_source.dart';

void validateAggregatedSources(List<EndpointSource> sources) {
  _validateDuplicateIds(sources);
  _validateGeneratedNameCollisions(sources);
}

void _validateDuplicateIds(List<EndpointSource> sources) {
  final seen = <String, String>{};
  for (final source in sources) {
    for (final endpoint in source.endpoints) {
      final id = endpoint.id ?? endpointIdFor(source, endpoint);
      final previous = seen[id.canonical];
      if (previous != null) {
        throw GeneratorException(
          'Duplicate canonical endpoint ID:\n\n'
          '  ${id.canonical}\n\n'
          'Sources:\n'
          '  $previous\n'
          '  ${source.serverPackage}: ${endpoint.name}',
        );
      }
      seen[id.canonical] = '${source.serverPackage}: ${endpoint.name}';
    }
  }
}

void _validateGeneratedNameCollisions(List<EndpointSource> sources) {
  final collisions = findGeneratedProviderNameCollisions(sources);
  if (collisions.isEmpty) return;
  final first = collisions.entries.first;
  throw GeneratorException(
    formatProviderCollisionMessage(first.key, first.value),
  );
}

List<EndpointId> collectEndpointIds(List<EndpointSource> sources) {
  return [
    for (final source in sources)
      for (final endpoint in source.endpoints)
        endpoint.id ?? endpointIdFor(source, endpoint),
  ];
}
