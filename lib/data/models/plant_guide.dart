import 'dart:convert';

import '../models/enums.dart';

class GuideStep {
  const GuideStep({required this.title, required this.body, this.warning});

  final String title;
  final String body;
  final String? warning;

  factory GuideStep.fromJson(Object? value, int index) {
    if (value is String) {
      return GuideStep(title: 'Langkah ${index + 1}', body: value);
    }
    if (value is Map<String, dynamic>) {
      return GuideStep(
        title: value['title'] as String? ?? 'Langkah ${index + 1}',
        body: value['body'] as String? ?? value['description'] as String? ?? '',
        warning: value['warning'] as String?,
      );
    }
    return GuideStep(title: 'Langkah ${index + 1}', body: '');
  }

  Map<String, dynamic> toJson() => {
    'title': title,
    'body': body,
    if (warning != null) 'warning': warning,
  };
}

class GuideSource {
  const GuideSource({
    required this.title,
    required this.organization,
    this.id = '',
    this.url = '',
    this.evidenceLevel = 'unverified',
    this.lastVerifiedAt = '',
  });

  final String title;
  final String organization;
  final String id;
  final String url;
  final String evidenceLevel;
  final String lastVerifiedAt;

  factory GuideSource.fromJson(Object? value) {
    if (value is String) {
      return GuideSource(title: value, organization: 'Tidak disebutkan');
    }
    if (value is Map<String, dynamic>) {
      return GuideSource(
        id: value['id'] as String? ?? value['source_id'] as String? ?? '',
        title:
            value['title'] as String? ??
            value['source_title'] as String? ??
            'Sumber',
        organization:
            value['organization'] as String? ??
            value['source_organization'] as String? ??
            'Tidak disebutkan',
        url: value['url'] as String? ?? value['source_url'] as String? ?? '',
        evidenceLevel: value['evidence_level'] as String? ?? 'unverified',
        lastVerifiedAt:
            value['last_verified_at'] as String? ??
            value['verified_at'] as String? ??
            '',
      );
    }
    return const GuideSource(
      title: 'Sumber tidak tersedia',
      organization: 'Tidak disebutkan',
    );
  }

  Map<String, dynamic> toJson() => {
    if (id.isNotEmpty) 'id': id,
    'title': title,
    'organization': organization,
    'url': url,
    'evidence_level': evidenceLevel,
    'last_verified_at': lastVerifiedAt,
  };
}

/// Normalized, plant-specific care guide loaded from a module knowledge base.
class PlantGuide {
  const PlantGuide({
    required this.guideId,
    required this.plantId,
    required this.plantName,
    required this.moduleId,
    required this.title,
    required this.category,
    required this.summary,
    required this.description,
    required this.symptoms,
    required this.causes,
    required this.materials,
    required this.steps,
    required this.safety,
    required this.prevention,
    required this.monitoringCriteria,
    required this.references,
    required this.sourceStatus,
    required this.contentVersion,
    required this.lastVerifiedAt,
    required this.reviewer,
    required this.isMock,
    this.applicableGrowthStage = '',
    this.targetConditions = const [],
    this.expertReviewStatus = 'not_recorded',
    this.expertReviewerRole = '',
    this.expertReviewedAt = '',
  });

  final String guideId;
  final String plantId;
  final String plantName;
  final String moduleId;
  final String title;
  final GuideCategory category;
  final String summary;
  final String description;
  final String applicableGrowthStage;
  final List<String> targetConditions;
  final List<String> symptoms;
  final List<String> causes;
  final List<String> materials;
  final List<GuideStep> steps;
  final List<String> safety;
  final List<String> prevention;
  final List<String> monitoringCriteria;
  final List<GuideSource> references;
  final String sourceStatus;
  final String contentVersion;
  final String lastVerifiedAt;
  final String reviewer;
  final bool isMock;
  final String expertReviewStatus;
  final String expertReviewerRole;
  final String expertReviewedAt;

  String get expertReviewStatusLabel {
    switch (expertReviewStatus) {
      case 'pending':
        return 'Menunggu tinjauan ahli';
      case 'in_review':
        return 'Sedang ditinjau ahli';
      case 'expert_reviewed':
        return 'Sudah ditinjau ahli';
      case 'changes_requested':
        return 'Perlu perbaikan';
      default:
        return 'Status tinjauan belum dicatat';
    }
  }

  bool get isVerified =>
      sourceStatus == 'verified' || sourceStatus == 'expert_reviewed';

