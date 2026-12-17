import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../core/constants/app_constants.dart';
import '../../core/errors/app_exception.dart';
import '../../core/utils/semver.dart';

/// Publisher identity declared inside a manifest.
@immutable
class ModulePublisher {
  const ModulePublisher({
    required this.id,
    required this.name,
    required this.keyId,
  });

  final String id;
  final String name;
  final String keyId;

  factory ModulePublisher.fromJson(Map<String, dynamic> json) {
    return ModulePublisher(
      id: _requireString(json, 'id', 'publisher'),
      name: _requireString(json, 'name', 'publisher'),
      keyId: _requireString(json, 'key_id', 'publisher'),
    );
  }

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'key_id': keyId};
}

@immutable
class ModuleReference {
  const ModuleReference({
    required this.title,
    required this.organization,
    this.url = '',
    this.publicationDate = '',
    this.lastVerifiedAt = '',
    this.evidenceLevel = 'unverified',
  });

  final String title;
  final String organization;
  final String url;
  final String publicationDate;
  final String lastVerifiedAt;
  final String evidenceLevel;

  factory ModuleReference.fromJson(Map<String, dynamic> json) {
    return ModuleReference(
      title: _requireString(json, 'title', 'references[]'),
      organization: _requireString(json, 'organization', 'references[]'),
      url: json['url'] as String? ?? '',
      publicationDate: json['publication_date'] as String? ?? '',
      lastVerifiedAt: json['last_verified_at'] as String? ?? '',
      evidenceLevel: json['evidence_level'] as String? ?? 'unverified',
    );
  }
}

@immutable
class ModuleLicense {
  const ModuleLicense({required this.name, this.url = '', this.file});

  final String name;
  final String url;
  final String? file;

  factory ModuleLicense.fromJson(Map<String, dynamic> json) {
    return ModuleLicense(
      name: _requireString(json, 'name', 'license'),
      url: json['url'] as String? ?? '',
      file: json['file'] as String?,
    );
  }
}

@immutable
class ModuleInputSpec {
  const ModuleInputSpec({
    required this.width,
    required this.height,
    required this.channels,
    required this.colorOrder,
    required this.normalization,
    required this.mean,
    required this.std,
  });

  final int width;
  final int height;
  final int channels;
  final String colorOrder; // rgb | bgr
  final String normalization; // unit | imagenet | none
  final List<double> mean;
  final List<double> std;

  factory ModuleInputSpec.fromJson(Map<String, dynamic> json) {
    final mean = (json['mean'] as List<dynamic>? ?? const [0, 0, 0])
        .map((e) => (e as num).toDouble())
        .toList(growable: false);
    final std = (json['std'] as List<dynamic>? ?? const [1, 1, 1])
        .map((e) => (e as num).toDouble())
        .toList(growable: false);
    return ModuleInputSpec(
      width: _requireInt(json, 'width', 'model.input'),
      height: _requireInt(json, 'height', 'model.input'),
      channels: _requireInt(json, 'channels', 'model.input'),
      colorOrder: (json['color_order'] as String? ?? 'rgb').toLowerCase(),
      normalization: (json['normalization'] as String? ?? 'unit').toLowerCase(),
      mean: mean,
      std: std,
    );
  }
}

@immutable
class ModuleOutputSpec {
  const ModuleOutputSpec({required this.type, required this.classCount});

  final String type;
  final int classCount;

  factory ModuleOutputSpec.fromJson(Map<String, dynamic> json) {
    return ModuleOutputSpec(
      type: (json['type'] as String? ?? 'softmax').toLowerCase(),
      classCount: _requireInt(json, 'class_count', 'model.output'),
    );
  }
}

@immutable
class ModuleModelSpec {
  const ModuleModelSpec({
    required this.path,
    required this.format,
    required this.version,
    required this.input,
    required this.output,
  });

