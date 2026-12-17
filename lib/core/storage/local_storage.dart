import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../utils/formatters.dart';

/// Owns the application's private storage layout.
///
/// Paths persisted in the database are stored **relative** to [root] so the
/// app can keep working if the absolute sandbox path changes after restore.
class LocalStorage {
  LocalStorage._(this.root);

  final Directory root;
  static const Uuid _uuid = Uuid();

  static Future<LocalStorage> create() async {
    if (kIsWeb) {
      final storage = LocalStorage._(Directory('plantcare_web'));
      await storage.ensure();
      return storage;
    }
    final docs = await getApplicationDocumentsDirectory();
    final storage = LocalStorage._(Directory(p.join(docs.path, 'plantcare')));
    await storage.ensure();
    return storage;
  }

  Directory get modules => Directory(p.join(root.path, 'modules'));
  Directory get staging => Directory(p.join(root.path, 'staging'));
  Directory get images => Directory(p.join(root.path, 'images'));
  Directory get exports => Directory(p.join(root.path, 'exports'));
  Directory get cache => Directory(p.join(root.path, 'cache'));
  Directory get temp => Directory(p.join(root.path, 'tmp'));
  Directory get backups => Directory(p.join(root.path, 'backups'));

  Future<void> ensure() async {
    if (kIsWeb) return;
    for (final dir in [root, modules, staging, images, exports, cache, temp, backups]) {
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
    }
  }

  /// Resolves a persisted relative path back to an absolute [File].
  File resolve(String relativePath) {
    if (p.isAbsolute(relativePath)) {
      // Legacy defensive fallback: keep old absolute references working.
      return File(relativePath);
    }
    return File(p.join(root.path, p.joinAll(relativePath.split('/'))));
  }

  /// Stores [bytes] in the images directory and returns a relative path.
  Future<String> saveImage(Uint8List bytes, {String? extension}) async {
    if (kIsWeb) {
      throw UnsupportedError('Penyimpanan foto belum tersedia pada web preview.');
    }
    final ext = (extension ?? 'jpg').replaceAll('.', '').toLowerCase();
    final name = '${_uuid.v4()}.$ext';
    final file = File(p.join(images.path, name));
    await file.writeAsBytes(bytes, flush: true);
    return p.join('images', name);
  }

  /// Stores arbitrary bytes (e.g. seed JSON) in the cache directory.
  Future<String> saveCacheBytes(String name, Uint8List bytes) async {
    if (kIsWeb) {
      throw UnsupportedError('Penyimpanan file cache belum tersedia pada web preview.');
    }
    final safeName = name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final file = File(p.join(cache.path, safeName));
    await file.writeAsBytes(bytes, flush: true);
    return p.join('cache', safeName);
  }

  Future<File> createExportFile({required String prefix, String extension = 'pdf'}) async {
    if (kIsWeb) {
      throw UnsupportedError('Penyimpanan file ekspor belum tersedia pada web preview.');
    }
    final stamp = Formatters.fileStamp(DateTime.now());
    final file = File(p.join(exports.path, '${prefix}_$stamp.$extension'));
    if (await file.exists()) {
      await file.delete();
    }
    return file;
  }

  Future<int> directorySize(Directory directory) async {
    if (kIsWeb) {
      throw UnsupportedError('Ukuran direktori tidak tersedia pada web preview.');
    }
    if (!await directory.exists()) return 0;
    var total = 0;
    await for (final entity in directory.list(recursive: true, followLinks: false)) {
      if (entity is File) {
        total += await entity.length();
      }
    }
    return total;
  }

  Future<void> clearImages() async {
    if (kIsWeb) {
      throw UnsupportedError('Penghapusan foto belum tersedia pada web preview.');
    }
    if (await images.exists()) {
      await images.delete(recursive: true);
    }
    await images.create(recursive: true);
  }
}
