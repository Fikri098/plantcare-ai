import '../models/common.dart';
import '../models/enums.dart';

class MonitoringRecord {
  const MonitoringRecord({
    required this.id,
    required this.plantId,
    required this.status,
    required this.createdAt,
    this.diagnosisId,
    this.notes,
    this.photoPath,
    this.nextCheckAt,
  });

  final String id;
  final String plantId;
  final String? diagnosisId;
  final RecoveryStatus status;
  final String? notes;
  final String? photoPath;
  final DateTime createdAt;
  final DateTime? nextCheckAt;

  Map<String, Object?> toMap() => {
        'id': id,
        'plant_id': plantId,
        'diagnosis_id': diagnosisId,
        'status': status.name,
        'notes': notes,
        'photo_path': photoPath,
        'created_at': dateToDb(createdAt),
        'next_check_at': dateToDbOrNull(nextCheckAt),
      };

  factory MonitoringRecord.fromMap(Map<String, Object?> map) => MonitoringRecord(
        id: map['id'] as String,
        plantId: map['plant_id'] as String,
        diagnosisId: map['diagnosis_id'] as String?,
        status: RecoveryStatus.fromName(map['status'] as String?),
        notes: map['notes'] as String?,
        photoPath: map['photo_path'] as String?,
        createdAt: parseDate(map['created_at']),
        nextCheckAt: parseDateOrNull(map['next_check_at']),
      );
}
