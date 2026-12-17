import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../../core/errors/app_exception.dart';
import '../../core/security/safe_paths.dart';
import '../../core/storage/local_storage.dart';
import '../../data/models/enums.dart';
import '../../data/models/installed_module.dart';
import '../../data/models/plant_guide.dart';
import '../manifest/module_manifest.dart';
import 'disease_info.dart';

class ModuleKnowledgeBundle {
  const ModuleKnowledgeBundle({
    required this.manifest,
    required this.diseases,
    required this.guides,
    required this.flows,
    required this.sources,
  });

  final ModuleManifest manifest;
  final Map<String, DiseaseInfo> diseases;
  final List<PlantGuide> guides;
  final List<InteractiveFlow> flows;
  final List<GuideSource> sources;

  DiseaseInfo? diseaseForLabel(ModuleClassLabel label) =>
      diseases[label.id] ?? diseases[label.displayName.toLowerCase()];
}

/// Loads a module's knowledge base from its installation directory.
class ModuleKnowledgeLoader {
  ModuleKnowledgeLoader(this._storage);

  final LocalStorage _storage;

  static const Map<String, GuideCategory> _guideFiles = {
    'disease_treatments': GuideCategory.disease,
    'treatment_guides': GuideCategory.disease,
    'watering': GuideCategory.dailyCare,
    'fertilization': GuideCategory.nutrition,
    'pruning': GuideCategory.dailyCare,
    'soil_management': GuideCategory.dailyCare,
    'growth_stages': GuideCategory.growthRecovery,
    'prevention': GuideCategory.prevention,
    'prevention_guides': GuideCategory.prevention,
    'guides': GuideCategory.dailyCare,
  };

  Directory moduleDirectory(InstalledModule module) =>
      Directory(_storage.resolve(module.installPath).path);

  Future<ModuleKnowledgeBundle> load(InstalledModule module) async {
    final manifest = ModuleManifest.fromJson(_decode(module.manifestJson));
    final dir = moduleDirectory(module);
    if (!await dir.exists()) {
      throw AppException(
        AppErrorCodes.storage,
        'Direktori modul tidak ditemukan: ${module.installPath}',
      );
    }

    final diseases = <String, DiseaseInfo>{};
    final guides = <PlantGuide>[];
    final flows = <InteractiveFlow>[];
    final sources = <GuideSource>[];
    final sourceIndex = <String, GuideSource>{};

    final paths = manifest.knowledgeBasePaths;

    final sourcePath = paths['sources'];
    if (sourcePath != null) {
      final doc = await _readJson(dir, sourcePath);
      for (final item in doc.items) {
        final source = GuideSource.fromJson(item);
        sources.add(source);
        final id = source.id.isNotEmpty
            ? source.id
            : item['source_id'] as String? ?? item['id'] as String? ?? '';
        if (id.isNotEmpty) sourceIndex[id] = source;
      }
    }

    final diseasePath = paths['diseases'];
    if (diseasePath != null) {
      final doc = await _readJson(dir, diseasePath);
      for (final item in doc.items) {
        final disease = DiseaseInfo.fromJson(
          item,
          meta: doc.metadata,
          sourceIndex: sourceIndex,
        );
        if (disease.id.isNotEmpty) diseases[disease.id] = disease;
      }
    }

    for (final entry in _guideFiles.entries) {
      final relative = paths[entry.key];
      if (relative == null) continue;
      final doc = await _readJson(dir, relative);
      for (final item in doc.items) {
        final guide = PlantGuide.fromModuleJson(
          item,
          moduleId: manifest.moduleId,
          plantId: manifest.plantId,
          plantName: manifest.plantName,
          isMock: manifest.isMock,
          defaultCategory: entry.value,
          sharedMetadata: doc.metadata,
          sourceIndex: sourceIndex,
        );
        guides.add(guide);
      }
    }

    final flowPath = paths['interactive_flows'] ?? paths['assistant'];
    if (flowPath != null) {
      final doc = await _readJson(dir, flowPath);
      for (final item in doc.items) {
        final flow = InteractiveFlow.fromJson(
          item,
          outcomes: doc.metadata['outcomes'],
        );
        if (flow.isComplete()) flows.add(flow);
      }
    }

    return ModuleKnowledgeBundle(
      manifest: manifest,
      diseases: diseases,
      guides: guides,
      flows: flows,
      sources: sources,
    );
  }

  Future<ModuleKnowledgeDocument> _readJson(
    Directory dir,
    String relative,
  ) async {
    final file = _resolve(dir, relative);
    if (!await file.exists()) {
      throw AppException(
        AppErrorCodes.validation,
        'File knowledge tidak ditemukan: $relative',
      );
    }
    final text = await file.readAsString();
    return ModuleKnowledgeDocument.fromJsonString(text);
  }

  File _resolve(Directory dir, String relative) {
    return File(SafePaths.resolveWithin(dir.path, relative));
  }

  Map<String, dynamic> _decode(String json) {
    try {
      final decoded = jsonDecode(json);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {
      // fallthrough
    }
    throw AppException(
      AppErrorCodes.validation,
      'Manifest modul tersimpan rusak.',
    );
  }
}

/// Verifies that a module's declared files are readable (used by the module
/// manager's integrity check action).
Future<List<String>> missingModuleFiles(
  LocalStorage storage,
  InstalledModule module,
) async {
  final missing = <String>[];
  final dir = Directory(storage.resolve(module.installPath).path);
  if (!await dir.exists()) {
    return ['<direktori modul>'];
  }
  try {
    final manifest = ModuleManifest.fromJson(
      jsonDecode(module.manifestJson) as Map<String, dynamic>,
    );
    for (final entry in manifest.fileChecksums.keys) {
      final file = File(p.join(dir.path, p.joinAll(entry.split('/'))));
      if (!await file.exists()) missing.add(entry);
    }
  } catch (_) {
    missing.add('manifest.json');
  }
  return missing;
}
