import 'package:recase/recase.dart';
import 'package:riverpod_for_serverpod_generator/src/model/endpoint_meta.dart';
import 'package:riverpod_for_serverpod_generator/src/model/endpoint_source.dart';

/// Camel-case client RPC field for an endpoint class, e.g. `UserEndpoint` → `user`.
String endpointClientFieldName(String endpointClass) {
  final baseName = endpointClass.replaceAll(RegExp(r'Endpoint$'), '');
  return ReCase(baseName).camelCase;
}

/// Generated Riverpod holder class, e.g. `RefUserEndpoint` or `RefIdentityUserEndpoint`.
String generatedEndpointProviderName(
  EndpointSource source,
  EndpointMeta endpoint,
) {
  if (source.kind == EndpointOwnerKind.project ||
      source.moduleNickname == null ||
      source.moduleNickname!.trim().isEmpty) {
    return 'Ref${endpoint.name}';
  }
  final prefix = ReCase(source.moduleNickname!.trim()).pascalCase;
  return 'Ref$prefix${endpoint.name}';
}

/// Mutation command helper class, e.g. `RefUserEndpointCommands`.
String generatedCommandsClassName(
  EndpointSource source,
  EndpointMeta endpoint,
) =>
    '${generatedEndpointProviderName(source, endpoint)}Commands';

/// Mutation controller class derived from the generated provider name.
///
/// Root `UserEndpoint` → `UserMutationController`.
/// Module nickname `identity` + `UserEndpoint` → `IdentityUserMutationController`.
String generatedMutationControllerName(
  EndpointSource source,
  EndpointMeta endpoint,
) {
  final provider = generatedEndpointProviderName(source, endpoint);
  final withoutRef =
      provider.startsWith('Ref') ? provider.substring(3) : provider;
  final baseName = withoutRef.replaceAll(RegExp(r'Endpoint$'), '');
  return '${ReCase(baseName).pascalCase}MutationController';
}

String generatedMutationControllerProviderName(
  EndpointSource source,
  EndpointMeta endpoint,
) {
  final className = generatedMutationControllerName(source, endpoint);
  return '${ReCase(className).camelCase}Provider';
}

/// Detects generated provider class names that would collide.
Map<String, List<String>> findGeneratedProviderNameCollisions(
  List<EndpointSource> sources,
) {
  final byName = <String, List<String>>{};
  for (final source in sources) {
    for (final endpoint in source.endpoints) {
      final name = generatedEndpointProviderName(source, endpoint);
      final label = source.moduleNickname == null
          ? '${source.serverPackage}: ${endpoint.name}'
          : '${source.serverPackage}: ${endpoint.name} (nickname: ${source.moduleNickname})';
      byName.putIfAbsent(name, () => []).add(label);
    }
  }
  byName.removeWhere((_, labels) => labels.length < 2);
  return byName;
}

String formatProviderCollisionMessage(
  String generatedName,
  List<String> sources,
) {
  final sourceLines = sources.map((s) => '  $s').join('\n');
  return '''
Generated provider name collision:

  $generatedName

Sources:
$sourceLines

Rename the module nickname or endpoint.''';
}
