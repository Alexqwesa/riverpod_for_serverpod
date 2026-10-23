import 'dart:io';

import 'package:yaml/yaml.dart';

/// Field names for each Serverpod protocol class under [packageRoot].
///
/// Reads `*.spy.yaml`. Inherited `extends` fields are included. A file that
/// does not parse is skipped so generation can continue.
Future<Map<String, Set<String>>> readProtocolModelFields(
  Directory packageRoot,
) async {
  final models = <String, _ProtocolModel>{};
  final lib = Directory('${packageRoot.path}/lib');
  if (!await lib.exists()) return const {};

  await for (final entity in lib.list(recursive: true, followLinks: true)) {
    if (entity is! File || !entity.path.endsWith('.spy.yaml')) continue;
    final model = _parseSpyModel(await entity.readAsString());
    if (model == null) continue;
    models[model.name] = model;
  }

  return {
    for (final name in models.keys) name: _fieldsOf(name, models, {}),
  };
}

/// Unions field sets when the same class name appears in more than one package.
Map<String, Set<String>> mergeProtocolModelFields(
  Iterable<Map<String, Set<String>>> maps,
) {
  final merged = <String, Set<String>>{};
  for (final map in maps) {
    for (final entry in map.entries) {
      (merged[entry.key] ??= <String>{}).addAll(entry.value);
    }
  }
  return merged;
}

class _ProtocolModel {
  _ProtocolModel({required this.name, required this.fields, this.parent});

  final String name;
  final Set<String> fields;
  final String? parent;
}

_ProtocolModel? _parseSpyModel(String content) {
  final stripped = content
      .split('\n')
      .where((line) => !line.trimLeft().startsWith('###'))
      .join('\n');
  final Object? doc;
  try {
    doc = loadYaml(stripped);
  } catch (_) {
    return null;
  }
  if (doc is! YamlMap) return null;
  final name = doc['class'];
  if (name is! String || name.trim().isEmpty) return null;
  final fields = doc['fields'];
  final names = <String>{};
  if (fields is YamlMap) {
    for (final key in fields.keys) {
      if (key is String && key.trim().isNotEmpty) names.add(key.trim());
    }
  }
  final parent = doc['extends'];
  return _ProtocolModel(
    name: name.trim(),
    fields: names,
    parent: parent is String && parent.trim().isNotEmpty ? parent.trim() : null,
  );
}

Set<String> _fieldsOf(
  String name,
  Map<String, _ProtocolModel> models,
  Set<String> stack,
) {
  final model = models[name];
  if (model == null || !stack.add(name)) return {};
  final fields = {...model.fields};
  final parent = model.parent;
  if (parent != null) fields.addAll(_fieldsOf(parent, models, stack));
  return fields;
}
