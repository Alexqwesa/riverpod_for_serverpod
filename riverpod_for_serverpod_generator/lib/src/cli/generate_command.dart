import 'dart:io' as io;
import 'dart:io' show Directory, File;

import 'package:path/path.dart' as p;
import 'package:riverpod_for_serverpod_generator/src/analyzer/endpoint_scanner.dart';
import 'package:riverpod_for_serverpod_generator/src/analyzer/protocol_model_fields.dart';
import 'package:riverpod_for_serverpod_generator/src/diagnostics.dart';
import 'package:riverpod_for_serverpod_generator/src/discovery/generator_exception.dart';
import 'package:riverpod_for_serverpod_generator/src/discovery/paths.dart';
import 'package:riverpod_for_serverpod_generator/src/discovery/serverpod_module.dart';
import 'package:riverpod_for_serverpod_generator/src/discovery/serverpod_project.dart';
import 'package:riverpod_for_serverpod_generator/src/generation/aggregate.dart';
import 'package:riverpod_for_serverpod_generator/src/generation/invalidate_refs.dart';
import 'package:riverpod_for_serverpod_generator/src/generation/riverpod_generator.dart';
import 'package:riverpod_for_serverpod_generator/src/manifest_builder.dart';
import 'package:riverpod_for_serverpod_generator/src/model/endpoint_source.dart';
import 'package:riverpod_for_serverpod_generator/src/riverpod_pubspec.dart';

const defaultGenerateOutput = 'lib/ref_endpoints.dart';

class GenerateOptions {
  const GenerateOptions({
    required this.serverDir,
    this.outputRelativeToClient = defaultGenerateOutput,
    this.check = false,
    this.verbose = false,
  });

  final Directory serverDir;
  final String outputRelativeToClient;
  final bool check;
  final bool verbose;
}

class GenerateSummary {
  const GenerateSummary({
    required this.serverPackageName,
    required this.clientPackageName,
    required this.clientPath,
    required this.rootEndpointCount,
    required this.modules,
    required this.outputPath,
  });

  final String serverPackageName;
  final String clientPackageName;
  final String clientPath;
  final int rootEndpointCount;
  final List<(String nickname, String packageName, int endpointCount)> modules;
  final String outputPath;

  String format() {
    final moduleLines = modules.isEmpty
        ? '  (none)'
        : modules
            .map(
              (m) =>
                  '  ${m.$1} -> ${m.$2}: ${m.$3} endpoint${m.$3 == 1 ? '' : 's'}',
            )
            .join('\n');
    return '''
Root server:
  $serverPackageName

Root client:
  $clientPath

Endpoints:
  $serverPackageName: $rootEndpointCount

Modules:
$moduleLines

Generated:
  $outputPath
''';
  }
}

class GenerateResult {
  const GenerateResult({
    required this.exitCode,
    required this.source,
    required this.outputFile,
    required this.summary,
    this.stdout = '',
    this.stderr = '',
  });

  final int exitCode;
  final String source;
  final File outputFile;
  final GenerateSummary summary;
  final String stdout;
  final String stderr;
}

