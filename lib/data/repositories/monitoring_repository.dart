import 'package:sqflite/sqflite.dart';

import '../database/app_database.dart';
import '../models/monitoring_record.dart';

class MonitoringRepository {
  MonitoringRepository(this._db);

  final AppDatabase _db;

  Future<void> add(MonitoringRecord record) async {
    final db = await _db.database;
    await db.insert(
      'monitoring_records',
      record.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<MonitoringRecord>> forPlant(String plantId, {int limit = 100}) async {
    final db = await _db.database;
    final rows = await db.query(
      'monitoring_records',
      where: 'plant_id = ?',
      whereArgs: [plantId],
      orderBy: 'created_at DESC',
      limit: limit,
    );
    return rows.map(MonitoringRecord.fromMap).toList(growable: false);
  }

  Future<MonitoringRecord?> latestForPlant(String plantId) async {
    final db = await _db.database;
    final rows = await db.query(
      'monitoring_records',
      where: 'plant_id = ?',
      whereArgs: [plantId],
      orderBy: 'created_at DESC',
      limit: 1,
    );
    return rows.isEmpty ? null : MonitoringRecord.fromMap(rows.first);
  }

  Future<List<MonitoringRecord>> all({int limit = 200}) async {
    final db = await _db.database;
    final rows = await db.query(
      'monitoring_records',
      orderBy: 'created_at DESC',
      limit: limit,
    );
    return rows.map(MonitoringRecord.fromMap).toList(growable: false);
  }

  Future<List<MonitoringRecord>> upcoming({DateTime? from, int limit = 20}) async {
    final db = await _db.database;
    final start = from ?? DateTime.now();
    final rows = await db.query(
      'monitoring_records',
      where: 'next_check_at IS NOT NULL AND next_check_at >= ?',
      whereArgs: [start.toUtc().toIso8601String()],
      orderBy: 'next_check_at ASC',
      limit: limit,
    );
    return rows.map(MonitoringRecord.fromMap).toList(growable: false);
  }

  Future<int> count() async {
    final db = await _db.database;
    final result = await db.rawQuery('SELECT COUNT(*) AS c FROM monitoring_records');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<void> delete(String id) async {
    final db = await _db.database;
    await db.delete('monitoring_records', where: 'id = ?', whereArgs: [id]);
  }
}
