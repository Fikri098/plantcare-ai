import 'dart:convert';

import '../../core/errors/app_exception.dart';
import '../manifest/module_manifest.dart';
import '../../data/models/plant_guide.dart';

class DiseaseInfo {
  const DiseaseInfo({
    required this.id,
    required this.displayName,
    required this.description,
    required this.symptoms,
    required this.causes,
    required this.immediateActions,
    required this.prevention,
    required this.safety,
    required this.guideIds,
    required this.references,
    required this.sourceStatus,
    required this.contentVersion,
    required this.lastVerifiedAt,
  });

  final String id;
  final String displayName;
  final String description;
  final List<String> symptoms;
  final List<String> causes;
  final List<String> immediateActions;
  final List<String> prevention;
  final List<String> safety;
  final List<String> guideIds;
  final List<GuideSource> references;
  final String sourceStatus;
  final String contentVersion;
  final String lastVerifiedAt;

  bool get isVerified =>
      sourceStatus == 'verified' || sourceStatus == 'expert_reviewed';

  factory DiseaseInfo.fromJson(
    Map<String, dynamic> json, {
    Map<String, dynamic>? meta,
    Map<String, GuideSource>? sourceIndex,
  }) {
    final m = meta ?? const <String, dynamic>{};
    final refs = _resolveSources(
      json['references'] ?? json['source_ids'],
      sourceIndex ?? const {},
    );
    return DiseaseInfo(
      id: json['id'] as String? ?? json['class_id'] as String? ?? '',
      displayName:
          json['display_name'] as String? ??
          json['name'] as String? ??
          json['id'] as String? ??
          json['class_id'] as String? ??
          'Tidak diketahui',
      description: json['description'] as String? ?? '',
      symptoms: _list(json['symptoms'] ?? json['visible_symptoms']),
      causes: _list(json['causes'] ?? json['probable_causes']),
      immediateActions: _list(
        json['immediate_actions'] ?? json['initial_actions'] ?? json['actions'],
      ),
      prevention: _list(json['prevention'] ?? json['prevention_measures']),
      safety: _list(json['safety']),
      guideIds: _list(json['guide_ids'] ?? json['recommended_guide_ids']),
      references: refs,
      sourceStatus:
          json['source_status'] as String? ??
          json['verification_status'] as String? ??
          m['source_status'] as String? ??
          'unverified',
      contentVersion:
          json['content_version'] as String? ??
          m['content_version'] as String? ??
          '0.0.0',
      lastVerifiedAt:
          json['last_verified_at'] as String? ??
          json['verified_at'] as String? ??
          m['last_verified_at'] as String? ??
          '',
    );
  }

  static List<String> _list(Object? value) => value is List
      ? value.whereType<String>().toList(growable: false)
      : const [];
}

List<GuideSource> _resolveSources(
  Object? raw,
  Map<String, GuideSource> sourceIndex,
) {
  if (raw is! List) return const [];
  final refs = <GuideSource>[];
  for (final entry in raw) {
    if (entry is String && sourceIndex.containsKey(entry)) {
      refs.add(sourceIndex[entry]!);
    } else {
      refs.add(GuideSource.fromJson(entry));
    }
  }
  return refs;
}

/// Offline decision-tree flow for the interactive assistant. No network or
/// generative model is required to evaluate it.
class InteractiveFlow {
  const InteractiveFlow({
    required this.id,
    required this.title,
    required this.description,
    required this.startNodeId,
    required this.nodes,
  });

  final String id;
  final String title;
  final String description;
  final String startNodeId;
  final Map<String, InteractiveNode> nodes;

  bool isComplete() {
    if (nodes.isEmpty || !nodes.containsKey(startNodeId)) return false;
    for (final node in nodes.values) {
      if (!node.isTerminal && node.options.isEmpty) return false;
      for (final option in node.options) {
        final nextNodeId = option.nextNodeId;
        if (nextNodeId == null || !nodes.containsKey(nextNodeId)) return false;
      }
    }
    return true;
  }

