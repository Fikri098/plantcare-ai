import 'dart:convert';

import '../models/common.dart';
import '../models/enums.dart';

class DiagnosisAlternative {
  const DiagnosisAlternative({required this.label, required this.displayLabel, required this.confidence});

  final String label;
  final String displayLabel;
  final double confidence;

  Map<String, dynamic> toJson() => {
        'label': label,
        'display_label': displayLabel,
        'confidence': confidence,
      };

  factory DiagnosisAlternative.fromJson(Map<String, dynamic> json) {
    return DiagnosisAlternative(
      label: json['label'] as String? ?? '',
      displayLabel: json['display_label'] as String? ?? json['label'] as String? ?? '',
      confidence: (json['confidence'] as num? ?? 0).toDouble(),
    );
  }
}

class DiagnosisRecord {
  const DiagnosisRecord({
    required this.id,
    required this.reportNumber,
    required this.moduleId,
    required this.moduleName,
    required this.moduleVersion,
    required this.plantType,
    required this.timestamp,
    required this.predictedLabel,
    required this.displayLabel,
    required this.confidence,
    required this.status,
    required this.isMock,
    required this.symptoms,
    required this.recommendations,
    required this.alternatives,
    required this.guideIds,
    this.plantRecordId,
    this.modelVersion,
    this.imagePath,
    this.explanation,
    this.limitations,
    this.engineId,
    this.causes = const [],
    this.prevention = const [],
    this.safety = const [],
  });

  final String id;
  final String reportNumber;
  final String? plantRecordId;
  final String moduleId;
  final String moduleName;
  final String moduleVersion;
  final String? modelVersion;
  final String plantType;
  final DateTime timestamp;
  final String? imagePath;
  final String predictedLabel;
  final String displayLabel;
  final double confidence;
  final DiagnosisStatus status;
  final bool isMock;
  final String? explanation;
  final List<String> symptoms;
  final List<String> causes;
  final List<String> recommendations;
  final List<String> prevention;
  final List<String> safety;
  final List<DiagnosisAlternative> alternatives;
  final List<String> guideIds;
  final String? limitations;
  final String? engineId;

  bool get isConclusive => status == DiagnosisStatus.accepted;

  Map<String, Object?> toMap() => {
        'id': id,
        'report_number': reportNumber,
        'plant_record_id': plantRecordId,
        'module_id': moduleId,
        'module_name': moduleName,
        'module_version': moduleVersion,
        'model_version': modelVersion,
        'plant_type': plantType,
        'timestamp': dateToDb(timestamp),
        'image_path': imagePath,
        'predicted_label': predictedLabel,
        'display_label': displayLabel,
        'confidence': confidence,
        'status': status.name,
        'is_mock': isMock ? 1 : 0,
        'explanation': explanation,
        'symptoms_json': jsonEncode(symptoms),
        'causes_json': jsonEncode(causes),
        'recommendations_json': jsonEncode(recommendations),
        'prevention_json': jsonEncode(prevention),
        'safety_json': jsonEncode(safety),
        'alternatives_json': jsonEncode(alternatives.map((e) => e.toJson()).toList()),
        'guide_ids_json': jsonEncode(guideIds),
        'limitations': limitations,
        'engine_id': engineId,
      };

  factory DiagnosisRecord.fromMap(Map<String, Object?> map) {
    final alternativesRaw = map['alternatives_json'] as String?;
    final alternatives = <DiagnosisAlternative>[];
    if (alternativesRaw != null && alternativesRaw.isNotEmpty) {
      final decoded = jsonDecode(alternativesRaw);
      if (decoded is List) {
        for (final entry in decoded) {
          if (entry is Map<String, dynamic>) {
            alternatives.add(DiagnosisAlternative.fromJson(entry));
          }
        }
      }
    }
    return DiagnosisRecord(
      id: map['id'] as String,
      reportNumber: map['report_number'] as String,
      plantRecordId: map['plant_record_id'] as String?,
      moduleId: map['module_id'] as String,
      moduleName: map['module_name'] as String,
      moduleVersion: map['module_version'] as String,
      modelVersion: map['model_version'] as String?,
      plantType: map['plant_type'] as String,
      timestamp: parseDate(map['timestamp']),
      imagePath: map['image_path'] as String?,
      predictedLabel: map['predicted_label'] as String,
      displayLabel: map['display_label'] as String,
      confidence: (map['confidence'] as num? ?? 0).toDouble(),
      status: DiagnosisStatus.fromName(map['status'] as String?),
      isMock: (map['is_mock'] as int? ?? 0) == 1,
      explanation: map['explanation'] as String?,
      symptoms: parseStringList(_decodeList(map['symptoms_json'])),
      causes: parseStringList(_decodeList(map['causes_json'])),
      recommendations: parseStringList(_decodeList(map['recommendations_json'])),
      prevention: parseStringList(_decodeList(map['prevention_json'])),
      safety: parseStringList(_decodeList(map['safety_json'])),
      alternatives: alternatives,
      guideIds: parseStringList(_decodeList(map['guide_ids_json'])),
      limitations: map['limitations'] as String?,
      engineId: map['engine_id'] as String?,
    );
  }

  static List<dynamic>? _decodeList(Object? value) {
    if (value is! String || value.isEmpty) return null;
    try {
      final decoded = jsonDecode(value);
      return decoded is List ? decoded : null;
    } catch (_) {
      return null;
    }
  }
}
