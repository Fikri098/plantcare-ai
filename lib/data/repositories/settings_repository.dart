import 'package:sqflite/sqflite.dart';

import '../../core/utils/formatters.dart';
import '../database/app_database.dart';
import '../models/common.dart';

class SettingsKeys {
  SettingsKeys._();

  static const String themeMode = 'theme_mode';
  static const String catalogUrl = 'catalog_url';
  static const String notificationsEnabled = 'notifications_enabled';
  static const String notificationsPermissionAsked = 'notifications_permission_asked';
  static const String lastCatalogSync = 'last_catalog_sync';
  static const String catalogCacheJson = 'catalog_cache_json';
  static const String onboardingSeen = 'onboarding_seen';
  static const String imageQualityStrict = 'image_quality_strict';
}

class SettingsRepository {
  SettingsRepository(this._db);

  final AppDatabase _db;

  Future<Map<String, String>> loadAll() async {
    final db = await _db.database;
    final rows = await db.query('app_settings');
    return {
      for (final row in rows) row['key'] as String: row['value'] as String,
    };
  }

  Future<String?> get(String key) async {
    final db = await _db.database;
    final rows = await db.query(
      'app_settings',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first['value'] as String;
  }

  Future<void> put(String key, String value) async {
    final db = await _db.database;
    await db.insert(
      'app_settings',
      {
        'key': key,
        'value': value,
        'updated_at': dateToDb(DateTime.now()),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> putAll(Map<String, String> values) async {
    final db = await _db.database;
    final batch = db.batch();
    final now = dateToDb(DateTime.now());
    for (final entry in values.entries) {
      batch.insert(
        'app_settings',
        {'key': entry.key, 'value': entry.value, 'updated_at': now},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<void> remove(String key) async {
    final db = await _db.database;
    await db.delete('app_settings', where: 'key = ?', whereArgs: [key]);
  }

  Future<void> clearAll() async {
    final db = await _db.database;
    await db.delete('app_settings');
  }

  static String formatCatalogSync(DateTime value) => Formatters.dateTime(value);
}
