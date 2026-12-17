import '../models/common.dart';
import '../models/enums.dart';

class PdfDocument {
  const PdfDocument({
    required this.id,
    required this.kind,
    required this.title,
    required this.filePath,
    required this.createdAt,
    required this.sizeBytes,
    this.referenceId,
  });

  final String id;
  final PdfKind kind;
  final String title;
  final String filePath;
  final String? referenceId;
  final DateTime createdAt;
  final int sizeBytes;

  Map<String, Object?> toMap() => {
        'id': id,
        'kind': kind.name,
        'title': title,
        'file_path': filePath,
        'reference_id': referenceId,
        'created_at': dateToDb(createdAt),
        'size_bytes': sizeBytes,
      };

  factory PdfDocument.fromMap(Map<String, Object?> map) => PdfDocument(
        id: map['id'] as String,
        kind: PdfKind.fromName(map['kind'] as String?),
        title: map['title'] as String,
        filePath: map['file_path'] as String,
        referenceId: map['reference_id'] as String?,
        createdAt: parseDate(map['created_at']),
        sizeBytes: map['size_bytes'] as int? ?? 0,
      );
}
