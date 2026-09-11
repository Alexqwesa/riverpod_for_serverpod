import 'dart:io';

import 'package:path/path.dart' as p;

/// Absolute, normalized filesystem path for comparisons.
String normalizeFsPath(String path, {p.Context? context}) {
  final ctx = context ?? p.context;
  return ctx.normalize(ctx.absolute(path));
}

/// Resolves [maybeRelative] against [baseDir], then normalizes.
String resolveMaybeRelative(
  String baseDir,
  String maybeRelative, {
  p.Context? context,
}) {
  final ctx = context ?? p.context;
  if (ctx.isAbsolute(maybeRelative)) {
    return ctx.normalize(maybeRelative);
  }
  return ctx.normalize(ctx.join(baseDir, maybeRelative));
}

bool sameFsPath(String a, String b, {p.Context? context}) {
  final ctx = context ?? p.context;
  return ctx.equals(ctx.normalize(a), ctx.normalize(b));
}

/// [Uri] for a directory, including a trailing slash so path joins work.
Uri directoryUri(Directory dir) {
  final normalized = normalizeFsPath(dir.path);
  return Uri.directory(normalized);
}
