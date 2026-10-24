/// Canonical identity for an endpoint across the root project and modules.
class EndpointId {
  const EndpointId.project(this.endpoint) : module = null;

  const EndpointId.module({
    required String this.module,
    required this.endpoint,
  });

  /// `null` for root project endpoints.
  final String? module;
  final String endpoint;

  bool get isProject => module == null;

  /// Stable logical ID, e.g. `project:UserEndpoint` or `module:identity:UserEndpoint`.
  String get canonical =>
      isProject ? 'project:$endpoint' : 'module:$module:$endpoint';

  /// Fully qualified mutation identity, e.g. `project:UserEndpoint.sync`
  /// or `module:identity:UserEndpoint.sync`.
  String operationKey(String method) => '$canonical.$method';

  @override
  bool operator ==(Object other) =>
      other is EndpointId && other.canonical == canonical;

  @override
  int get hashCode => canonical.hashCode;

  @override
  String toString() => canonical;
}