  factory InteractiveFlow.fromJson(
    Map<String, dynamic> json, {
    String? fallbackId,
    Object? outcomes,
  }) {
    final nodesRaw = json['nodes'];
    final nodes = <String, InteractiveNode>{};
    if (nodesRaw is List) {
      for (final entry in nodesRaw) {
        if (entry is Map<String, dynamic>) {
          final node = InteractiveNode.fromJson(entry);
          if (node.id.isNotEmpty) nodes[node.id] = node;
        } else if (entry is Map) {
          final map = entry.cast<String, dynamic>();
          final node = InteractiveNode.fromJson(map);
          if (node.id.isNotEmpty) nodes[node.id] = node;
        }
      }
    } else if (nodesRaw is Map) {
      for (final entry in nodesRaw.entries) {
        if (entry.value is Map) {
          final map = (entry.value as Map).cast<String, dynamic>();
          map['id'] = map['id'] ?? entry.key;
          final node = InteractiveNode.fromJson(map);
          nodes[node.id] = node;
        }
      }
    }
    final rawOutcomes = json['outcomes'] ?? outcomes;
    if (rawOutcomes is Map) {
      for (final entry in rawOutcomes.entries) {
        if (entry.value is Map) {
          final outcome = (entry.value as Map).cast<String, dynamic>();
          final outcomeId = outcome['id'] as String? ?? entry.key.toString();
          nodes[outcomeId] = InteractiveNode.fromJson({
            ...outcome,
            'id': outcomeId,
            'type': 'result',
            'result_title': outcome['result_title'] ?? outcome['title'],
            'result_body':
                outcome['result_body'] ??
                outcome['next_action_note'] ??
                outcome['body'],
            'guide_ids':
                outcome['guide_ids'] ?? outcome['recommended_guide_ids'],
          });
        }
      }
    } else if (rawOutcomes is List) {
      for (final entry in rawOutcomes) {
        if (entry is Map) {
          final outcome = entry.cast<String, dynamic>();
          final outcomeId =
              outcome['id'] as String? ??
              outcome['outcome_id'] as String? ??
              '';
          if (outcomeId.isEmpty) continue;
          nodes[outcomeId] = InteractiveNode.fromJson({
            ...outcome,
            'id': outcomeId,
            'type': 'result',
            'result_title': outcome['result_title'] ?? outcome['title'],
            'result_body':
                outcome['result_body'] ??
                outcome['next_action_note'] ??
                outcome['body'],
            'guide_ids':
                outcome['guide_ids'] ?? outcome['recommended_guide_ids'],
          });
        }
      }
    }
    return InteractiveFlow(
      id:
          json['id'] as String? ??
          json['flow_id'] as String? ??
          fallbackId ??
          'flow',
      title: json['title'] as String? ?? 'Panduan Interaktif',
      description: json['description'] as String? ?? '',
      startNodeId:
          json['start_node_id'] as String? ??
          json['start'] as String? ??
          (nodes.isNotEmpty ? nodes.keys.first : ''),
      nodes: nodes,
    );
  }
}

class InteractiveNode {
  const InteractiveNode({
    required this.id,
    required this.question,
    required this.options,
    this.resultTitle,
    this.resultBody,
    this.suspectedClassId,
    this.guideIds = const [],
    this.safety = const [],
    this.isTerminal = false,
  });

  final String id;
  final String question;
  final List<InteractiveOption> options;
  final String? resultTitle;
  final String? resultBody;
  final String? suspectedClassId;
  final List<String> guideIds;
  final List<String> safety;
  final bool isTerminal;

  factory InteractiveNode.fromJson(Map<String, dynamic> json) {
    final options = <InteractiveOption>[];
    final raw = json['options'] ?? json['choices'];
    if (raw is List) {
      for (final entry in raw) {
        if (entry is Map) {
          options.add(
            InteractiveOption.fromJson(entry.cast<String, dynamic>()),
          );
        }
      }
    }
    final type = json['type'] as String?;
    final hasResult =
        json['result_title'] != null ||
        json['result_body'] != null ||
        json['next_action_note'] != null ||
        json['title'] != null ||
        json['body'] != null ||
        json['actions'] != null;
    final resultTitle =
        json['result_title'] as String? ??
        json['outcome_title'] as String? ??
        json['title'] as String?;
    final resultBody =
        json['result_body'] as String? ??
        json['next_action_note'] as String? ??
        json['body'] as String? ??
        (json['actions'] is List
            ? (json['actions'] as List).whereType<String>().join('\n')
            : null);
    return InteractiveNode(
      id: json['id'] as String? ?? json['node_id'] as String? ?? '',
      question: json['question'] as String? ?? json['text'] as String? ?? '',
      options: options,
      resultTitle: resultTitle,
      resultBody: resultBody,
      suspectedClassId:
          json['suspected_class_id'] as String? ?? json['class_id'] as String?,
      guideIds: _list(json['guide_ids'] ?? json['related_guide_ids']),
      safety: _list(json['safety']),
      isTerminal: type == 'result' || hasResult || options.isEmpty,
    );
  }

