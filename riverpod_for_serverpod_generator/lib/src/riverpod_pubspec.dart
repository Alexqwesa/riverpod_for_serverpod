import 'package:pub_semver/pub_semver.dart';
import 'package:yaml/yaml.dart';

String? constraintStringFromDepValue(Object? value) {
  if (value is String) return value;
  if (value is YamlMap) {
    final v = value['version'];
    if (v is String) return v;
  }
  return null;
}

/// Preferred Riverpod 3 constraint for the client, taken from Flutter/client pubspecs.
///
/// Prefers `flutter_riverpod` / `riverpod` from the Flutter package, then the client.
String? preferredRiverpodConstraint({
  String? flutterPubspecYaml,
  String? clientPubspecYaml,
}) {
  final riverpod3 = VersionConstraint.parse('^3.0.0');
  for (final yaml in [flutterPubspecYaml, clientPubspecYaml]) {
    if (yaml == null) continue;
    final doc = loadYaml(yaml);
    if (doc is! YamlMap) continue;
    for (final sectionName in [
      'dependencies',
      'dev_dependencies',
      'dependency_overrides',
    ]) {
      final section = doc[sectionName];
      if (section is! YamlMap) continue;
      for (final name in ['flutter_riverpod', 'riverpod']) {
        final c = constraintStringFromDepValue(section[name]);
        if (c == null) continue;
        try {
          final constraint = VersionConstraint.parse(c);
          final supported = constraint.intersect(riverpod3);
          if (supported.isEmpty) continue;
          return supported == constraint ? c : supported.toString();
        } on FormatException {
          continue;
        }
      }
    }
  }
  return null;
}
