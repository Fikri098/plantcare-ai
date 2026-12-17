import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// SHA-256 helpers used for module integrity verification.
class Checksum {
  Checksum._();

  static String ofBytes(List<int> bytes) => sha256.convert(bytes).toString();

  /// Streams the file to avoid loading large model files into memory.
  static Future<String> ofFile(File file) async {
    if (!await file.exists()) {
      throw FileSystemException('File tidak ditemukan', file.path);
    }
    final output = _DigestSink();
    final input = sha256.startChunkedConversion(output);
    await for (final chunk in file.openRead()) {
      input.add(chunk);
    }
    input.close();
    return output.value.toString();
  }

  static bool constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }
}

class _DigestSink implements Sink<Digest> {
  late Digest value;

  @override
  void add(Digest data) => value = data;

  @override
  void close() {}
}

String sha256Hex(Uint8List bytes) => Checksum.ofBytes(bytes);
