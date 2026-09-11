import 'package:riverpod_for_serverpod_generator/src/generation/generated_names.dart';
import 'package:riverpod_for_serverpod_generator/src/model/endpoint_source.dart';

sealed class ClientEndpointTarget {
  const ClientEndpointTarget();

  String buildAccessor(String endpointField);
}

final class ProjectClientEndpointTarget extends ClientEndpointTarget {
  const ProjectClientEndpointTarget();

  @override
  String buildAccessor(String endpointField) => endpointField;
}

final class ModuleClientEndpointTarget extends ClientEndpointTarget {
  const ModuleClientEndpointTarget(this.nickname);

  final String nickname;

  @override
  String buildAccessor(String endpointField) =>
      'modules.$nickname.$endpointField';
}

ClientEndpointTarget clientEndpointTargetFor(EndpointSource source) {
  final nickname = source.moduleNickname;
  if (source.kind == EndpointOwnerKind.module &&
      nickname != null &&
      nickname.trim().isNotEmpty) {
    return ModuleClientEndpointTarget(nickname.trim());
  }
  return const ProjectClientEndpointTarget();
}

/// Full client RPC path after `clientProvider`, e.g. `user` or `modules.identity.user`.
String clientAccessorFor(EndpointSource source, String endpointClassName) {
  final field = endpointClientFieldName(endpointClassName);
  return clientEndpointTargetFor(source).buildAccessor(field);
}
