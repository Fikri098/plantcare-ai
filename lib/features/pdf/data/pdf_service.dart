import 'package:pdf/pdf.dart' hide PdfDocument;
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:uuid/uuid.dart';

import '../../../core/storage/local_storage.dart';
import '../../../data/models/diagnosis_record.dart';
import '../../../data/models/enums.dart';
import '../../../data/models/pdf_document.dart';
import '../../../data/models/plant_guide.dart';
import '../../../data/repositories/pdf_repository.dart';

class PdfService {
  PdfService({required this.storage, required this.repository});

  final LocalStorage storage;
  final PdfRepository repository;
  static const Uuid _uuid = Uuid();

  Future<PdfDocument> exportDiagnosis(DiagnosisRecord record) async {
    final pdf = pw.Document();
    final image = await _readImage(record.imagePath);
    pdf.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      build: (_) => [
        pw.Header(level: 0, child: pw.Text('PlantCare AI',
            style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold))),
        pw.Text('Laporan Diagnosis',
            style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 8),
        pw.Text('Nomor laporan: ${record.reportNumber}'),
        pw.Text('Waktu: ${record.timestamp.toLocal()}'),
        pw.Text('Tanaman: ${record.plantType}'),
        pw.Text('Modul: ${record.moduleName} v${record.moduleVersion}'),
        pw.Text('Status: ${record.status.label}'),
        pw.Text('Confidence model: ${(record.confidence * 100).toStringAsFixed(1)}%'),
        pw.Text('Model: ${record.modelVersion ?? 'Tidak tersedia'}'),
        pw.Text('Engine: ${record.engineId ?? 'Tidak tersedia'}'),
        if (image != null) ...[
          pw.SizedBox(height: 12),
          pw.Image(image, height: 220, fit: pw.BoxFit.contain),
        ],
        pw.SizedBox(height: 12),
        pw.Text('Hasil: ${record.displayLabel}',
            style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold)),
        if (record.explanation != null) pw.Text(record.explanation!),
        _section('Gejala terkait', record.symptoms),
        _section('Kemungkinan penyebab', record.causes),
        _section('Tindakan awal', record.recommendations),
        _section('Pencegahan', record.prevention),
        _section('Keamanan', record.safety),
        if (record.alternatives.isNotEmpty)
          _section('Alternatif', record.alternatives
              .map((e) => '${e.displayLabel}: ${(e.confidence * 100).toStringAsFixed(1)}%')
              .toList()),
        pw.SizedBox(height: 12),
        pw.Container(
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: PdfColors.grey400),
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
          ),
          padding: const pw.EdgeInsets.all(10),
          child: pw.Text(
            'Hasil ini merupakan bantuan identifikasi, bukan diagnosis laboratorium atau kepastian mutlak.',
          ),
        ),
        pw.SizedBox(height: 8),
        pw.Text('MODUL ID: ${record.moduleId}'),
        if (record.isMock) pw.Text('PERINGATAN: Hasil berasal dari modul/engine MOCK.',
            style: pw.TextStyle(color: PdfColors.red700)),
      ],
    ));
    final bytes = await pdf.save();
    final file = await storage.createExportFile(
      prefix: 'diagnosis_${record.reportNumber.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_')}',
    );
    await file.writeAsBytes(bytes, flush: true);
    final document = PdfDocument(
      id: _uuid.v4(),
      kind: PdfKind.diagnosis,
      title: 'Diagnosis ${record.displayLabel}',
      filePath: 'exports/${file.uri.pathSegments.last}',
      referenceId: record.id,
      createdAt: DateTime.now(),
      sizeBytes: bytes.length,
    );
    await repository.save(document);
    return document;
  }

  Future<PdfDocument> exportGuide(PlantGuide guide) async {
    final pdf = pw.Document();
    pdf.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      build: (_) => [
        pw.Header(level: 0, child: pw.Text('PlantCare AI',
            style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold))),
        pw.Text(guide.title,
            style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 6),
        pw.Text('Tanaman: ${guide.plantName}'),
        pw.Text('Kategori: ${guide.category.label}'),
        pw.Text('Versi: ${guide.contentVersion}'),
        pw.Text('Status sumber: ${guide.sourceStatus}'),
        if (guide.description.isNotEmpty) pw.Text(guide.description),
        _section('Gejala / kondisi', guide.symptoms),
        _section('Alat dan bahan', guide.materials),
        if (guide.steps.isNotEmpty) ...[
          pw.SizedBox(height: 10),
          pw.Text('Langkah',
              style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
          for (var i = 0; i < guide.steps.length; i++) ...[
            pw.Text('${i + 1}. ${guide.steps[i].title}',
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            pw.Text(guide.steps[i].body),
            if (guide.steps[i].warning != null)
              pw.Text('Peringatan: ${guide.steps[i].warning}',
                  style: pw.TextStyle(color: PdfColors.red700)),
          ],
        ],
        _section('Pencegahan', guide.prevention),
        _section('Pemantauan', guide.monitoringCriteria),
        _section('Keamanan', guide.safety),
        if (guide.references.isNotEmpty) ...[
          pw.SizedBox(height: 10),
          pw.Text('Referensi',
              style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
          for (final ref in guide.references)
            pw.Text('${ref.organization} - ${ref.title}${ref.url.isEmpty ? "" : " (${ref.url})"}'),
        ],
        if (guide.isMock)
          pw.Text('Konten ini adalah fixture MOCK dan belum tervalidasi ahli.',
              style: pw.TextStyle(color: PdfColors.red700)),
      ],
    ));
    final bytes = await pdf.save();
    final file = await storage.createExportFile(
      prefix: 'panduan_${guide.guideId.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_')}',
    );
    await file.writeAsBytes(bytes, flush: true);
    final document = PdfDocument(
      id: _uuid.v4(),
      kind: PdfKind.guide,
      title: guide.title,
      filePath: 'exports/${file.uri.pathSegments.last}',
      referenceId: guide.guideId,
      createdAt: DateTime.now(),
      sizeBytes: bytes.length,
    );
    await repository.save(document);
    return document;
  }

  Future<PdfDocument> exportCombined(List<DiagnosisRecord> records) async {
    final pdf = pw.Document();
    pdf.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      build: (_) => [
        pw.Header(level: 0, child: pw.Text('PlantCare AI',
            style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold))),
        pw.Text('Gabungan Riwayat Diagnosis',
            style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 10),
        pw.Text('Jumlah catatan: ${records.length}'),
        pw.SizedBox(height: 12),
        for (var i = 0; i < records.length; i++) ...[
          pw.Container(
            decoration: pw.BoxDecoration(
              border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey300)),
            ),
            padding: const pw.EdgeInsets.only(bottom: 8),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('${i + 1}. ${records[i].displayLabel}',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                pw.Text('Nomor: ${records[i].reportNumber}'),
                pw.Text('Waktu: ${records[i].timestamp.toLocal()}'),
                pw.Text('Tanaman: ${records[i].plantType}'),
                pw.Text('Status: ${records[i].status.label}'),
                pw.Text('Confidence: ${(records[i].confidence * 100).toStringAsFixed(1)}%'),
                if (records[i].recommendations.isNotEmpty)
                  pw.Text('Tindakan: ${records[i].recommendations.join("; ")}'),
                if (records[i].isMock)
                  pw.Text('MOCK — bukan diagnosis nyata',
                      style: pw.TextStyle(color: PdfColors.red700)),
              ],
            ),
          ),
          pw.SizedBox(height: 10),
        ],
        pw.SizedBox(height: 12),
        pw.Text(
          'Gabungan ini hanya ringkasan bantuan identifikasi dan bukan diagnosis laboratorium.',
        ),
      ],
    ));
    final bytes = await pdf.save();
    final file = await storage.createExportFile(prefix: 'diagnosis_gabungan');
    await file.writeAsBytes(bytes, flush: true);
    final document = PdfDocument(
      id: const Uuid().v4(),
      kind: PdfKind.combined,
      title: 'Gabungan Riwayat Diagnosis',
      filePath: 'exports/${file.uri.pathSegments.last}',
      createdAt: DateTime.now(),
      sizeBytes: bytes.length,
    );
    await repository.save(document);
    return document;
  }

  Future<pw.MemoryImage?> _readImage(String? relativePath) async {
    if (relativePath == null || relativePath.isEmpty) return null;
    try {
      final file = storage.resolve(relativePath);
      if (!await file.exists()) return null;
      return pw.MemoryImage(await file.readAsBytes());
    } catch (_) {
      return null;
    }
  }

  Future<void> preview(PdfDocument document) async {
    final file = storage.resolve(document.filePath);
    if (!await file.exists()) throw StateError('File PDF tidak ditemukan.');
    await Printing.layoutPdf(onLayout: (_) async => file.readAsBytes());
  }

  pw.Widget _section(String title, List<String> items) {
    if (items.isEmpty) return pw.SizedBox();
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(height: 10),
        pw.Text(title, style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
        for (final item in items) pw.Bullet(text: item),
      ],
    );
  }
}
