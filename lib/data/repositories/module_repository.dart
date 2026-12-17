import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../modules/manifest/module_manifest.dart';
import '../database/app_database.dart';
import '../models/installed_module.dart';
import '../models/module_file_record.dart';

class ModuleRepository {
  ModuleRepository(this._db);

  final AppDatabase _db;

  Future<List<InstalledModule>> all({bool onlyEnabled = false}) async {
    final db = await _db.database;
    final rows = await db.query(
      'installed_modules',
      where: onlyEnabled ? 'enabled = 1' : null,
      orderBy: 'plant_name COLLATE NOCASE ASC',
    );
    return rows.map(InstalledModule.fromMap).toList(growable: false);
  }

  Future<List<InstalledModule>> withDiagnosisSupport({bool onlyEnabled = true}) async {
    final modules = await all(onlyEnabled: onlyEnabled);
    return modules.where((m) {
      try {
        return ModuleManifest.fromJson(
          _decodeManifest(m.manifestJson),
        ).supportsDiagnosis;
      } catch (_) {
        return false;
      }
    }).toList(growable: false);
  }

  Future<InstalledModule?> byId(String moduleId) async {
    final db = await _db.database;
    final rows = await db.query(
      'installed_modules',
      where: 'module_id = ?',
      whereArgs: [moduleId],
      limit: 1,
    );
    return rows.isEmpty ? null : InstalledModule.fromMap(rows.first);
  }

  Future<InstalledModule?> byPlantId(String plantId) async {
    final db = await _db.database;
    final rows = await db.query(
      'installed_modules',
      where: 'plant_id = ? AND enabled = 1',
      whereArgs: [plantId],
      limit: 1,
    );
    return rows.isEmpty ? null : InstalledModule.fromMap(rows.first);
  }

  Future<int> count() async {
    final db = await _db.database;
    final result = await db.rawQuery('SELECT COUNT(*) AS c FROM installed_modules');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  /// Registers/replaces a module atomically together with its file index.
  Future<void> register(
    InstalledModule module, {
    List<ModuleFileRecord> files = const [],
  }) async {
    final db = await _db.database;
    await db.transaction((txn) async {
      await txn.insert(
        'installed_modules',
        module.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await txn.delete(
        'module_files',
        where: 'module_id = ?',
        whereArgs: [module.moduleId],
      );
      final batch = txn.batch();
      for (final file in files) {
        batch.insert('module_files', file.toMap());
      }
      await batch.commit(noResult: true);
    });
  }

  Future<void> setEnabled(String moduleId, bool enabled) async {
    final db = await _db.database;
    await db.update(
      'installed_modules',
      {'enabled': enabled ? 1 : 0},
      where: 'module_id = ?',
      whereArgs: [moduleId],
    );
  }

  Future<void> updateStatus(String moduleId, String status) async {
    final db = await _db.database;
    await db.update(
      'installed_modules',
      {'status': status},
      where: 'module_id = ?',
      whereArgs: [moduleId],
    );
  }

  Future<void> delete(String moduleId) async {
    final db = await _db.database;
    await db.delete('installed_modules', where: 'module_id = ?', whereArgs: [moduleId]);
  }

  Future<List<ModuleFileRecord>> files(String moduleId) async {
    final db = await _db.database;
    final rows = await db.query(
      'module_files',
      where: 'module_id = ?',
      whereArgs: [moduleId],
    );
    return rows.map(ModuleFileRecord.fromMap).toList(growable: false);
  }

  Map<String, dynamic> _decodeManifest(String json) {
    try {
      final decoded = jsonDecode(json);
      return decoded is Map<String, dynamic> ? decoded : <String, dynamic>{};
    } catch (_) {
      return <String, dynamic>{};
    }
  }
}
