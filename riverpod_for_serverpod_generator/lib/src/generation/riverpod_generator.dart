import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:riverpod_for_serverpod_generator/src/build_cached_query_notifier.dart';
import 'package:riverpod_for_serverpod_generator/src/build_invalidate_hook.dart';
import 'package:riverpod_for_serverpod_generator/src/build_mutation_command.dart';
import 'package:riverpod_for_serverpod_generator/src/build_provider_field.dart';
import 'package:riverpod_for_serverpod_generator/src/build_provider_invalidator.dart';
import 'package:riverpod_for_serverpod_generator/src/build_provider_variant.dart';
import 'package:riverpod_for_serverpod_generator/src/cached_query_codegen.dart';
import 'package:riverpod_for_serverpod_generator/src/generation/client_accessor.dart';
import 'package:riverpod_for_serverpod_generator/src/generation/generated_names.dart';
import 'package:riverpod_for_serverpod_generator/src/generation/import_resolver.dart';
import 'package:riverpod_for_serverpod_generator/src/generation/type_import_allocator.dart';
import 'package:riverpod_for_serverpod_generator/src/manifest_emitter.dart';
import 'package:riverpod_for_serverpod_generator/src/model/endpoint_meta.dart';
import 'package:riverpod_for_serverpod_generator/src/model/endpoint_source.dart';
import 'package:riverpod_for_serverpod_generator/src/types.dart';

const _providerWatchesCode = '''
ref
  ..watch(refUpdateAllGeneratedProviders)
  ..watch(refUpdateAll);
''';

String swrNotifierWatchesCode(String refInnerProviderName) => '''
ref
  ..watch(refUpdateAllGeneratedProviders)
  ..watch($refInnerProviderName.refUpdateAll);
''';

/// [emitProviderRetry] matches [resolveEmitProviderRetry]: true when the Flutter
/// (or client) pubspec allows Riverpod 3+.
///
/// Riverpod 3: guard with [Ref.mounted]. Riverpod 2: no `mounted`; use [StateError] try/catch
/// after async gaps with `autoDispose`.
String emittedRefCacheForExtension({required bool emitProviderRetry}) {
  if (emitProviderRetry) {
    return '''
extension RefCacheForExtension on Ref {
  void cacheFor(Duration duration) {
    if (!mounted) return;
    final link = keepAlive();
    final timer = Timer(duration, link.close);

    onDispose(timer.cancel);
  }
}
''';
  }
  return '''
extension RefCacheForExtension on Ref {
  void cacheFor(Duration duration) {
    try {
      final link = keepAlive();
      final timer = Timer(duration, link.close);

      onDispose(timer.cancel);
    } on StateError {
      // Provider already disposed (e.g. autoDispose after an async gap on Riverpod 2).
    }
  }
}
''';
}

class BoundEndpoint {
  const BoundEndpoint({
    required this.source,
    required this.endpoint,
    required this.generatedClassName,
    required this.clientAccessor,
  });

  final EndpointSource source;
  final EndpointMeta endpoint;
  final String generatedClassName;
  final String clientAccessor;
}

List<BoundEndpoint> bindEndpointsForGeneration(List<EndpointSource> sources) {
  return [
    for (final source in sources)
      for (final endpoint in source.endpoints)
        BoundEndpoint(
          source: source,
          endpoint: endpoint,
          generatedClassName: generatedEndpointProviderName(source, endpoint),
          clientAccessor: clientAccessorFor(source, endpoint.name),
        ),
  ];
}

Map<String, EntityCacheTemplate> collectEntityCacheTemplates(
  List<BoundEndpoint> endpoints,
) {
  final map = <String, EntityCacheTemplate>{};
  for (final bound in endpoints) {
    for (final m in bound.endpoint.methods) {
      final cq = m.cachedQuery;
      if (cq == null) continue;
      final shape = parseCachedQueryReturnType(m.unwrappedReturnType);
      if (shape == null) continue;
      final key = cq.entity;
      if (map.containsKey(key)) continue;
      map[key] = EntityCacheTemplate(
        elementType: shape.elementType,
        entityTypeKey: cq.entity,
        idField: cq.idField,
        cacheVersion: cq.cacheVersion,
        maxItems: cq.maxItems,
        dataKind: cq.dataKind,
        byIdMethod: cq.byIdMethod,
        mergePolicy: cq.mergePolicy,
      );
    }
  }
  return map;
}

