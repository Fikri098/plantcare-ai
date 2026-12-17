import 'package:sqflite/sqflite.dart';

import '../database/app_database.dart';
import '../models/plant.dart';

class PlantRepository {
  PlantRepository(this._db);

  final AppDatabase _db;

  Future<List<Plant>> all() async {
    final db = await _db.database;
    final rows = await db.query('plants', orderBy: 'updated_at DESC');
    return rows.map(Plant.fromMap).toList(growable: false);
  }

  Future<Plant?> byId(String id) async {
    final db = await _db.database;
    final rows = await db.query('plants', where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : Plant.fromMap(rows.first);
  }

  Future<int> count() async {
    final db = await _db.database;
    final result = await db.rawQuery('SELECT COUNT(*) AS c FROM plants');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<void> save(Plant plant) async {
    final db = await _db.database;
    await db.insert('plants', plant.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> delete(String id) async {
    final db = await _db.database;
    await db.delete('plants', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> updateCondition(String id, String condition) async {
    final db = await _db.database;
    await db.update(
      'plants',
      {
        'latest_condition': condition,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
