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

List<_BoundEndpoint> _matchingEndpoints({
  required ParsedEndpointReference parsed,
  required EndpointSource currentSource,
  required List<EndpointSource> allSources,
}) {
  if (parsed.isSameScope) {
    return [
      for (final endpoint in currentSource.endpoints)
        if (endpoint.name == parsed.endpoint)
          _BoundEndpoint(currentSource, endpoint),
    ];
  }
  if (parsed.isProject) {
    return [
      for (final source in allSources)
        if (source.kind == EndpointOwnerKind.project)
          for (final endpoint in source.endpoints)
            if (endpoint.name == parsed.endpoint)
              _BoundEndpoint(source, endpoint),
    ];
  }
  return [
    for (final source in allSources)
      if (source.kind == EndpointOwnerKind.module &&
          source.moduleNickname == parsed.moduleNickname)
        for (final endpoint in source.endpoints)
          if (endpoint.name == parsed.endpoint)
            _BoundEndpoint(source, endpoint),
  ];
}

Set<String> _moduleNicknames(List<EndpointSource> sources) {
  return {
    for (final source in sources)
      if (source.kind == EndpointOwnerKind.module &&
          source.moduleNickname != null &&
          source.moduleNickname!.trim().isNotEmpty)
        source.moduleNickname!.trim(),
  };
}

String invalidateReferencedFrom({
  required EndpointSource source,
  required EndpointMeta endpoint,
  required String methodName,
}) {
  final nickname = source.moduleNickname?.trim();
  if (nickname != null && nickname.isNotEmpty) {
    return '$nickname:${endpoint.name}.$methodName';
  }
  return '${endpoint.name}.$methodName';
}

String unknownInvalidateTargetMessage({
  required String raw,
  required String from,
  String? detail,
}) {
  final detailBlock = detail == null ? '' : '\n\n$detail';
  return 'Unknown @RefInvalidate target:\n\n  $raw\n\n'
      'Referenced from:\n  $from$detailBlock';
}

/// Resolves a `@RefInvalidate` target to a generated class name.
///
/// Logical refs are stored at scan time and resolved here, after every
/// package has been discovered. Missing, malformed, or ambiguous targets fail.
String resolveInvalidateTarget({
  required String raw,
  required EndpointSource currentSource,
  required EndpointMeta currentEndpoint,
  required String currentMethodName,
  required List<EndpointSource> allSources,
}) {
  final from = invalidateReferencedFrom(
    source: currentSource,
    endpoint: currentEndpoint,
    methodName: currentMethodName,
  );
  final ParsedEndpointReference parsed;
  try {
    parsed = parseEndpointReference(raw);
  } on GeneratorException catch (e) {
    throw GeneratorException('${e.message}\n\nReferenced from:\n  $from');
  }

  if (!parsed.isSameScope &&
      !parsed.isProject &&
      parsed.moduleNickname != null) {
    final nicknames = _moduleNicknames(allSources);
    if (!nicknames.contains(parsed.moduleNickname)) {
      throw GeneratorException(
        unknownInvalidateTargetMessage(
          raw: raw,
          from: from,
          detail: 'Unknown module nickname: ${parsed.moduleNickname}.',
        ),
      );
    }
  }

  final found = _matchingEndpoints(
    parsed: parsed,
    currentSource: currentSource,
    allSources: allSources,
  );
  if (found.length == 1) {
    return generatedEndpointProviderName(
        found.single.source, found.single.endpoint);
  }
  if (found.length > 1) {
    final sources = found
        .map((match) =>
            '  ${match.source.serverPackage}: ${match.endpoint.name}')
        .join('\n');
    throw GeneratorException(
      unknownInvalidateTargetMessage(
        raw: raw,
        from: from,
        detail: 'Ambiguous endpoint reference:\n$sources',
      ),
    );
  }

  final hint = parsed.isSameScope
      ? 'A bare name is resolved in the same project/module. '
          'Use project:<Endpoint> or module:<nickname>:<Endpoint> '
          'for a different package.'
      : null;
  throw GeneratorException(
    unknownInvalidateTargetMessage(raw: raw, from: from, detail: hint),
  );
}

List<String> resolveInvalidateTargets({
  required Iterable<String> targets,
  required EndpointSource currentSource,
  required EndpointMeta currentEndpoint,
  required String currentMethodName,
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
        currentEndpoint: currentEndpoint,
        currentMethodName: currentMethodName,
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
                      currentEndpoint: endpoint,
                      currentMethodName: method.name,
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