  factory PlantGuide.fromModuleJson(
    Map<String, dynamic> json, {
    required String moduleId,
    required String plantId,
    required String plantName,
    required bool isMock,
    required GuideCategory defaultCategory,
    Map<String, dynamic>? sharedMetadata,
    Map<String, GuideSource>? sourceIndex,
  }) {
    final meta = sharedMetadata ?? const <String, dynamic>{};
    final refs = <GuideSource>[];
    final rawRefs =
        json['references'] ?? json['source_ids'] ?? meta['references'];
    if (rawRefs is List) {
      for (final entry in rawRefs) {
        if (entry is String && sourceIndex?.containsKey(entry) == true) {
          refs.add(sourceIndex![entry]!);
        } else {
          refs.add(GuideSource.fromJson(entry));
        }
      }
    }
    final category = _moduleGuideCategory(
      json['category'] as String?,
      defaultCategory,
    );
    return PlantGuide(
      guideId:
          json['guide_id'] as String? ??
          '${moduleId}_${json['title']?.toString().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_') ?? 'guide'}',
      plantId: json['plant_id'] as String? ?? plantId,
      plantName: plantName,
      moduleId: moduleId,
      title: json['title'] as String? ?? 'Panduan',
      category: category,
      summary: json['summary'] as String? ?? '',
      description: json['description'] as String? ?? '',
      applicableGrowthStage:
          json['applicable_growth_stage'] as String? ??
          json['growth_stage'] as String? ??
          '',
      targetConditions: _stringListOrSingle(
        json['target_conditions'] ?? json['target_condition'],
      ),
      symptoms: _stringList(json['symptoms'] ?? json['symptoms_or_cause']),
      causes: _stringList(json['causes'] ?? json['probable_causes']),
      materials: _stringList(json['materials'] ?? json['tools_or_materials']),
      steps: (json['steps'] as List<dynamic>? ?? const [])
          .asMap()
          .entries
          .map((e) => GuideStep.fromJson(e.value, e.key))
          .toList(growable: false),
      safety: _stringList(json['safety']),
      prevention: _stringList(json['prevention']),
      monitoringCriteria: _stringList(json['monitoring_criteria']),
      references: refs,
      sourceStatus:
          json['source_status'] as String? ??
          json['verification_status'] as String? ??
          meta['source_status'] as String? ??
          'unverified',
      contentVersion:
          json['content_version'] as String? ??
          meta['content_version'] as String? ??
          '0.0.0',
      lastVerifiedAt:
          json['last_verified_at'] as String? ??
          json['verified_at'] as String? ??
          meta['last_verified_at'] as String? ??
          '',
      reviewer:
          json['expert_reviewer'] as String? ??
          json['reviewer'] as String? ??
          meta['expert_reviewer'] as String? ??
          meta['reviewer'] as String? ??
          '',
      isMock: isMock,
      expertReviewStatus:
          json['expert_review_status'] as String? ??
          meta['expert_review_status'] as String? ??
          'not_recorded',
      expertReviewerRole:
          json['expert_reviewer_role'] as String? ??
          meta['expert_reviewer_role'] as String? ??
          '',
      expertReviewedAt:
          json['reviewed_at'] as String? ??
          meta['reviewed_at'] as String? ??
          '',
    );
  }

  Map<String, Object?> toRow() => {
    'guide_id': guideId,
    'plant_id': plantId,
    'plant_name': plantName,
    'module_id': moduleId,
    'title': title,
    'category': category.name,
    'summary': summary,
    'description': description,
    'content_json': jsonEncode(toContentJson()),
    'source_status': sourceStatus,
    'content_version': contentVersion,
    'last_verified_at': lastVerifiedAt,
    'reviewer': reviewer,
    'is_mock': isMock ? 1 : 0,
  };

  Map<String, dynamic> toContentJson() => {
    'guide_id': guideId,
    'plant_id': plantId,
    'plant_name': plantName,
    'title': title,
    'category': category.name,
    'summary': summary,
    'description': description,
    'applicable_growth_stage': applicableGrowthStage,
    'target_conditions': targetConditions,
    'symptoms': symptoms,
    'causes': causes,
    'materials': materials,
    'steps': steps.map((e) => e.toJson()).toList(),
    'safety': safety,
    'prevention': prevention,
    'monitoring_criteria': monitoringCriteria,
    'references': references.map((e) => e.toJson()).toList(),
    'source_status': sourceStatus,
    'content_version': contentVersion,
    'last_verified_at': lastVerifiedAt,
    'reviewer': reviewer,
    'expert_review_status': expertReviewStatus,
    'expert_reviewer': reviewer,
    'expert_reviewer_role': expertReviewerRole,
    'reviewed_at': expertReviewedAt,
    'is_mock': isMock,
  };

  factory PlantGuide.fromRow(Map<String, Object?> row) {
    final content =
        jsonDecode(row['content_json'] as String) as Map<String, dynamic>;
    return PlantGuide.fromModuleJson(
      content,
      moduleId: row['module_id'] as String,
      plantId:
          row['plant_id'] as String? ?? content['plant_id'] as String? ?? '',
      plantName: row['plant_name'] as String? ?? '',
      isMock: (row['is_mock'] as int? ?? 0) == 1,
      defaultCategory: GuideCategory.fromName(row['category'] as String?),
    ).copyWith(
      summary: row['summary'] as String? ?? content['summary'] as String? ?? '',
      sourceStatus: row['source_status'] as String? ?? 'unverified',
      contentVersion: row['content_version'] as String? ?? '0.0.0',
      lastVerifiedAt: row['last_verified_at'] as String? ?? '',
      reviewer: row['reviewer'] as String? ?? '',
    );
  }

  PlantGuide copyWith({
    String? summary,
    String? sourceStatus,
    String? contentVersion,
    String? lastVerifiedAt,
    String? reviewer,
    String? expertReviewStatus,
    String? expertReviewerRole,
    String? expertReviewedAt,
  }) {
    return PlantGuide(
      guideId: guideId,
      plantId: plantId,
      plantName: plantName,
      moduleId: moduleId,
      title: title,
      category: category,
      summary: summary ?? this.summary,
      description: description,
      applicableGrowthStage: applicableGrowthStage,
      targetConditions: targetConditions,
      symptoms: symptoms,
      causes: causes,
      materials: materials,
      steps: steps,
      safety: safety,
      prevention: prevention,
      monitoringCriteria: monitoringCriteria,
      references: references,
      sourceStatus: sourceStatus ?? this.sourceStatus,
      contentVersion: contentVersion ?? this.contentVersion,
      lastVerifiedAt: lastVerifiedAt ?? this.lastVerifiedAt,
      reviewer: reviewer ?? this.reviewer,
      isMock: isMock,
      expertReviewStatus: expertReviewStatus ?? this.expertReviewStatus,
      expertReviewerRole: expertReviewerRole ?? this.expertReviewerRole,
      expertReviewedAt: expertReviewedAt ?? this.expertReviewedAt,
    );
  }
}

