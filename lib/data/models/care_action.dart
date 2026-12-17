import '../models/common.dart';

class CareAction {
  const CareAction({
    required this.id,
    required this.plantId,
    required this.actionType,
    required this.title,
    required this.performedAt,
    required this.done,
    this.guideId,
    this.diagnosisId,
    this.notes,
  });

  final String id;
  final String plantId;
  final String? guideId;
  final String? diagnosisId;
  final String actionType;
  final String title;
  final String? notes;
  final DateTime performedAt;
  final bool done;

  Map<String, Object?> toMap() => {
        'id': id,
        'plant_id': plantId,
        'guide_id': guideId,
        'diagnosis_id': diagnosisId,
        'action_type': actionType,
        'title': title,
        'notes': notes,
        'performed_at': dateToDb(performedAt),
        'done': done ? 1 : 0,
      };

  factory CareAction.fromMap(Map<String, Object?> map) => CareAction(
        id: map['id'] as String,
        plantId: map['plant_id'] as String,
        guideId: map['guide_id'] as String?,
        diagnosisId: map['diagnosis_id'] as String?,
        actionType: map['action_type'] as String,
        title: map['title'] as String,
        notes: map['notes'] as String?,
        performedAt: parseDate(map['performed_at']),
        done: (map['done'] as int? ?? 0) == 1,
      );
}
