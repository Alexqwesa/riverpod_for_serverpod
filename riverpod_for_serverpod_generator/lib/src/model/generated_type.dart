/// A Dart type that can retain which library it came from.
class GeneratedType {
  const GeneratedType({
    required this.name,
    this.library,
    this.typeArguments = const [],
    this.nullable = false,
  });

  /// Simple type name, e.g. `User`, `List`, `String`.
  final String name;

  /// Import URI as written in the endpoint file, or a mapped generated import.
  ///
  /// `null` for Dart core types (`String`, `List`, …).
  final String? library;

  final List<GeneratedType> typeArguments;
  final bool nullable;

  bool get isDartCore => library == null || library!.startsWith('dart:');

  String get displayName {
    final args = typeArguments.isEmpty
        ? ''
        : '<${typeArguments.map((t) => t.displayName).join(', ')}>';
    return '$name$args${nullable ? '?' : ''}';
  }

  Iterable<GeneratedType> get flatten sync* {
    yield this;
    for (final argument in typeArguments) {
      yield* argument.flatten;
    }
  }

  GeneratedType mapLibrary(String? Function(String? library) map) {
    return GeneratedType(
      name: name,
      library: map(library),
      typeArguments: [
        for (final argument in typeArguments) argument.mapLibrary(map),
      ],
      nullable: nullable,
    );
  }

  @override
  String toString() => displayName;
}
