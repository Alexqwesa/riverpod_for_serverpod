import 'package:analyzer/dart/ast/ast.dart';

class ImportSpec {
  const ImportSpec({
    required this.uri,
    this.prefix,
    this.shown = const {},
    this.hidden = const {},
  });

  final String uri;
  final String? prefix;
  final Set<String> shown;
  final Set<String> hidden;

  bool get isPrefixed => prefix != null && prefix!.isNotEmpty;

  bool couldExport(String identifier) {
    if (hidden.contains(identifier)) return false;
    if (shown.isNotEmpty && !shown.contains(identifier)) return false;
    return true;
  }
}

/// Imports in one compilation unit, used to attach types to libraries.
class ImportIndex {
  const ImportIndex(this.imports);

  final List<ImportSpec> imports;

  factory ImportIndex.fromUnit(CompilationUnit unit) {
    final imports = <ImportSpec>[];
    for (final directive in unit.directives.whereType<ImportDirective>()) {
      final uri = directive.uri.stringValue?.trim();
      if (uri == null || uri.isEmpty) continue;
      final prefix = directive.prefix?.name;
      final shown = <String>{};
      final hidden = <String>{};
      for (final combinator in directive.combinators) {
        if (combinator is ShowCombinator) {
          shown.addAll(
            combinator.shownNames.map((id) => id.name),
          );
        } else if (combinator is HideCombinator) {
          hidden.addAll(
            combinator.hiddenNames.map((id) => id.name),
          );
        }
      }
      imports.add(
        ImportSpec(
          uri: uri,
          prefix: prefix,
          shown: shown,
          hidden: hidden,
        ),
      );
    }
    return ImportIndex(imports);
  }

  /// Resolves [identifier] (optionally `prefix.Identifier`) to an import URI.
  String? resolveUri(String identifier, {String? prefix}) {
    if (isDartCoreTypeName(identifier) && prefix == null) return null;

    if (prefix != null && prefix.isNotEmpty) {
      for (final spec in imports) {
        if (spec.prefix == prefix && spec.couldExport(identifier)) {
          return spec.uri;
        }
      }
      return null;
    }

    final candidates = [
      for (final spec in imports)
        if (!spec.isPrefixed &&
            spec.couldExport(identifier) &&
            !_ignoreAsModelLibrary(spec.uri))
          spec.uri,
    ];
    if (candidates.length == 1) return candidates.single;
    return null;
  }
}

bool _ignoreAsModelLibrary(String uri) {
  if (uri.startsWith('dart:')) return true;
  if (uri.startsWith('package:serverpod/')) return true;
  if (uri.startsWith('package:serverpod_client/')) return true;
  if (uri.startsWith('package:riverpod_for_serverpod_annotation/')) {
    return true;
  }
  return false;
}

const _dartCoreTypeNames = {
  'void',
  'dynamic',
  'Never',
  'Null',
  'Object',
  'bool',
  'num',
  'int',
  'double',
  'String',
  'List',
  'Map',
  'Set',
  'Iterable',
  'Iterator',
  'Future',
  'Stream',
  'DateTime',
  'Duration',
  'Uri',
  'BigInt',
  'Symbol',
  'Type',
  'Function',
  'Record',
  'Comparable',
  'Pattern',
  'RegExp',
  'Match',
  'RuneIterator',
  'StringBuffer',
  'StringSink',
};

bool isDartCoreTypeName(String name) => _dartCoreTypeNames.contains(name);
