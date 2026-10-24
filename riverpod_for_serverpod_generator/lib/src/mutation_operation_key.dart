import 'package:riverpod_for_serverpod_generator/src/model/endpoint_id.dart';
import 'package:riverpod_for_serverpod_generator/src/types.dart';

/// Replay / persist operation key for a mutation.
///
/// Includes the module nickname so two modules can share an endpoint class
/// and method name without colliding.
String mutationOperationKey({
  required String endpointClassName,
  required String methodName,
  String? moduleNickname,
}) {
  final nickname = moduleNickname?.trim();
  final id = (nickname == null || nickname.isEmpty)
      ? EndpointId.project(endpointClassName)
      : EndpointId.module(module: nickname, endpoint: endpointClassName);
  return id.operationKey(methodName);
}

/// Dart expression for the retry queue id (`'opKey'` or `'opKey.$idArg'`).
String mutationQueueIdExpression({
  required String operationKey,
  required MyMethodMeta method,
  required MutationCommandMeta meta,
}) {
  final idArg = meta.idArg;
  if (idArg != null &&
      (method.positionalParams.any((p) => p.name == idArg) ||
          method.namedParams.any((p) => p.name == idArg))) {
    return "'$operationKey.\$$idArg'";
  }
  return "'$operationKey'";
}
