import 'package:riverpod_for_serverpod_generator/src/types.dart';

/// Reconstructs a persisted mutation argument after JSON decode.
///
/// JSON turns `List<String>` into `List<dynamic>` and `DateTime` into a
/// string. Protocol models are maps. Direct casts of those shapes fail.
String decodeMutationRetryArgExpression(MyParamMeta param) {
  return _decodeExpr("args[r'${param.name}']", param.type.replaceAll(' ', ''));
}

String _decodeExpr(String key, String type) {
  final nullable = type.endsWith('?');
  final core = nullable ? type.substring(0, type.length - 1) : type;
  final raw = nullable ? '$key!' : key;

  String wrap(String expr) => nullable ? '$key != null ? $expr : null' : expr;

  switch (core) {
    case 'int':
    case 'num':
      return wrap('($raw as num).toInt()');
    case 'double':
      return wrap('($raw as num).toDouble()');
    case 'String':
      return wrap('$raw as String');
    case 'bool':
      return wrap('$raw as bool');
    case 'DateTime':
      return wrap('DateTime.parse($raw as String)');
  }

  if (core.startsWith('List<') && core.endsWith('>')) {
    final inner = core.substring(5, core.length - 1);
    return wrap(
      '[for (final e in $raw as List) ${_decodeListItem('e', inner)}]',
    );
  }

  return wrap(
    '$core.fromJson(Map<String, Object?>.from($raw as Map))',
  );
}

String _decodeListItem(String name, String inner) {
  switch (inner) {
    case 'int':
    case 'num':
      return '($name as num).toInt()';
    case 'double':
      return '($name as num).toDouble()';
    case 'String':
      return '$name as String';
    case 'bool':
      return '$name as bool';
    case 'DateTime':
      return 'DateTime.parse($name as String)';
  }
  if (inner.startsWith('List<') && inner.endsWith('>')) {
    final nested = inner.substring(5, inner.length - 1);
    return '[for (final i in $name as List) ${_decodeListItem('i', nested)}]';
  }
  return '$inner.fromJson(Map<String, Object?>.from($name as Map))';
}