Future<GenerateResult> generateRiverpodEndpoints(
  GenerateOptions options,
) async {
  final project = discoverServerpodProject(options.serverDir);
  final rootEndpoints = await scanEndpoints(packageRoot: project.serverRoot);
  final rootSource = EndpointSource(
    kind: EndpointOwnerKind.project,
    serverPackage: project.serverPackageName,
    clientPackage: project.client.packageName,
    serverRoot: directoryUri(project.serverRoot),
    endpoints: rootEndpoints,
  );

  final moduleSources = <EndpointSource>[];
  final moduleSummaries =
      <(String nickname, String packageName, int endpointCount)>[];
  final packageRoots = <Directory>[project.serverRoot];
  for (final module in project.modules) {
    final serverRoot = Directory(moduleServerRootPath(module));
    packageRoots.add(serverRoot);
    final endpoints = await scanEndpoints(packageRoot: serverRoot);
    moduleSources.add(
      EndpointSource(
        kind: EndpointOwnerKind.module,
        serverPackage: module.packageName,
        clientPackage: module.clientPackageName,
        serverRoot: directoryUri(serverRoot),
        moduleNickname: module.nickname,
        endpoints: endpoints,
      ),
    );
    moduleSummaries.add(
      (module.nickname, module.packageName, endpoints.length),
    );
  }

  final bound = bindEndpointSources([rootSource, ...moduleSources]);
  validateAggregatedSources(bound);

  if (bound.every((source) => source.endpoints.isEmpty)) {
    throw GeneratorException(
      'No Serverpod endpoint methods were found in '
      '${project.serverPackageName} or its configured modules.',
    );
  }

  final manifest = buildManifestFromEndpoints([
    for (final source in bound) ...source.endpoints,
  ]);
  final protocolFields = mergeProtocolModelFields([
    for (final root in packageRoots) await readProtocolModelFields(root),
  ]);
  final warnings = StringBuffer();
  for (final diagnostic in validateEndpointManifest(
    manifest,
    protocolFields: protocolFields,
  )) {
    if (diagnostic.severity == ManifestDiagnosticSeverity.error) {
      throw GeneratorException(diagnostic.displayMessage);
    }
    warnings.writeln(diagnostic.displayMessage);
  }
  final warningText = warnings.toString();

  final serverPubspecYaml = await File(
    p.join(project.serverRoot.path, 'pubspec.yaml'),
  ).readAsString();
  final emitProviderRetry = await resolveEmitProviderRetry(
    serverDir: project.serverRoot,
    serverPackageName: project.serverPackageName,
    serverPubspecYaml: serverPubspecYaml,
    clientDir: project.client.directory,
  );

  final source = buildRiverpodLibrary(
    sources: bound,
    manifest: manifest,
    clientPackageName: project.client.packageName,
    emitProviderRetry: emitProviderRetry,
  );

  final outputFile = File(
    p.normalize(
      p.join(project.client.directory.path, options.outputRelativeToClient),
    ),
  );
  final relativeClient = p.relative(
    project.client.directory.path,
    from: project.serverRoot.path,
  );
  final relativeOutput =
      p.relative(outputFile.path, from: project.serverRoot.path);
  final summary = GenerateSummary(
    serverPackageName: project.serverPackageName,
    clientPackageName: project.client.packageName,
    clientPath: relativeClient,
    rootEndpointCount: bound.first.endpoints.length,
    modules: moduleSummaries,
    outputPath: relativeOutput,
  );

  final stdout = StringBuffer();
  if (options.verbose) {
    stdout.write(summary.format());
  }

  if (options.check) {
    if (!outputFile.existsSync()) {
      return GenerateResult(
        exitCode: 1,
        source: source,
        outputFile: outputFile,
        summary: summary,
        stdout: stdout.toString(),
        stderr: '$warningText'
            'Generated file is missing: ${outputFile.path}\n',
      );
    }
    final existing = _normalizeNewlines(await outputFile.readAsString());
    if (existing != _normalizeNewlines(source)) {
      return GenerateResult(
        exitCode: 1,
        source: source,
        outputFile: outputFile,
        summary: summary,
        stdout: stdout.toString(),
        stderr: '$warningText'
            'Generated file is stale: ${outputFile.path}\n',
      );
    }
    stdout.writeln('Generated file is up to date: ${outputFile.path}');
    return GenerateResult(
      exitCode: 0,
      source: source,
      outputFile: outputFile,
      summary: summary,
      stdout: stdout.toString(),
      stderr: warningText,
    );
  }

  await outputFile.parent.create(recursive: true);
  await outputFile.writeAsString(source);
  stdout.writeln('Wrote ${outputFile.path}');
  return GenerateResult(
    exitCode: 0,
    source: source,
    outputFile: outputFile,
    summary: summary,
    stdout: stdout.toString(),
    stderr: warningText,
  );
}

Future<int> runGenerateCommand(
  List<String> args, {
  Directory? workingDirectory,
  StringSink? stdout,
  StringSink? stderr,
}) async {
  final out = stdout ?? ioStdout;
  final err = stderr ?? ioStderr;
  try {
    final parsed = parseGenerateArgs(args);
    if (parsed.help) {
      out.writeln(generateUsage);
      return 0;
    }
    final result = await generateRiverpodEndpoints(
      GenerateOptions(
        serverDir: workingDirectory ?? io.Directory.current,
        outputRelativeToClient: parsed.output,
        check: parsed.check,
        verbose: parsed.verbose,
      ),
    );
    if (result.stdout.isNotEmpty) out.write(result.stdout);
    if (result.stderr.isNotEmpty) err.write(result.stderr);
    return result.exitCode;
  } on GeneratorException catch (e) {
    err.writeln(e.message);
    return 1;
  } catch (e) {
    err.writeln(e.toString());
    return 1;
  }
}

final StringSink ioStdout = io.stdout;
final StringSink ioStderr = io.stderr;

const generateUsage = '''
Generate Riverpod endpoint wrappers into the root Serverpod client package.

Usage:
  dart run riverpod_for_serverpod_generator generate [options]

Options:
  --output <path>   Output path relative to the root client package.
                    Defaults to lib/ref_endpoints.dart
  --check           Compare generated output with the existing file and
                    exit non-zero if it is stale. Does not write files.
  --verbose         Print discovery and generation details.
  --help            Show this usage information.
''';

class ParsedGenerateArgs {
  const ParsedGenerateArgs({
    required this.output,
    required this.check,
    required this.verbose,
    required this.help,
  });

  final String output;
  final bool check;
  final bool verbose;
  final bool help;
}

ParsedGenerateArgs parseGenerateArgs(List<String> args) {
  var output = defaultGenerateOutput;
  var check = false;
  var verbose = false;
  var help = false;
  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    switch (arg) {
      case '--help':
      case '-h':
        help = true;
      case '--check':
        check = true;
      case '--verbose':
      case '-v':
        verbose = true;
      case '--output':
      case '-o':
        if (i + 1 >= args.length) {
          throw GeneratorException('Missing value for $arg');
        }
        output = args[++i];
      default:
        if (arg.startsWith('--output=')) {
          output = arg.substring('--output='.length);
        } else {
          throw GeneratorException(
            'Unknown argument: $arg\n\n$generateUsage',
          );
        }
    }
  }
  return ParsedGenerateArgs(
    output: output,
    check: check,
    verbose: verbose,
    help: help,
  );
}

String _normalizeNewlines(String value) => value.replaceAll('\r\n', '\n');
