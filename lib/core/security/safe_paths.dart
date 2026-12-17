import 'package:path/path.dart' as p;

import '../errors/app_exception.dart';

/// Guards archive extraction against path traversal and unsafe entry names.
class SafePaths {
  SafePaths._();

  /// Returns true when [entry] is a safe, relative archive path.
  ///
  /// Rejected: absolute paths, Windows drive letters, backslashes, NUL bytes,
  /// empty segments, `.`/`..` segments, and trailing separators.
  static bool isSafeArchiveEntry(String entry) {
    if (entry.isEmpty) return false;
    if (entry.contains('\\')) return false;
    if (entry.contains('\u0000')) return false;
    if (entry.startsWith('/')) return false;
    if (RegExp(r'^[A-Za-z]:').hasMatch(entry)) return false;
    if (entry.endsWith('/')) return false;
    final segments = entry.split('/');
    for (final segment in segments) {
      if (segment.isEmpty) return false;
      if (segment == '.' || segment == '..') return false;
      // Reject Windows reserved device names defensively.
      if (RegExp(r'^(con|prn|aux|nul|com[1-9]|lpt[1-9])(\..*)?$', caseSensitive: false)
          .hasMatch(segment)) {
        return false;
      }
    }
    return true;
  }

  /// Resolves [relative] under [base] and verifies the result stays inside.
  ///
  /// Throws [AppException] with code `integrity` when traversal is detected.
  static String resolveWithin(String base, String relative) {
    if (!isSafeArchiveEntry(relative)) {
      throw AppException(
        AppErrorCodes.integrity,
        'Entri arsip tidak aman: $relative',
      );
    }
    final normalizedBase = p.normalize(p.absolute(base));
    final target = p.normalize(
      p.join(normalizedBase, p.joinAll(relative.split('/'))),
    );
    final isInside = target == normalizedBase || p.isWithin(normalizedBase, target);
    if (!isInside) {
      throw AppException(
        AppErrorCodes.integrity,
        'Path keluar dari direktori modul: $relative',
      );
    }
    return target;
  }
}
