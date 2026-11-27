import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:path/path.dart' as p;
import 'package:riverpod_for_serverpod_generator/src/analyzer/import_index.dart';
import 'package:riverpod_for_serverpod_generator/src/analyzer/parameter_parser.dart';
import 'package:riverpod_for_serverpod_generator/src/analyzer/type_parser.dart';
import 'package:riverpod_for_serverpod_generator/src/ast_helpers.dart';
import 'package:riverpod_for_serverpod_generator/src/model/endpoint_meta.dart';
import 'package:riverpod_for_serverpod_generator/src/read_annotations.dart';
import 'package:riverpod_for_serverpod_generator/src/types.dart';

/// Scans [content] for public, concrete Serverpod `Endpoint` subclasses.
List<EndpointMeta> scanEndpointsFromSource({
  required String content,
  String? path,
}) {
  final parsed = parseString(content: content, path: path);
  final imports = ImportIndex.fromUnit(parsed.unit);
  final endpoints = <EndpointMeta>[];

  for (final decl in parsed.unit.declarations.whereType<ClassDeclaration>()) {
    final className = classDeclarationName(decl);
    final superName = decl.extendsClause?.superclass is NamedType
        ? namedTypeName(decl.extendsClause!.superclass)
        : '';

    if (className.startsWith('_') ||
        decl.abstractKeyword != null ||
        !superName.endsWith('Endpoint') ||
        hasDoNotGenerateAnnotation(decl)) {
      continue;
    }

    final methods = <MyMethodMeta>[];
    for (final member in decl.body.members.whereType<MethodDeclaration>()) {
      final method = _scanMethod(className, member, imports);
      if (method != null) methods.add(method);
    }

    if (methods.isNotEmpty) {
      endpoints.add(EndpointMeta(className, methods, sourcePath: path));
    }
  }

  return endpoints;
}

/// Recursively scans `lib/**.dart` under [packageRoot], skipping generated files.
Future<List<EndpointMeta>> scanEndpoints({
  required Directory packageRoot,
}) async {
  final files = await dartFilesUnderLib(packageRoot);
  final endpoints = <EndpointMeta>[];
  for (final file in files) {
    final content = await file.readAsString();
    endpoints.addAll(
      scanEndpointsFromSource(content: content, path: file.path),
    );
  }
  return endpoints;
}

/// Dart files under `lib/`, excluding anything in a `generated` directory.
/// Sorted by POSIX-normalized relative path for deterministic generation.
Future<List<File>> dartFilesUnderLib(Directory packageRoot) async {
  final lib = Directory(p.join(packageRoot.path, 'lib'));
  if (!await lib.exists()) return const [];

  final files = <File>[];
  await for (final entity in lib.list(recursive: true, followLinks: true)) {
    if (entity is! File) continue;
    if (!entity.path.endsWith('.dart')) continue;
    if (isGeneratedSourcePath(entity.path, from: packageRoot.path)) continue;
    files.add(entity);
  }

  files.sort((a, b) {
    final aRel = _posixRelative(a.path, packageRoot.path);
    final bRel = _posixRelative(b.path, packageRoot.path);
    return aRel.compareTo(bRel);
  });
  return files;
}

bool isGeneratedSourcePath(String path, {String? from}) {
  final relative = from == null ? path : p.relative(path, from: from);
  final posix = relative.replaceAll('\\', '/');
  return posix.contains('/generated/') || posix.startsWith('generated/');
}

String _posixRelative(String path, String from) =>
    p.relative(path, from: from).replaceAll('\\', '/');

MyMethodMeta? _scanMethod(
  String className,
  MethodDeclaration member,
  ImportIndex imports,
) {
  if (member.isGetter || member.isSetter) return null;

  final methodName = member.name.lexeme;
  final returnGeneratedType = parseTypeAnnotation(
    member.returnType,
    imports: imports,
  );
  final returnType =
      returnGeneratedType?.displayName ?? member.returnType?.toSource() ?? '';
  if (!returnType.startsWith('Future')) return null;
  if (methodName.startsWith('_') || hasDoNotGenerateAnnotation(member)) {
    return null;
  }

  final parsedParams = parseParametersFromMethod(member, imports: imports);
  if (!hasServerpodSessionParameter(parsedParams)) return null;

  final positionalParams = <MyParamMeta>[];
  final namedParams = <MyParamMeta>[];
  for (var i = 1; i < parsedParams.length; i++) {
    final param = parsedParams[i];
    final meta = MyParamMeta(
      param.name,
      param.type,
      param.defaultValue ?? (param.type.trim().endsWith('?') ? 'null' : null),
      generatedType: param.generatedType,
    );
    if (param.isNamed) {
      namedParams.add(meta);
    } else {
      positionalParams.add(meta);
    }
  }

  return MyMethodMeta(
    methodName,
    returnType,
    positionalParams,
    namedParams,
    positionalParams.isNotEmpty,
    namedParams.isNotEmpty,
    returnGeneratedType: returnGeneratedType,
    cacheTtl: extractCacheTtlLiteral(member) ?? 'Duration(minutes: 3)',
    innerProviderName: 'Ref$className',
    timeout: extractTimeoutLiteral(member),
    invalidateTargets: extractInvalidateTargets(member),
    includeSelfInHook: extractInvalidateIncludesSelf(member),
    cachedQuery: extractCachedQueryMeta(member),
    mutationCommand: extractMutationCommandMeta(member),
    validateStrings: extractValidateStringMeta(member),
    validateNumbers: extractValidateNumberMeta(member),
    validateLists: extractValidateListMeta(member),
  );
}
