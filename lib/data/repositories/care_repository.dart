import 'package:sqflite/sqflite.dart';

import '../database/app_database.dart';
import '../models/care_action.dart';

class CareRepository {
  CareRepository(this._db);

  final AppDatabase _db;

  Future<void> add(CareAction action) async {
    final db = await _db.database;
    await db.insert('care_actions', action.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<CareAction>> forPlant(String plantId, {int limit = 100}) async {
    final db = await _db.database;
    final rows = await db.query(
      'care_actions',
      where: 'plant_id = ?',
      whereArgs: [plantId],
      orderBy: 'performed_at DESC',
      limit: limit,
    );
    return rows.map(CareAction.fromMap).toList(growable: false);
  }

  Future<CareAction?> latest() async {
    final db = await _db.database;
    final rows = await db.query('care_actions', orderBy: 'performed_at DESC', limit: 1);
    return rows.isEmpty ? null : CareAction.fromMap(rows.first);
  }

  Future<int> count() async {
    final db = await _db.database;
    final result = await db.rawQuery('SELECT COUNT(*) AS c FROM care_actions');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<void> setDone(String id, bool done) async {
    final db = await _db.database;
    await db.update('care_actions', {'done': done ? 1 : 0}, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> delete(String id) async {
    final db = await _db.database;
    await db.delete('care_actions', where: 'id = ?', whereArgs: [id]);
  }
}
