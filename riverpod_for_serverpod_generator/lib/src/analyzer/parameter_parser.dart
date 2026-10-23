import 'package:analyzer/dart/ast/ast.dart';
import 'package:riverpod_for_serverpod_generator/src/analyzer/import_index.dart';
import 'package:riverpod_for_serverpod_generator/src/analyzer/type_parser.dart';
import 'package:riverpod_for_serverpod_generator/src/model/generated_type.dart';

class ParsedParam {
  const ParsedParam({
    required this.name,
    required this.type,
    required this.isNamed,
    this.defaultValue,
    this.generatedType,
  });

  final String name;
  final String type;
  final bool isNamed;
  final String? defaultValue;
  final GeneratedType? generatedType;
}

bool hasServerpodSessionParameter(List<ParsedParam> params) {
  if (params.isEmpty) return false;
  final generated = params.first.generatedType;
  if (generated != null) {
    return generated.name == 'Session';
  }
  final type = params.first.type;
  return type == 'Session' || type.endsWith('.Session');
}

List<ParsedParam> parseParametersFromMethod(
  MethodDeclaration method, {
  ImportIndex? imports,
}) {
  final parsed = <ParsedParam>[];
  final parameters = method.parameters?.parameters;
  if (parameters == null) return parsed;
  for (final parameter in parameters) {
    final single = parseFormalParameter(
      parameter,
      imports: imports ?? const ImportIndex([]),
    );
    if (single != null) {
      parsed.add(single);
    }
  }
  return parsed;
}

ParsedParam? parseFormalParameter(
  FormalParameter parameter, {
  required ImportIndex imports,
}) {
  var node = parameter;
  String? defaultValue;
  if (node is DefaultFormalParameter) {
    defaultValue = node.defaultValue?.toSource();
    node = node.parameter;
  }

  TypeAnnotation? typeAnn;
  String? name;
  if (node is SimpleFormalParameter) {
    typeAnn = node.type;
    name = node.name?.lexeme;
  } else if (node is FieldFormalParameter) {
    typeAnn = node.type;
    name = node.name.lexeme;
  } else if (node is SuperFormalParameter) {
    typeAnn = node.type;
    name = node.name.lexeme;
  }

  if (name == null || name.isEmpty) {
    return parseSingleParam(parameter.toSource(), parameter.isNamed);
  }

  final generated = parseTypeAnnotation(typeAnn, imports: imports);
  final type = generated?.displayName ?? typeAnn?.toSource() ?? '';
  if (type.isEmpty) {
    return parseSingleParam(parameter.toSource(), parameter.isNamed);
  }

  return ParsedParam(
    name: name,
    type: type,
    isNamed: parameter.isNamed,
    defaultValue: defaultValue,
    generatedType: generated,
  );
}

ParsedParam? parseSingleParam(String source, bool isNamed) {
  source = source.trim();
  if (source.startsWith('required ')) {
    source = source.substring('required '.length).trim();
  }
  if (source.startsWith('covariant ')) {
    source = source.substring('covariant '.length).trim();
  }
  if (source.startsWith('final ')) {
    source = source.substring('final '.length).trim();
  }

  String? defaultValue;
  final eqIndex = topLevelIndexOf(source, '=');
  if (eqIndex >= 0) {
    defaultValue = source.substring(eqIndex + 1).trim();
    source = source.substring(0, eqIndex).trim();
  }

  final match = RegExp(r'(.+)\s+([A-Za-z_]\w*)$').firstMatch(source);
  if (match == null) return null;

  return ParsedParam(
    name: match.group(2)!.trim(),
    type: match.group(1)!.trim(),
    isNamed: isNamed,
    defaultValue: defaultValue,
  );
}

int topLevelIndexOf(String source, String char) {
  var angle = 0;
  var round = 0;
  var square = 0;
  var curly = 0;
  for (var i = 0; i < source.length; i++) {
    final ch = source[i];
    switch (ch) {
      case '<':
        angle++;
      case '>':
        if (angle > 0) angle--;
      case '(':
        round++;
      case ')':
        if (round > 0) round--;
      case '[':
        square++;
      case ']':
        if (square > 0) square--;
      case '{':
        curly++;
      case '}':
        if (curly > 0) curly--;
    }
    if (ch == char && angle == 0 && round == 0 && square == 0 && curly == 0) {
      return i;
    }
  }
  return -1;
}
