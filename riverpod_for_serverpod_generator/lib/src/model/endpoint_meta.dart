import 'package:riverpod_for_serverpod_generator/src/model/endpoint_id.dart';
import 'package:riverpod_for_serverpod_generator/src/types.dart';

/// Scanned Serverpod endpoint class and its generatable methods.
class EndpointMeta {
  const EndpointMeta(
    this.name,
    this.methods, {
    this.id,
    this.sourcePath,
  });

  /// Dart class name, e.g. `UserEndpoint`.
  final String name;
  final List<MyMethodMeta> methods;

  /// Package-aware identity. Set after ownership is known.
  final EndpointId? id;

  /// Optional originating file path for diagnostics.
  final String? sourcePath;

  EndpointMeta copyWith({
    String? name,
    List<MyMethodMeta>? methods,
    EndpointId? id,
    String? sourcePath,
  }) {
    return EndpointMeta(
      name ?? this.name,
      methods ?? this.methods,
      id: id ?? this.id,
      sourcePath: sourcePath ?? this.sourcePath,
    );
  }
}
