import 'package:sqflite/sqflite.dart';

import '../database/app_database.dart';
import '../models/pdf_document.dart';

class PdfRepository {
  PdfRepository(this._db);

  final AppDatabase _db;

  Future<void> save(PdfDocument document) async {
    final db = await _db.database;
    await db.insert('pdf_documents', document.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<PdfDocument>> all({int limit = 200}) async {
    final db = await _db.database;
    final rows = await db.query('pdf_documents', orderBy: 'created_at DESC', limit: limit);
    return rows.map(PdfDocument.fromMap).toList(growable: false);
  }

  Future<PdfDocument?> byId(String id) async {
    final db = await _db.database;
    final rows = await db.query('pdf_documents', where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : PdfDocument.fromMap(rows.first);
  }

  Future<int> count() async {
    final db = await _db.database;
    final result = await db.rawQuery('SELECT COUNT(*) AS c FROM pdf_documents');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<void> delete(String id) async {
    final db = await _db.database;
    await db.delete('pdf_documents', where: 'id = ?', whereArgs: [id]);
  }
}
