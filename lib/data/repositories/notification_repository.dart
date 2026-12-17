import 'package:sqflite/sqflite.dart';

import '../database/app_database.dart';
import '../models/notification_schedule.dart';

class NotificationRepository {
  NotificationRepository(this._db);

  final AppDatabase _db;

  Future<void> save(NotificationSchedule schedule) async {
    final db = await _db.database;
    await db.insert(
      'notification_schedules',
      schedule.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<NotificationSchedule>> all({bool? enabled}) async {
    final db = await _db.database;
    final rows = await db.query(
      'notification_schedules',
      where: enabled == null ? null : 'enabled = ?',
      whereArgs: enabled == null ? null : [enabled ? 1 : 0],
      orderBy: 'scheduled_at ASC',
    );
    return rows.map(NotificationSchedule.fromMap).toList(growable: false);
  }

  Future<void> setEnabled(String id, bool enabled) async {
    final db = await _db.database;
    await db.update(
      'notification_schedules',
      {'enabled': enabled ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> delete(String id) async {
    final db = await _db.database;
    await db.delete('notification_schedules', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteForTarget(String targetType, String targetId) async {
    final db = await _db.database;
    await db.delete(
      'notification_schedules',
      where: 'target_type = ? AND target_id = ?',
      whereArgs: [targetType, targetId],
    );
  }
}
