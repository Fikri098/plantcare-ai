import 'dart:convert';

import '../../core/constants/app_constants.dart';
import '../../core/errors/app_exception.dart';
import '../../core/utils/semver.dart';

/// One downloadable module advertised by the catalog.
class ModuleCatalogEntry {
  const ModuleCatalogEntry({
    required this.moduleId,
    required this.moduleName,
    required this.plantId,
    required this.plantName,
    required this.description,
    required this.version,
    required this.sizeBytes,
    required this.classCount,
    required this.features,
    required this.downloadUrl,
    required this.publisherName,
    required this.minimumAppVersion,
    required this.isMock,
    required this.moduleSchemaVersion,
    this.checksumSha256,
    this.iconUrl,
    this.references = const [],
  });

  final String moduleId;
  final String moduleName;
  final String plantId;
  final String plantName;
  final String description;
  final String version;
  final int sizeBytes;
  final int classCount;
  final List<String> features;
  final String downloadUrl;
  final String publisherName;
  final String minimumAppVersion;
  final bool isMock;
  final int moduleSchemaVersion;
  final String? checksumSha256;
  final String? iconUrl;
  final List<String> references;

  factory ModuleCatalogEntry.fromJson(Map<String, dynamic> json) {
    String str(String key, {String fallback = ''}) {
      final value = json[key];
      return value is String ? value : fallback;
    }

    final moduleId = str('module_id');
    final downloadUrl = str('download_url');
    if (moduleId.isEmpty) {
      throw AppException(
        AppErrorCodes.validation,
        'Entri katalog tanpa module_id.',
      );
    }
    if (downloadUrl.isEmpty) {
      throw AppException(
        AppErrorCodes.validation,
        'Modul $moduleId tanpa download_url.',
      );
    }
    return ModuleCatalogEntry(
      moduleId: moduleId,
      moduleName: str('module_name', fallback: moduleId),
      plantId: str('plant_id', fallback: moduleId),
      plantName: str(
        'plant_name',
        fallback: str('module_name', fallback: moduleId),
      ),
      description: str('description'),
      version: str('version', fallback: '0.0.0'),
      sizeBytes: (json['size_bytes'] as num?)?.toInt() ?? 0,
      classCount: (json['class_count'] as num?)?.toInt() ?? 0,
      features: (json['features'] as List<dynamic>? ?? const [])
          .whereType<String>()
          .toList(),
      downloadUrl: downloadUrl,
      publisherName: str('publisher_name', fallback: 'Tidak disebutkan'),
      minimumAppVersion: str('minimum_app_version', fallback: '0.0.0'),
      isMock: json['is_mock'] as bool? ?? false,
      moduleSchemaVersion:
          (json['module_schema_version'] as num?)?.toInt() ?? 1,
      checksumSha256: json['sha256'] as String?,
      iconUrl: json['icon_url'] as String?,
      references: (json['references'] as List<dynamic>? ?? const [])
          .whereType<String>()
          .toList(),
    );
  }

  bool get isBundledAsset => downloadUrl.startsWith('asset:');

  String? incompatibilityReason(String appVersion) {
    if (moduleSchemaVersion != AppConstants.supportedModuleSchemaVersion) {
      return 'Skema modul $moduleSchemaVersion tidak didukung aplikasi ini.';
    }
    if (!SemanticVersion.isValid(minimumAppVersion)) {
      return 'minimum_app_version tidak valid.';
    }
    if (SemanticVersion.compare(appVersion, minimumAppVersion) < 0) {
      return 'Butuh aplikasi $minimumAppVersion atau lebih baru.';
    }
    return null;
  }

  /// Built-in technical fixture. Clearly labelled as a mock/development module.
  static const ModuleCatalogEntry sample = ModuleCatalogEntry(
    moduleId: 'dev.sample.tomato',
    moduleName: 'Tomat Contoh (MOCK)',
    plantId: 'tomato',
    plantName: 'Tomat',
    description:
        'Modul contoh teknis untuk menguji alur unduh, validasi checksum, '
        'tanda tangan, instalasi, diagnosis MOCK, panduan, dan PDF. '
        'Tidak berisi model AI produksi.',
    version: '0.1.0',
    sizeBytes: 0,
    classCount: 3,
    features: ['diagnosis', 'guides', 'assistant'],
    downloadUrl:
        'asset:assets/sample_modules/plantcare-sample-tomato-v0.1.0.zip',
    publisherName: 'PlantCare Dev (contoh)',
    minimumAppVersion: '1.0.0',
    isMock: true,
    moduleSchemaVersion: 1,
    references: ['Modul contoh internal, bukan sumber agronomi.'],
  );
}

/// A local authoring draft. Drafts are visible in the store but are not
/// downloadable or installable catalog entries.
class PlantModuleDraft {
  const PlantModuleDraft({
    required this.plantId,
    required this.moduleId,
    required this.displayName,
    required this.scientificName,
    required this.candidateCount,
    required this.modelStatus,
    required this.datasetStatus,
    required this.candidateStatus,
  });

  final String plantId;
  final String moduleId;
  final String displayName;
  final String scientificName;
  final int candidateCount;
  final String modelStatus;
  final String datasetStatus;
  final String candidateStatus;