Map<String, String> collectMethodToClientField(List<BoundEndpoint> endpoints) {
  final map = <String, String>{};
  for (final bound in endpoints) {
    for (final m in bound.endpoint.methods) {
      map[m.name] = bound.clientAccessor;
    }
  }
  return map;
}

List<String> collectRequiredDartImports(String emittedCode) {
  final imports = <String>[];

  if (_needsConvertImport(emittedCode)) {
    imports.add('dart:convert');
  }
  if (_needsTypedDataImport(emittedCode)) {
    imports.add('dart:typed_data');
  }

  return imports;
}

bool _needsConvertImport(String emittedCode) {
  return emittedCode.contains(
    RegExp(r'\b(jsonDecode|jsonEncode|utf8|base64)\b'),
  );
}

bool _needsTypedDataImport(String emittedCode) {
  return emittedCode.contains(RegExp(r'\b(ByteData|Uint8List)\b'));
}

List<String> buildGeneratedImportLines({
  required Iterable<String> importPaths,
  required bool emitProviderRetry,
}) {
  return [
    ...importPaths.map((importPath) => "import '$importPath';"),
    if (emitProviderRetry)
      "import 'package:riverpod/misc.dart' show ProviderListenable, ProviderOrFamily;",
  ];
}

List<String> normalizeHookTargets(Iterable<String> targets) {
  final normalized = <String>{};
  for (final raw in targets) {
    var value = raw.trim();
    if (value.isEmpty) continue;
    if (!value.startsWith('Ref')) value = 'Ref$value';
    normalized.add(value);
  }
  return normalized.toList(growable: false);
}

String buildRiverpodLibrary({
  required List<EndpointSource> sources,
  required EndpointManifestMeta manifest,
  required String clientPackageName,
  required bool emitProviderRetry,
}) {
  final mapped = mapSourcesTypeLibraries(
    sources,
    rootClientPackage: clientPackageName,
  );
  final endpoints = bindEndpointsForGeneration(mapped);
  final entityCacheTemplates = collectEntityCacheTemplates(endpoints);
  final methodToClientField = collectMethodToClientField(endpoints);
  return buildRiverpodLibraryFromBoundEndpoints(
    endpoints: endpoints,
    manifest: manifest,
    clientPackageName: clientPackageName,
    emitProviderRetry: emitProviderRetry,
    entityCacheTemplates: entityCacheTemplates,
    methodToClientField: methodToClientField,
  );
}

