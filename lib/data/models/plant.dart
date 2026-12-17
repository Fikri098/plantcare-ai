import '../models/common.dart';

class Plant {
  const Plant({
    required this.id,
    required this.plantType,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    this.variety,
    this.plantingDate,
    this.location,
    this.growthStage,
    this.latestCondition,
    this.moduleId,
  });

  final String id;
  final String plantType;
  final String? variety;
  final String name;
  final DateTime? plantingDate;
  final String? location;
  final String? growthStage;
  final String? latestCondition;
  final String? moduleId;
  final DateTime createdAt;
  final DateTime updatedAt;

  Map<String, Object?> toMap() => {
        'id': id,
        'plant_type': plantType,
        'variety': variety,
        'name': name,
        'planting_date': dateToDbOrNull(plantingDate),
        'location': location,
        'growth_stage': growthStage,
        'latest_condition': latestCondition,
        'module_id': moduleId,
        'created_at': dateToDb(createdAt),
        'updated_at': dateToDb(updatedAt),
      };

  factory Plant.fromMap(Map<String, Object?> map) {
    return Plant(
      id: map['id'] as String,
      plantType: map['plant_type'] as String,
      variety: map['variety'] as String?,
      name: map['name'] as String,
      plantingDate: parseDateOrNull(map['planting_date']),
      location: map['location'] as String?,
      growthStage: map['growth_stage'] as String?,
      latestCondition: map['latest_condition'] as String?,
      moduleId: map['module_id'] as String?,
      createdAt: parseDate(map['created_at']),
      updatedAt: parseDate(map['updated_at']),
    );
  }

  Plant copyWith({
    String? plantType,
    String? variety,
    String? name,
    DateTime? plantingDate,
    String? location,
    String? growthStage,
    String? latestCondition,
    String? moduleId,
    DateTime? updatedAt,
  }) {
    return Plant(
      id: id,
      plantType: plantType ?? this.plantType,
      variety: variety ?? this.variety,
      name: name ?? this.name,
      plantingDate: plantingDate ?? this.plantingDate,
      location: location ?? this.location,
      growthStage: growthStage ?? this.growthStage,
      latestCondition: latestCondition ?? this.latestCondition,
      moduleId: moduleId ?? this.moduleId,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
