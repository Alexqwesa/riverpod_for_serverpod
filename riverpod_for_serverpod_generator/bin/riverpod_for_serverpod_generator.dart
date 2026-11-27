import 'dart:io';

import 'package:riverpod_for_serverpod_generator/src/cli/generate_command.dart';

Future<void> main(List<String> args) async {
  if (args.isEmpty || args.first == '-h' || args.first == '--help') {
    stdout.write(generateUsage);
    return;
  }

  if (args.first == 'generate') {
    exit(await runGenerateCommand(args.sublist(1)));
  }

  stderr.writeln(
    'Unknown command "${args.first}".\n'
    'Use dart run riverpod_for_serverpod_generator generate for client wrappers.\n'
    'Run Build Runner commands directly with dart run build_runner <command>.',
  );
  exit(64);
}