String buildRiverpodLibraryFromBoundEndpoints({
  required List<BoundEndpoint> endpoints,
  required EndpointManifestMeta manifest,
  required String clientPackageName,
  required bool emitProviderRetry,
  Map<String, EntityCacheTemplate> entityCacheTemplates = const {},
  Map<String, String> methodToClientField = const {},
}) {
  final preferredLibrary =
      'package:$clientPackageName/src/protocol/protocol.dart';
  final allocator = TypeImportAllocator();
  for (final bound in endpoints) {
    for (final method in bound.endpoint.methods) {
      allocator.register(method.returnGeneratedType);
      for (final param in method.positionalParams) {
        allocator.register(param.generatedType);
      }
      for (final param in method.namedParams) {
        allocator.register(param.generatedType);
      }
    }
  }
  allocator.finalize(preferredLibrary: preferredLibrary);
  final emittedEndpoints = [
    for (final bound in endpoints)
      BoundEndpoint(
        source: bound.source,
        endpoint: bound.endpoint.copyWith(
          methods: [
            for (final method in bound.endpoint.methods)
              method.withEmittedTypes(allocator.emit),
          ],
        ),
        generatedClassName: bound.generatedClassName,
        clientAccessor: bound.clientAccessor,
      ),
  ];

  final baseDartImports = <String>['dart:async'];
  final basePackageImports = <String>[
    'package:riverpod/riverpod.dart',
    'package:riverpod_for_serverpod_runtime/riverpod_for_serverpod_runtime.dart',
    preferredLibrary,
    'package:serverpod_auth_client/serverpod_auth_client.dart',
  ];

  final hookEndpoints = [
    for (final bound in emittedEndpoints)
      InvalidateHookEndpoint(
        bound.endpoint.name,
        bound.endpoint.methods,
        generatedClassName: bound.generatedClassName,
      ),
  ];

  final library = Library((b) {
    b.body.add(Code(buildEndpointManifestCode(manifest)));
    b.body.add(
      Code('''
typedef Reader = T Function<T>(ProviderListenable<T> provider);
typedef ProviderInvalidator = void Function(ProviderOrFamily provider);

final clientProvider = Provider<Client>((ref) {
  const serverUrlFromEnv = String.fromEnvironment('SERVER_URL');
  final serverUrl =
      serverUrlFromEnv.isEmpty ? 'http://localhost:8080/' : serverUrlFromEnv;
  return Client(serverUrl);
});

class Counter extends Notifier<int> {
  @override
  int build() => 0;

  void updateAll() => state++;
}

final refUpdateAllGeneratedProviders = NotifierProvider<Counter, int>(
  Counter.new,
);

${emitProviderRetry ? 'Duration? _noProviderRetry(int retryCount, Object error) => null;\n\n' : ''}${emittedRefCacheForExtension(emitProviderRetry: emitProviderRetry)}'''),
    );

    for (final bound in emittedEndpoints) {
      final clientField = bound.clientAccessor;
      for (final method
          in bound.endpoint.methods.where((m) => m.mutationCommand == null)) {
        final rawReturn = method.returnType;
        final unwrappedReturnType =
            rawReturn.startsWith('Future<') && rawReturn.endsWith('>')
                ? rawReturn.substring(7, rawReturn.length - 1)
                : rawReturn;
        final notifierSrc = buildCachedQueryNotifierSource(
          m: method,
          clientField: clientField,
          returnType: unwrappedReturnType,
          host: swrNotifierHostParams(method),
          refWatchBlock: swrNotifierWatchesCode(method.innerProviderName),
        );
        if (notifierSrc != null) {
          b.body.add(Code(notifierSrc));
        }
      }
    }

    b.body.addAll(
      emittedEndpoints.map((bound) {
        final endpointClass = bound.endpoint.name;
        final clientField = bound.clientAccessor;
        final generatedClassName = bound.generatedClassName;

        return Class((cb) {
          cb
            ..name = generatedClassName
            ..abstract = true
            ..constructors.add(Constructor((c) => c..constant = true))
            ..methods.add(
              Method((mb) {
                mb
                  ..name = 'updateAll'
                  ..static = true
                  ..returns = refer('void')
                  ..requiredParameters.add(
                    Parameter(
                      (p) => p
                        ..name = 'read'
                        ..type = refer('Reader'),
                    ),
                  )
                  ..body = const Code(
                    'read(refUpdateAll.notifier).updateAll();',
                  );
              }),
            )
            ..fields.add(
              Field((fb) {
                fb
                  ..name = 'refUpdateAll'
                  ..static = true
                  ..modifier = FieldModifier.final$
                  ..type = refer(
                    'NotifierProvider<Counter, int>',
                    'package:riverpod/riverpod.dart',
                  )
                  ..assignment = Code(
                    'NotifierProvider<Counter, int>(Counter.new)',
                  );
              }),
            )
            ..fields.addAll(
              bound.endpoint.methods
                  .where((m) => m.mutationCommand == null)
                  .expand((method) {
                final rawReturn = method.returnType;
                final unwrappedReturnType =
                    rawReturn.startsWith('Future<') && rawReturn.endsWith('>')
                        ? rawReturn.substring(7, rawReturn.length - 1)
                        : rawReturn;

                final mainField = buildProviderField(
                  method,
                  unwrappedReturnType,
                  _providerWatchesCode,
                  clientField,
                  emitProviderRetry: emitProviderRetry,
                );
                final variants = buildProviderVariants(
                  method,
                  unwrappedReturnType,
                  '',
                  clientField,
                  generatedClassName,
                  emitProviderRetry: emitProviderRetry,
                );
                return <Field>[mainField, ...variants];
              }),
            )
            ..methods.addAll(
              bound.endpoint.methods
                  .where((m) => m.mutationCommand == null)
                  .expand(buildProviderInvalidatorMethods),
            )
            ..methods.addAll(
              bound.endpoint.methods.map(
                (method) => buildInvalidateHookMethod(
                  currentEndpoint: endpointClass,
                  method: method,
                  endpoints: hookEndpoints,
                  generatedClassName: generatedClassName,
                ),
              ),
            );
        });
      }),
    );
    b.body.addAll(
      emittedEndpoints.expand((bound) {
        final endpointClass = bound.endpoint.name;
        final clientField = bound.clientAccessor;
        final generatedClassName = bound.generatedClassName;
        final mutationMethods = bound.endpoint.methods
            .where((m) => m.mutationCommand != null)
            .toList();
        if (mutationMethods.isEmpty) return <Code>[];
        return [
          Code(
            buildMutationCommandsClass(
              endpointClassName: endpointClass,
              clientField: clientField,
              mutationMethods: mutationMethods,
              entityCacheTemplates: entityCacheTemplates,
              methodToClientField: methodToClientField,
              generatedClassName: generatedClassName,
            ),
          ),
          Code(
            buildMutationControllerSource(
              endpointClassName: endpointClass,
              mutationMethods: mutationMethods,
              generatedClassName: generatedClassName,
            ),
          ),
        ];
      }),
    );
    final replayBootstrap =
        _buildMutationRetryReplayBootstrap(emittedEndpoints);
    if (replayBootstrap.isNotEmpty) {
      b.body.add(Code(replayBootstrap));
    }
  });

  final emitted = library.accept(DartEmitter()).toString();
  final extraDartImports = collectRequiredDartImports(emitted);
  final requiredImports = [
    ...baseDartImports,
    ...extraDartImports,
    ...basePackageImports,
  ];
  final importLines = [
    ...buildGeneratedImportLines(
      importPaths: requiredImports,
      emitProviderRetry: emitProviderRetry,
    ),
    ...allocator.importLines(alreadyImported: requiredImports.toSet()),
  ];

  final fullSource = '''
// GENERATED - DO NOT MODIFY
// @dart=3.0

${importLines.join('\n')}

$emitted
''';
  try {
    return DartFormatter(
      languageVersion: DartFormatter.latestLanguageVersion,
    ).format(fullSource);
  } catch (_) {
    return fullSource;
  }
}

