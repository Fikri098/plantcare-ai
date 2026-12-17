import '../models/common.dart';

class DiagnosisImage {
  const DiagnosisImage({
    required this.id,
    required this.diagnosisId,
    required this.filePath,
    required this.kind,
    required this.createdAt,
  });

  final String id;
  final String diagnosisId;
  final String filePath;
  final String kind; // original | followup | processed
  final DateTime createdAt;

  Map<String, Object?> toMap() => {
        'id': id,
        'diagnosis_id': diagnosisId,
        'file_path': filePath,
        'kind': kind,
        'created_at': dateToDb(createdAt),
      };

  factory DiagnosisImage.fromMap(Map<String, Object?> map) => DiagnosisImage(
        id: map['id'] as String,
        diagnosisId: map['diagnosis_id'] as String,
        filePath: map['file_path'] as String,
        kind: map['kind'] as String,
        createdAt: parseDate(map['created_at']),
      );
}
