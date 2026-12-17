import 'package:sqflite/sqflite.dart';

import '../database/app_database.dart';
import '../models/enums.dart';
import '../models/plant_guide.dart';

class GuideRepository {
  GuideRepository(this._db);

  final AppDatabase _db;

  /// Replaces all guides for a module inside a single transaction.
  Future<void> replaceForModule(String moduleId, List<PlantGuide> guides) async {
    final db = await _db.database;
    await db.transaction((txn) async {
      await txn.delete('care_guides', where: 'module_id = ?', whereArgs: [moduleId]);
      await txn.delete('treatment_guides', where: 'module_id = ?', whereArgs: [moduleId]);
      final batch = txn.batch();
      for (final guide in guides) {
        batch.insert('care_guides', guide.toRow(), conflictAlgorithm: ConflictAlgorithm.replace);
        if (guide.category == GuideCategory.disease) {
          batch.insert(
            'treatment_guides',
            {
              'guide_id': guide.guideId,
              'plant_id': guide.plantId,
              'module_id': guide.moduleId,
              'title': guide.title,
              'content_json': guide.toRow()['content_json'],
              'source_status': guide.sourceStatus,
              'content_version': guide.contentVersion,
              'last_verified_at': guide.lastVerifiedAt,
              'reviewer': guide.reviewer,
              'is_mock': guide.isMock ? 1 : 0,
            },
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }
      await batch.commit(noResult: true);
    });
  }

  Future<void> removeForModule(String moduleId) async {
    final db = await _db.database;
    await db.transaction((txn) async {
      await txn.delete('care_guides', where: 'module_id = ?', whereArgs: [moduleId]);
      await txn.delete('treatment_guides', where: 'module_id = ?', whereArgs: [moduleId]);
    });
  }

  Future<List<PlantGuide>> list({String? plantId, String? moduleId, GuideCategory? category}) async {
    final db = await _db.database;
    final where = <String>[];
    final args = <Object?>[];
    if (plantId != null) {
      where.add('plant_id = ?');
      args.add(plantId);
    }
    if (moduleId != null) {
      where.add('module_id = ?');
      args.add(moduleId);
    }
    if (category != null) {
      where.add('category = ?');
      args.add(category.name);
    }
    final rows = await db.query(
      'care_guides',
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'category ASC, title COLLATE NOCASE ASC',
    );
    return rows.map(PlantGuide.fromRow).toList(growable: false);
  }

  Future<PlantGuide?> byId(String guideId) async {
    final db = await _db.database;
    final rows = await db.query(
      'care_guides',
      where: 'guide_id = ?',
      whereArgs: [guideId],
      limit: 1,
    );
    return rows.isEmpty ? null : PlantGuide.fromRow(rows.first);
  }

  Future<List<PlantGuide>> forPlant(String plantId) => list(plantId: plantId);

  Future<int> count() async {
    final db = await _db.database;
    final result = await db.rawQuery('SELECT COUNT(*) AS c FROM care_guides');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<void> delete(String guideId) async {
    final db = await _db.database;
    await db.delete('care_guides', where: 'guide_id = ?', whereArgs: [guideId]);
    await db.delete('treatment_guides', where: 'guide_id = ?', whereArgs: [guideId]);
  }
}