  InteractiveOption? optionById(String optionId) {
    for (final option in options) {
      if (option.id == optionId) return option;
    }
    return null;
  }

  static List<String> _list(Object? value) => value is List
      ? value.whereType<String>().toList(growable: false)
      : const [];
}

class InteractiveOption {
  const InteractiveOption({
    required this.id,
    required this.label,
    this.nextNodeId,
    this.tags = const [],
  });

  final String id;
  final String label;
  final String? nextNodeId;
  final List<String> tags;

  factory InteractiveOption.fromJson(Map<String, dynamic> json) =>
      InteractiveOption(
        id:
            json['id'] as String? ??
            json['option_id'] as String? ??
            json['value'] as String? ??
            '',
        label: json['label'] as String? ?? json['text'] as String? ?? '',
        nextNodeId:
            json['next'] as String? ??
            json['next_node_id'] as String? ??
            json['outcome_id'] as String?,
        tags: json['tags'] is List
            ? (json['tags'] as List).whereType<String>().toList(growable: false)
            : const [],
      );
}

/// Reads a knowledge JSON file that may be either a bare array or an object
/// with a named list plus shared metadata.
class ModuleKnowledgeDocument {
  const ModuleKnowledgeDocument({required this.items, required this.metadata});

  final List<Map<String, dynamic>> items;
  final Map<String, dynamic> metadata;

  factory ModuleKnowledgeDocument.fromJsonString(String source) {
    try {
      final decoded = jsonDecode(source);
      if (decoded is List) {
        return ModuleKnowledgeDocument(
          items: decoded
              .whereType<Map>()
              .map((e) => e.cast<String, dynamic>())
              .toList(growable: false),
          metadata: const {},
        );
      }
      if (decoded is Map<String, dynamic>) {
        const preferredKeys = [
          'items',
          'classes',
          'diseases',
          'guides',
          'treatment_guides',
          'prevention_guides',
          'interactive_flows',
          'flows',
          'outcomes',
          'sources',
          'varieties',
        ];
        final listKey = preferredKeys.firstWhere(
          (key) => decoded[key] is List,
          orElse: () => decoded.keys.firstWhere(
            (key) => decoded[key] is List,
            orElse: () => 'guides',
          ),
        );
        final raw = decoded[listKey];
        final items = raw is List
            ? raw
                  .whereType<Map>()
                  .map((e) => e.cast<String, dynamic>())
                  .toList(growable: false)
            : <Map<String, dynamic>>[];
        final nestedMetadata = decoded['metadata'];
        final metadata = nestedMetadata is Map
            ? <String, dynamic>{
                ...decoded,
                ...nestedMetadata.cast<String, dynamic>(),
              }
            : decoded;
        return ModuleKnowledgeDocument(items: items, metadata: metadata);
      }
      throw AppException(
        AppErrorCodes.validation,
        'Dokumen knowledge bukan objek/array JSON.',
      );
    } on AppException {
      rethrow;
    } on FormatException {
      throw AppException(
        AppErrorCodes.validation,
        'Dokumen knowledge bukan JSON valid.',
      );
    }
  }
}

/// Resolves a class label to disease knowledge, falling back to the manifest
/// label when the knowledge base has no entry.
DiseaseInfo? findDiseaseForLabel(
  ModuleManifest manifest,
  Map<String, DiseaseInfo> diseases,
  ModuleClassLabel label,
) {
  return diseases[label.id];
}