List<String> _stringList(Object? value) {
  if (value is List) return value.whereType<String>().toList(growable: false);
  if (value is String && value.trim().isNotEmpty) return [value.trim()];
  return const [];
}

List<String> _stringListOrSingle(Object? value) {
  if (value is String && value.trim().isNotEmpty) return [value.trim()];
  return _stringList(value);
}

GuideCategory _moduleGuideCategory(String? value, GuideCategory fallback) {
  switch (value?.toLowerCase().replaceAll('-', '_')) {
    case 'disease':
    case 'disease_management':
    case 'initial_disease_management':
    case 'initial_pest_management':
    case 'treatment':
      return GuideCategory.disease;
    case 'nutrition':
    case 'fertilization':
    case 'fertilisation':
      return GuideCategory.nutrition;
    case 'dailycare':
    case 'daily_care':
    case 'routine_care':
    case 'watering':
    case 'pruning':
    case 'soil_management':
      return GuideCategory.dailyCare;
    case 'growthrecovery':
    case 'growth_recovery':
    case 'growth_stage':
    case 'growth_stages':
      return GuideCategory.growthRecovery;
    case 'prevention':
    case 'prevention_and_monitoring':
      return GuideCategory.prevention;
    default:
      return fallback;
  }
}

/// Snapshot used when persisting guide freshness metadata.
class GuideMetadata {
  const GuideMetadata({
    this.contentVersion = '0.0.0',
    this.lastVerifiedAt = '',
    this.reviewer = '',
    this.sourceStatus = 'unverified',
    this.references = const [],
  });

  final String contentVersion;
  final String lastVerifiedAt;
  final String reviewer;
  final String sourceStatus;
  final List<GuideSource> references;

  factory GuideMetadata.fromJson(Map<String, dynamic> json) {
    final refs = <GuideSource>[];
    final raw = json['references'];
    if (raw is List) {
      for (final entry in raw) {
        refs.add(GuideSource.fromJson(entry));
      }
    }
    return GuideMetadata(
      contentVersion: json['content_version'] as String? ?? '0.0.0',
      lastVerifiedAt: json['last_verified_at'] as String? ?? '',
      reviewer: json['reviewer'] as String? ?? '',
      sourceStatus: json['source_status'] as String? ?? 'unverified',
      references: refs,
    );
  }

  Map<String, dynamic> toJson() => {
    'content_version': contentVersion,
    'last_verified_at': lastVerifiedAt,
    'reviewer': reviewer,
    'source_status': sourceStatus,
    'references': references.map((e) => e.toJson()).toList(),
  };
}

String dateOnly(DateTime value) => value.toIso8601String().split('T').first;
