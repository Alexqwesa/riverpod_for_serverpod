import 'package:analyzer/dart/ast/ast.dart';
import 'package:riverpod_for_serverpod_generator/src/analyzer/import_index.dart';
import 'package:riverpod_for_serverpod_generator/src/ast_helpers.dart';
import 'package:riverpod_for_serverpod_generator/src/model/generated_type.dart';

GeneratedType? parseTypeAnnotation(
  TypeAnnotation? type, {
  required ImportIndex imports,
}) {
  if (type == null) return null;
  final nullable = type.question != null;

  if (type is NamedType) {
    final name = namedTypeName(type);
    if (name.isEmpty) return null;
    final prefix = _namedTypePrefix(type);
    final library = isDartCoreTypeName(name)
        ? null
        : imports.resolveUri(name, prefix: prefix);
    final args = <GeneratedType>[];
    final typeArgs = type.typeArguments?.arguments;
    if (typeArgs != null) {
      for (final argument in typeArgs) {
        args.add(
          parseTypeAnnotation(argument, imports: imports) ??
              GeneratedType(name: argument.toSource()),
        );
      }
    }
    return GeneratedType(
      name: name,
      library: library,
      typeArguments: args,
      nullable: nullable,
    );
  }

  return GeneratedType(
    name: type.toSource().replaceAll('?', '').trim(),
    nullable: nullable || type.toSource().trim().endsWith('?'),
  );
}

String? _namedTypePrefix(NamedType type) {
  final prefix = type.importPrefix;
  if (prefix == null) return null;
  final name = prefix.name.lexeme.trim();
  return name.isEmpty ? null : name;
}
