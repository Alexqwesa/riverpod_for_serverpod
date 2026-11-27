import 'package:analyzer/dart/ast/ast.dart';

String namedTypeName(NamedType t) {
  return t.name.lexeme;
}

String classDeclarationName(ClassDeclaration decl) {
  return decl.namePart.typeName.lexeme;
}

String? paramTypeName(FormalParameter p) {
  if (p is! RegularFormalParameter || p.functionTypedSuffix != null) return null;
  final type = p.type;
  return type is NamedType ? namedTypeName(type) : null;
}
