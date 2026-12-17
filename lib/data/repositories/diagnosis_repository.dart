import 'package:sqflite/sqflite.dart';

import '../database/app_database.dart';
import '../models/diagnosis_image.dart';
import '../models/diagnosis_record.dart';

class DiagnosisFilter {
  const DiagnosisFilter({
    this.from,
    this.to,
    this.plantRecordId,
    this.label,
    this.moduleId,
    this.onlyMock,
  });

  final DateTime? from;
  final DateTime? to;
  final String? plantRecordId;
  final String? label;
  final String? moduleId;
  final bool? onlyMock;

  bool get isEmpty =>
      from == null &&
      to == null &&
      plantRecordId == null &&
      label == null &&
      moduleId == null &&
      onlyMock == null;
}

class DiagnosisRepository {
  DiagnosisRepository(this._db);

  final AppDatabase _db;

  Future<void> save(DiagnosisRecord record, {List<DiagnosisImage> images = const []}) async {
    final db = await _db.database;
    await db.transaction((txn) async {
      await txn.insert(
        'diagnosis_records',
        record.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      for (final image in images) {
        await txn.insert(
          'diagnosis_images',
          image.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<DiagnosisRecord?> byId(String id) async {
    final db = await _db.database;
    final rows = await db.query(
      'diagnosis_records',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : DiagnosisRecord.fromMap(rows.first);
  }

  Future<List<DiagnosisRecord>> list({
    DiagnosisFilter filter = const DiagnosisFilter(),
    int limit = 200,
    int offset = 0,
  }) async {
    final db = await _db.database;
    final where = <String>[];
    final args = <Object?>[];
    if (filter.from != null) {
      where.add('timestamp >= ?');
      args.add(filter.from!.toUtc().toIso8601String());
    }
    if (filter.to != null) {
      where.add('timestamp <= ?');
      args.add(filter.to!.toUtc().toIso8601String());
    }
    if (filter.plantRecordId != null) {
      where.add('plant_record_id = ?');
      args.add(filter.plantRecordId);
    }
    if (filter.label != null) {
      where.add('predicted_label = ?');
      args.add(filter.label);
    }
    if (filter.moduleId != null) {
      where.add('module_id = ?');
      args.add(filter.moduleId);
    }
    if (filter.onlyMock != null) {
      where.add('is_mock = ?');
      args.add(filter.onlyMock! ? 1 : 0);
    }

    final rows = await db.query(
      'diagnosis_records',
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'timestamp DESC',
      limit: limit,
      offset: offset,
    );
    return rows.map(DiagnosisRecord.fromMap).toList(growable: false);
  }

  Future<List<DiagnosisRecord>> forPlant(String plantId, {int limit = 50}) {
    return list(filter: DiagnosisFilter(plantRecordId: plantId), limit: limit);
  }

  Future<DiagnosisRecord?> latest() async {
    final rows = await list(limit: 1);
    return rows.isEmpty ? null : rows.first;
  }

  Future<int> count() async {
    final db = await _db.database;
    final result = await db.rawQuery('SELECT COUNT(*) AS c FROM diagnosis_records');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<Set<String>> distinctLabels() async {
    final db = await _db.database;
    final rows = await db.rawQuery(
      'SELECT DISTINCT predicted_label, display_label FROM diagnosis_records ORDER BY display_label',
    );
    return rows
        .map((row) => '${row['predicted_label']}|${row['display_label']}')
        .toSet();
  }

  Future<void> delete(String id) async {
    final db = await _db.database;
    await db.delete('diagnosis_records', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<DiagnosisImage>> images(String diagnosisId) async {
    final db = await _db.database;
    final rows = await db.query(
      'diagnosis_images',
      where: 'diagnosis_id = ?',
      whereArgs: [diagnosisId],
      orderBy: 'created_at ASC',
    );
    return rows.map(DiagnosisImage.fromMap).toList(growable: false);
  }

  Future<void> addImage(DiagnosisImage image) async {
    final db = await _db.database;
    await db.insert('diagnosis_images', image.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }
}
