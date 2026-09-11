import 'package:riverpod_for_serverpod_generator/src/discovery/generator_exception.dart';
import 'package:riverpod_for_serverpod_generator/src/generation/generated_names.dart';
import 'package:riverpod_for_serverpod_generator/src/model/endpoint_id.dart';
import 'package:riverpod_for_serverpod_generator/src/model/endpoint_meta.dart';
import 'package:riverpod_for_serverpod_generator/src/model/endpoint_source.dart';

class ParsedEndpointReference {
  const ParsedEndpointReference.sameScope(this.endpoint)
      : moduleNickname = null,
        isProject = false,
        isSameScope = true;

  const ParsedEndpointReference.project(this.endpoint)
      : moduleNickname = null,
        isProject = true,
        isSameScope = false;

  const ParsedEndpointReference.module({
    required this.moduleNickname,
    required this.endpoint,
  })  : isProject = false,
        isSameScope = false;

  final String endpoint;
  final String? moduleNickname;
  final bool isProject;
  final bool isSameScope;
}

ParsedEndpointReference parseEndpointReference(String raw) {
  final value = raw.trim();
  if (value.isEmpty) {
    throw GeneratorException('Malformed @RefInvalidate target: empty string.');
  }
  if (value.startsWith('project:')) {
    final endpoint = _normalizeEndpointClassName(value.substring(8));
    if (endpoint.isEmpty) {
      throw GeneratorException('Malformed @RefInvalidate target: `$raw`.');
    }
    return ParsedEndpointReference.project(endpoint);
  }
  if (value.startsWith('module:')) {
    final rest = value.substring(7);
    final colon = rest.indexOf(':');
    if (colon <= 0 || colon >= rest.length - 1) {
      throw GeneratorException('Malformed @RefInvalidate target: `$raw`.');
    }
    final nickname = rest.substring(0, colon).trim();
    final endpoint = _normalizeEndpointClassName(rest.substring(colon + 1));
    if (nickname.isEmpty || endpoint.isEmpty) {
      throw GeneratorException('Malformed @RefInvalidate target: `$raw`.');
    }
    return ParsedEndpointReference.module(
      moduleNickname: nickname,
      endpoint: endpoint,
    );
  }
  return ParsedEndpointReference.sameScope(
    _normalizeEndpointClassName(value),
  );
}

String _normalizeEndpointClassName(String raw) {
  var value = raw.trim();
  if (value.startsWith('Ref')) value = value.substring(3);
  if (value.isEmpty) return value;
  return value.endsWith('Endpoint') ? value : '${value}Endpoint';
}

class _BoundEndpoint {
  const _BoundEndpoint(this.source, this.endpoint);
  final EndpointSource source;
  final EndpointMeta endpoint;
}

_BoundEndpoint? _findEndpoint({
  required ParsedEndpointReference parsed,
  required EndpointSource currentSource,
  required List<EndpointSource> allSources,
}) {
  Iterable<_BoundEndpoint> matches(
    bool Function(EndpointSource, EndpointMeta) test,
  ) sync* {
    for (final source in allSources) {
      for (final endpoint in source.endpoints) {
        if (test(source, endpoint)) {
          yield _BoundEndpoint(source, endpoint);
        }
      }
    }
  }

  if (parsed.isSameScope) {
    for (final endpoint in currentSource.endpoints) {
      if (endpoint.name == parsed.endpoint) {
        return _BoundEndpoint(currentSource, endpoint);
      }
    }
    return null;
  }
  if (parsed.isProject) {
    final found = matches(
      (source, endpoint) =>
          source.kind == EndpointOwnerKind.project &&
          endpoint.name == parsed.endpoint,
    ).toList();
    return found.length == 1 ? found.single : null;
  }
  final found = matches(
    (source, endpoint) =>
        source.kind == EndpointOwnerKind.module &&
        source.moduleNickname == parsed.moduleNickname &&
        endpoint.name == parsed.endpoint,
  ).toList();
  return found.length == 1 ? found.single : null;
}

/// Resolves a `@RefInvalidate` target to a generated class name.
///
/// Unknown or malformed references fall back to the legacy `Ref` prefix so
/// existing single-package output stays compatible.
String resolveInvalidateTarget({
  required String raw,
  required EndpointSource currentSource,
  required List<EndpointSource> allSources,
}) {
  try {
    final parsed = parseEndpointReference(raw);
    final match = _findEndpoint(
      parsed: parsed,
      currentSource: currentSource,
      allSources: allSources,
    );
    if (match != null) {
      return generatedEndpointProviderName(match.source, match.endpoint);
    }
    if (!parsed.isSameScope) {
      final from = currentSource.moduleNickname == null
          ? 'project:${currentSource.serverPackage}'
          : 'module:${currentSource.moduleNickname}';
      throw GeneratorException(
        'Unknown @RefInvalidate target:\n\n  $raw\n\nReferenced from:\n  $from',
      );
    }
  } on GeneratorException {
    rethrow;
  } catch (_) {
    // Fall through to legacy prefixing.
  }
  var value = raw.trim();
  if (value.isEmpty) return value;
  if (!value.startsWith('Ref')) value = 'Ref$value';
  return value;
}

List<String> resolveInvalidateTargets({
  required Iterable<String> targets,
  required EndpointSource currentSource,
  required List<EndpointSource> allSources,
}) {
  final normalized = <String>{};
  for (final raw in targets) {
    final value = raw.trim();
    if (value.isEmpty) continue;
    normalized.add(
      resolveInvalidateTarget(
        raw: value,
        currentSource: currentSource,
        allSources: allSources,
      ),
    );
  }
  return normalized.toList(growable: false);
}

EndpointId endpointIdFor(EndpointSource source, EndpointMeta endpoint) {
  if (source.kind == EndpointOwnerKind.module &&
      source.moduleNickname != null &&
      source.moduleNickname!.trim().isNotEmpty) {
    return EndpointId.module(
      module: source.moduleNickname!.trim(),
      endpoint: endpoint.name,
    );
  }
  return EndpointId.project(endpoint.name);
}

/// Assigns [EndpointId]s and generated `innerProviderName`s on a source.
EndpointSource bindEndpointSource(
  EndpointSource source, {
  List<EndpointSource>? allSources,
}) {
  final sources = allSources ?? [source];
  return source.copyWith(
    endpoints: [
      for (final endpoint in source.endpoints)
        endpoint.copyWith(
          id: endpointIdFor(source, endpoint),
          methods: [
            for (final method in endpoint.methods)
              method
                  .withInnerProviderName(
                    generatedEndpointProviderName(source, endpoint),
                  )
                  .withInvalidateTargets(
                    resolveInvalidateTargets(
                      targets: method.invalidateTargets,
                      currentSource: source,
                      allSources: sources,
                    ),
                  ),
          ],
        ),
    ],
  );
}

List<EndpointSource> bindEndpointSources(List<EndpointSource> sources) {
  return [
    for (final source in sources)
      bindEndpointSource(source, allSources: sources),
  ];
}