  final String path;
  final String format;
  final String version;
  final ModuleInputSpec input;
  final ModuleOutputSpec output;

  factory ModuleModelSpec.fromJson(Map<String, dynamic> json) {
    return ModuleModelSpec(
      path: _requireString(json, 'path', 'model'),
      format: _requireString(json, 'format', 'model').toLowerCase(),
      version: _requireString(json, 'version', 'model'),
      input: ModuleInputSpec.fromJson(_requireMap(json, 'input', 'model')),
      output: ModuleOutputSpec.fromJson(_requireMap(json, 'output', 'model')),
    );
  }
}

@immutable
class ModuleClassLabel {
  const ModuleClassLabel({
    required this.index,
    required this.id,
    required this.displayName,
    required this.isHealthy,
    this.description = '',
  });

  final int index;
  final String id;
  final String displayName;
  final bool isHealthy;
  final String description;

  factory ModuleClassLabel.fromJson(Map<String, dynamic> json) {
    return ModuleClassLabel(
      index: _requireInt(json, 'index', 'class_labels[]'),
      id: _requireString(json, 'id', 'class_labels[]'),
      displayName: _requireString(json, 'display_name', 'class_labels[]'),
      isHealthy: json['is_healthy'] as bool? ?? false,
      description: json['description'] as String? ?? '',
    );
  }
}

/// Validated module manifest. Construction throws [AppException] with code
/// `validation` when required fields are missing or malformed.
@immutable
class ModuleManifest {
  const ModuleManifest({
    required this.moduleId,
    required this.moduleName,
    required this.version,
    required this.moduleSchemaVersion,
    required this.minimumAppVersion,
    required this.plantId,
    required this.plantName,
    required this.publisher,
    required this.isMock,
    required this.license,
    required this.model,
    required this.classLabels,
    required this.diagnosisStatus,
    required this.supportedFeatures,
    required this.knowledgeBasePaths,
    required this.fileChecksums,
    required this.references,
    required this.rawJson,
    this.modelMetadata = const {},
  });

  final String moduleId;
  final String moduleName;
  final String version;
  final int moduleSchemaVersion;
  final String minimumAppVersion;
  final String plantId;
  final String plantName;
  final ModulePublisher publisher;
  final bool isMock;
  final ModuleLicense license;
  final ModuleModelSpec? model;
  final List<ModuleClassLabel> classLabels;
  final String diagnosisStatus;
  final List<String> supportedFeatures;
  final Map<String, String> knowledgeBasePaths;
  final Map<String, String> fileChecksums;
  final List<ModuleReference> references;
  final Map<String, dynamic> modelMetadata;
  final Map<String, dynamic> rawJson;

