import 'package:riverpod_for_serverpod_generator/src/model/endpoint_meta.dart';

enum EndpointOwnerKind {
  project,
  module,
}

/// Endpoints discovered from one Serverpod server package.
class EndpointSource {
  const EndpointSource({
    required this.kind,
    required this.serverPackage,
    required this.clientPackage,
    required this.serverRoot,
    required this.endpoints,
    this.moduleNickname,
  });

  final EndpointOwnerKind kind;

  final String serverPackage;
  final String clientPackage;

  final Uri serverRoot;

  /// `null` for root project endpoints.
  final String? moduleNickname;

  final List<EndpointMeta> endpoints;

  bool get isProject => kind == EndpointOwnerKind.project;

  EndpointSource copyWith({
    EndpointOwnerKind? kind,
    String? serverPackage,
    String? clientPackage,
    Uri? serverRoot,
    List<EndpointMeta>? endpoints,
    String? moduleNickname,
  }) {
    return EndpointSource(
      kind: kind ?? this.kind,
      serverPackage: serverPackage ?? this.serverPackage,
      clientPackage: clientPackage ?? this.clientPackage,
      serverRoot: serverRoot ?? this.serverRoot,
      endpoints: endpoints ?? this.endpoints,
      moduleNickname: moduleNickname ?? this.moduleNickname,
    );
  }
}
