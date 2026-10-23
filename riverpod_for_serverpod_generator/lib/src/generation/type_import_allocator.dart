import 'package:riverpod_for_serverpod_generator/src/model/generated_type.dart';

/// Assigns import prefixes only when the same type name comes from two libraries.
class TypeImportAllocator {
  final _librariesByName = <String, Set<String>>{};
  final _libraries = <String>{};
  final _prefixFor = <String, String>{};

  void register(GeneratedType? type) {
    if (type == null) return;
    for (final node in type.flatten) {
      final library = node.library;
      if (library == null || library.isEmpty || library.startsWith('dart:')) {
        continue;
      }
      _libraries.add(library);
      _librariesByName.putIfAbsent(node.name, () => {}).add(library);
    }
  }

  void finalize({String? preferredLibrary}) {
    final needsPrefix = <String>{};
    for (final urls in _librariesByName.values) {
      if (urls.length <= 1) continue;
      final ordered = urls.toList()
        ..sort((a, b) {
          if (a == preferredLibrary) return -1;
          if (b == preferredLibrary) return 1;
          return a.compareTo(b);
        });
      needsPrefix.addAll(ordered.skip(1));
    }

    final usedPrefixes = <String>{};
    for (final library in _libraries) {
      if (!needsPrefix.contains(library)) {
        _prefixFor[library] = '';
        continue;
      }
      var prefix = _prefixFromLibrary(library);
      var n = 2;
      while (!usedPrefixes.add(prefix)) {
        prefix = '${_prefixFromLibrary(library)}_$n';
        n++;
      }
      _prefixFor[library] = prefix;
    }
  }

  String emit(GeneratedType type) {
    var name = type.name;
    final library = type.library;
    if (library != null && library.isNotEmpty) {
      final prefix = _prefixFor[library];
      if (prefix != null && prefix.isNotEmpty) {
        name = '$prefix.$name';
      }
    }
    final args = type.typeArguments.isEmpty
        ? ''
        : '<${type.typeArguments.map(emit).join(', ')}>';
    return '$name$args${type.nullable ? '?' : ''}';
  }

  /// Extra package imports beyond the hardcoded generator imports.
  List<String> importLines({required Set<String> alreadyImported}) {
    final lines = <String>[];
    final urls = _libraries.toList()..sort();
    for (final url in urls) {
      if (alreadyImported.contains(url)) {
        final prefix = _prefixFor[url];
        if (prefix == null || prefix.isEmpty) continue;
      }
      final prefix = _prefixFor[url] ?? '';
      if (prefix.isEmpty) {
        if (alreadyImported.contains(url)) continue;
        lines.add("import '$url';");
      } else {
        lines.add("import '$url' as $prefix;");
      }
    }
    return lines;
  }

  static String _prefixFromLibrary(String library) {
    final package = RegExp(r'^package:([^/]+)/').firstMatch(library)?.group(1);
    final raw = package ?? 'pkg';
    return '_${raw.replaceAll('.', '_')}';
  }
}