  factory PlantModuleDraft.fromJson(
    Map<String, dynamic> json, {
    required String modelStatus,
    required String datasetStatus,
    required String diagnosisStatus,
    required List<String> features,
    required String candidateStatus,
  }) {
    final plantId = json['plant_id'];
    final moduleId = json['module_id'];
    final displayName = json['display_name'];
    final conditions = json['candidate_conditions'];
    if (plantId is! String ||
        plantId.isEmpty ||
        moduleId is! String ||
        moduleId.isEmpty ||
        displayName is! String ||
        displayName.isEmpty ||
        conditions is! List ||
        conditions.isEmpty) {
      throw AppException(
        AppErrorCodes.validation,
        'Profil draf modul tanaman tidak lengkap.',
      );
    }
    if (modelStatus != 'model_unavailable' ||
        datasetStatus != 'not_available' ||
        diagnosisStatus != 'model_unavailable' ||
        candidateStatus != 'candidate_unverified' ||
        features.contains('diagnosis')) {
      throw AppException(
        AppErrorCodes.validation,
        'Draf $plantId tidak boleh mengaktifkan diagnosis sebelum model dan dataset tersedia.',
      );
    }
    for (final condition in conditions) {
      if (condition is! Map<String, dynamic> ||
          condition['id'] is! String ||
          (condition['status'] ?? candidateStatus) != 'candidate_unverified') {
        throw AppException(
          AppErrorCodes.validation,
          'Kandidat kondisi pada draf $plantId harus tetap ditandai belum terverifikasi.',
        );
      }
    }
    return PlantModuleDraft(
      plantId: plantId,
      moduleId: moduleId,
      displayName: displayName,
      scientificName: json['scientific_name'] as String? ?? '',
      candidateCount: conditions.length,
      modelStatus: modelStatus,
      datasetStatus: datasetStatus,
      candidateStatus: candidateStatus,
    );
  }
}

class PlantModuleDraftCatalog {
  const PlantModuleDraftCatalog(this.entries);

  final List<PlantModuleDraft> entries;

  factory PlantModuleDraftCatalog.fromJsonString(String source) {
    try {
      final decoded = jsonDecode(source);
      if (decoded is! Map<String, dynamic> || decoded['plants'] is! List) {
        throw AppException(
          AppErrorCodes.validation,
          'Katalog draf harus memuat array plants.',
        );
      }
      final modelStatus = decoded['model_status'] as String? ?? '';
      final datasetStatus = decoded['dataset_status'] as String? ?? '';
      final diagnosisStatus = decoded['diagnosis_status'] as String? ?? '';
      final candidateStatus = decoded['candidate_status'] as String? ?? '';
      final rawFeatures = decoded['supported_features'];
      final features = rawFeatures is List
          ? rawFeatures.whereType<String>().toList(growable: false)
          : const <String>[];
      final entries = <PlantModuleDraft>[];
      final plantIds = <String>{};
      for (final value in decoded['plants'] as List) {
        if (value is! Map<String, dynamic>) {
          throw AppException(
            AppErrorCodes.validation,
            'Setiap profil draf harus berupa objek.',
          );
        }
        final entry = PlantModuleDraft.fromJson(
          value,
          modelStatus: modelStatus,
          datasetStatus: datasetStatus,
          diagnosisStatus: diagnosisStatus,
          features: features,
          candidateStatus: candidateStatus,
        );
        if (!plantIds.add(entry.plantId)) {
          throw AppException(
            AppErrorCodes.validation,
            'plant_id draf duplikat: ${entry.plantId}.',
          );
        }
        entries.add(entry);
      }
      return PlantModuleDraftCatalog(entries);
    } on AppException {
      rethrow;
    } on FormatException catch (error) {
      throw AppException(
        AppErrorCodes.validation,
        'Katalog draf bukan JSON valid.',
        details: error.message,
      );
    }
  }
}

class CatalogLoadResult {
  const CatalogLoadResult({
    required this.entries,
    required this.fromCache,
    required this.hasEverLoaded,
    this.lastSyncedAt,
    this.message,
  });

  final List<ModuleCatalogEntry> entries;
  final bool fromCache;
  final bool hasEverLoaded;
  final DateTime? lastSyncedAt;
  final String? message;

  static const CatalogLoadResult empty = CatalogLoadResult(
    entries: [],
    fromCache: true,
    hasEverLoaded: false,
  );
}

/// Parses and validates a catalog document.
class CatalogDocument {
  const CatalogDocument({required this.entries, required this.generatedAt});

  final List<ModuleCatalogEntry> entries;
  final DateTime? generatedAt;

  factory CatalogDocument.fromJsonString(String source) {
    try {
      final decoded = jsonDecode(source);
      if (decoded is! Map<String, dynamic>) {
        throw AppException(
          AppErrorCodes.validation,
          'Katalog harus berupa objek JSON.',
        );
      }
      final modules = decoded['modules'];
      if (modules is! List) {
        throw AppException(
          AppErrorCodes.validation,
          'Katalog tanpa array "modules".',
        );
      }
      final entries = <ModuleCatalogEntry>[];
      for (final entry in modules) {
        if (entry is Map<String, dynamic>) {
          try {
            entries.add(ModuleCatalogEntry.fromJson(entry));
          } on AppException {
            // Skip malformed entries so one bad module does not hide the rest.
          }
        }
      }
      return CatalogDocument(
        entries: entries,
        generatedAt: DateTime.tryParse(
          decoded['generated_at'] as String? ?? '',
        ),
      );
    } on AppException {
      rethrow;
    } on FormatException {
      throw AppException(AppErrorCodes.validation, 'Katalog bukan JSON valid.');
    }
  }
}