String _buildMutationRetryReplayBootstrap(List<BoundEndpoint> endpoints) {
  final buf = StringBuffer();
  buf.writeln('bool _riverpodForServerpodRegisterMutationReplays() {');
  var any = false;
  for (final bound in endpoints) {
    for (final m in bound.endpoint.methods) {
      final meta = m.mutationCommand;
      if (meta == null) continue;
      if (!meta.idempotent || meta.retry == 'RetryPolicy.none') continue;
      any = true;
      buf.writeln(
        "  MutationRetryReplayRegistry.register(r'${bound.endpoint.name}.${m.name}', (ref, args) async {",
      );
      buf.writeln(
        '    await ${bound.generatedClassName}Commands.${m.name}(ref.read, ref.invalidate${_replayMutationArgsFromMap(m)});',
      );
      buf.writeln('  });');
    }
  }
  if (!any) return '';
  buf.writeln('  return true;');
  buf.writeln('}');
  buf.writeln('final _riverpodForServerpodMutationReplayReady = '
      '_riverpodForServerpodRegisterMutationReplays();');
  return buf.toString();
}

String _replayMutationArgsFromMap(MyMethodMeta m) {
  if (!m.hasPositionalParams && !m.hasNamedParams) return '';
  final parts = <String>[
    for (final p in m.positionalParams) _castArgReadForMutationReplay(p),
    for (final p in m.namedParams)
      '${p.name}: ${_castArgReadForMutationReplay(p)}',
  ];
  return ', ${parts.join(', ')}';
}

String _castArgReadForMutationReplay(MyParamMeta p) {
  final key = "args[r'${p.name}']";
  final t = p.type.replaceAll(' ', '');
  if (t == 'int') return '$key as int';
  if (t == 'int?') return '$key as int?';
  if (t == 'double') return '($key as num).toDouble()';
  if (t == 'double?') {
    return '$key != null ? ($key! as num).toDouble() : null';
  }
  if (t == 'String') return '$key as String';
  if (t == 'String?') return '$key as String?';
  if (t == 'bool') return '$key as bool';
  if (t == 'bool?') return '$key as bool?';
  if (t == 'DateTime') return 'DateTime.parse($key! as String)';
  if (t == 'DateTime?') {
    return '$key != null ? DateTime.parse($key! as String) : null';
  }
  return '$key as ${p.type}';
}