  factory ModuleManifest.fromJson(Map<String, dynamic> json) {
    final schemaVersion = _requireInt(
      json,
      'module_schema_version',
      'manifest',
    );
    if (schemaVersion != AppConstants.supportedModuleSchemaVersion) {
      throw AppException(
        AppErrorCodes.incompatible,
        'Skema modul $schemaVersion tidak didukung (didukung: '
        '${AppConstants.supportedModuleSchemaVersion}).',
      );
    }

    final features = (json['supported_features'] as List<dynamic>? ?? const [])
        .whereType<String>()
        .toList(growable: false);
    final declaresDiagnosis = features.contains('diagnosis');

    final modelJson = json['model'];
    final model = modelJson == null
        ? null
        : ModuleModelSpec.fromJson(_requireMap(json, 'model', 'manifest'));

    final labelsJson = json['class_labels'];
    if (labelsJson != null && labelsJson is! List) {
      throw AppException(
        AppErrorCodes.validation,
        'manifest: "class_labels" harus berupa array.',
      );
    }
    final labels = (labelsJson as List<dynamic>? ?? const [])
        .map((e) => ModuleClassLabel.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    if (declaresDiagnosis && model == null) {
      throw AppException(
        AppErrorCodes.validation,
        'Modul dengan fitur diagnosis harus menyediakan spesifikasi model.',
      );
    }
    if (declaresDiagnosis && labels.isEmpty) {
      throw AppException(
        AppErrorCodes.validation,
        'Modul dengan fitur diagnosis harus menyediakan class_labels.',
      );
    }
    if (model != null && labels.isEmpty) {
      throw AppException(
        AppErrorCodes.validation,
        'Manifest yang menyediakan model harus menyediakan class_labels.',
      );
    }

    final diagnosisStatus =
        (json['diagnosis_status'] as String? ??
                (declaresDiagnosis ? 'available' : 'model_unavailable'))
            .toLowerCase();
    if (diagnosisStatus != 'available' &&
        diagnosisStatus != 'model_unavailable') {
      throw AppException(
        AppErrorCodes.validation,
        'diagnosis_status harus "available" atau "model_unavailable".',
      );
    }
    if (declaresDiagnosis != (diagnosisStatus == 'available')) {
      throw AppException(
        AppErrorCodes.validation,
        'supported_features dan diagnosis_status tidak konsisten.',
      );
    }
    if (!declaresDiagnosis && model != null) {
      throw AppException(
        AppErrorCodes.validation,
        'Model yang belum digunakan tidak boleh disertakan pada modul knowledge-only.',
      );
    }

    // Validate contiguous indices starting at zero.
    for (var i = 0; i < labels.length; i++) {
      if (labels[i].index != i) {
        throw AppException(
          AppErrorCodes.validation,
          'class_labels harus berurutan mulai 0; ditemukan index '
          '${labels[i].index} pada posisi $i.',
        );
      }
    }
    final uniqueIds = labels.map((e) => e.id).toSet();
    if (uniqueIds.length != labels.length) {
      throw AppException(
        AppErrorCodes.validation,
        'class_labels memiliki id duplikat.',
      );
    }

    final filesJson = _requireMap(json, 'files', 'manifest');
    final checksums = <String, String>{};
    for (final entry in filesJson.entries) {
      if (entry.value is! String) {
        throw AppException(
          AppErrorCodes.validation,
          'files["${entry.key}"] harus berupa string SHA-256.',
        );
      }
      checksums[entry.key] = entry.value as String;
    }
    if (checksums.isEmpty) {
      throw AppException(
        AppErrorCodes.validation,
        'manifest "files" tidak boleh kosong.',
      );
    }

    final kbJson = json['knowledge_base'];
    final kb = <String, String>{};
    if (kbJson != null) {
      if (kbJson is! Map<String, dynamic>) {
        throw AppException(
          AppErrorCodes.validation,
          'knowledge_base harus berupa objek.',
        );
      }
      for (final entry in kbJson.entries) {
        if (entry.value is! String) {
          throw AppException(
            AppErrorCodes.validation,
            'knowledge_base["${entry.key}"] harus berupa path string.',
          );
        }
        kb[entry.key] = entry.value as String;
      }
    }

    final referencesJson = json['references'];
    final references = <ModuleReference>[];
    if (referencesJson != null) {
      if (referencesJson is! List) {
        throw AppException(
          AppErrorCodes.validation,
          'references harus berupa array.',
        );
      }
      for (final entry in referencesJson) {
        references.add(ModuleReference.fromJson(entry as Map<String, dynamic>));
      }
    }

    if (!declaresDiagnosis && kb.isEmpty) {
      throw AppException(
        AppErrorCodes.validation,
        'Modul tanpa diagnosis harus menyediakan setidaknya satu knowledge_base.',
      );
    }

    return ModuleManifest(
      moduleId: _requireString(json, 'module_id', 'manifest'),
      moduleName: _requireString(json, 'module_name', 'manifest'),
      version: _requireString(json, 'version', 'manifest'),
      moduleSchemaVersion: schemaVersion,
      minimumAppVersion: _requireString(
        json,
        'minimum_app_version',
        'manifest',
      ),
      plantId: _requireString(json, 'plant_id', 'manifest'),
      plantName: _requireString(json, 'plant_name', 'manifest'),
      publisher: ModulePublisher.fromJson(
        _requireMap(json, 'publisher', 'manifest'),
      ),
      isMock: json['is_mock'] as bool? ?? false,
      license: ModuleLicense.fromJson(_requireMap(json, 'license', 'manifest')),
      model: model,
      classLabels: labels,
      diagnosisStatus: diagnosisStatus,
      supportedFeatures: features,
      knowledgeBasePaths: kb,
      fileChecksums: checksums,
      references: references,
      modelMetadata:
          json['model_metadata'] as Map<String, dynamic>? ?? const {},
      rawJson: json,
    );
  }

  /// Parses raw manifest bytes. Invalid UTF-8/JSON becomes a validation error.
  factory ModuleManifest.fromBytes(List<int> bytes) {
    try {
      final decoded = jsonDecode(utf8.decode(bytes));
      if (decoded is! Map<String, dynamic>) {
        throw AppException(
          AppErrorCodes.validation,
          'manifest.json harus berupa objek JSON.',
        );
      }
      return ModuleManifest.fromJson(decoded);
    } on AppException {
      rethrow;
    } on FormatException catch (error) {
      throw AppException(
        AppErrorCodes.validation,
        'manifest.json bukan JSON valid.',
        details: error.message,
      );
    }
  }

  int get classCount => classLabels.length;

  bool get supportsDiagnosis =>
      supportedFeatures.contains('diagnosis') &&
      diagnosisStatus == 'available' &&
      model != null &&
      classLabels.isNotEmpty;

  ModuleClassLabel? labelByIndex(int index) {
    if (index < 0 || index >= classLabels.length) return null;
    return classLabels[index];
  }

  ModuleClassLabel? labelById(String id) {
    for (final label in classLabels) {
      if (label.id == id) return label;
    }
    return null;
  }

  /// Returns null when compatible, otherwise a human-readable reason.
  String? incompatibilityReason(String appVersion) {
    if (!SemanticVersion.isValid(minimumAppVersion)) {
      return 'minimum_app_version tidak valid: $minimumAppVersion';
    }
    if (SemanticVersion.compare(appVersion, minimumAppVersion) < 0) {
      return 'Butuh aplikasi versi $minimumAppVersion atau lebih baru '
          '(aplikasi saat ini $appVersion).';
    }
    final modelSpec = model;
    if (modelSpec != null &&
        modelSpec.output.classCount != classLabels.length) {
      return 'class_count (${modelSpec.output.classCount}) tidak sama dengan '
          'jumlah class_labels (${classLabels.length}).';
    }
    return null;
  }

  String get manifestJsonPretty =>
      const JsonEncoder.withIndent('  ').convert(rawJson);
}

// ---------------------------------------------------------------------------
// Strict JSON helpers
// ---------------------------------------------------------------------------

String _requireString(Map<String, dynamic> json, String key, String scope) {
  final value = json[key];
  if (value is! String || value.trim().isEmpty) {
    throw AppException(
      AppErrorCodes.validation,
      '$scope: "$key" wajib berupa string tidak kosong.',
    );
  }
  return value;
}

int _requireInt(Map<String, dynamic> json, String key, String scope) {
  final value = json[key];
  if (value is! int) {
    throw AppException(
      AppErrorCodes.validation,
      '$scope: "$key" wajib berupa integer.',
    );
  }
  return value;
}

Map<String, dynamic> _requireMap(
  Map<String, dynamic> json,
  String key,
  String scope,
) {
  final value = json[key];
  if (value is! Map<String, dynamic>) {
    throw AppException(
      AppErrorCodes.validation,
      '$scope: "$key" wajib berupa objek.',
    );
  }
  return value;
}
