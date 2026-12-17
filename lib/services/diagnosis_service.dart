// ignore_for_file: prefer_initializing_formals
import 'dart:convert';
import 'dart:typed_data';

import 'package:uuid/uuid.dart';

import '../ai/inference/inference_engine_selector.dart';
import '../ai/postprocessing/confidence_policy.dart';
import '../ai/quality/image_quality_analyzer.dart';
import '../core/constants/app_constants.dart';
import '../core/errors/app_exception.dart';
import '../core/logging/app_logger.dart';
import '../core/storage/local_storage.dart';
import '../data/models/diagnosis_image.dart';
import '../data/models/diagnosis_record.dart';
import '../data/models/enums.dart';
import '../data/models/installed_module.dart';
import '../data/repositories/diagnosis_repository.dart';
import '../modules/knowledge/module_knowledge_loader.dart';
import '../modules/manifest/module_manifest.dart';

class DiagnosisRequest {
  const DiagnosisRequest({
    required this.module,
    required this.imageBytes,
    this.plantRecordId,
    this.notes,
    this.imageExtension = 'jpg',
  });

  final InstalledModule module;
  final Uint8List imageBytes;
  final String? plantRecordId;
  final String? notes;
  final String imageExtension;
}

class DiagnosisOutcome {
  const DiagnosisOutcome({
    required this.record,
    required this.quality,
    required this.topK,
  });

  final DiagnosisRecord record;
  final ImageQualityReport quality;
  final List<DiagnosisAlternative> topK;
}

class DiagnosisService {
  DiagnosisService({
    required LocalStorage storage,
    required DiagnosisRepository diagnosisRepository,
    required ModuleKnowledgeLoader knowledgeLoader,
    ImageQualityAnalyzer? qualityAnalyzer,
    InferenceEngineSelector? engineSelector,
    ConfidencePolicy? confidencePolicy,
  }) : _storage = storage,
       _diagnosisRepository = diagnosisRepository,
       _knowledgeLoader = knowledgeLoader,
       _qualityAnalyzer = qualityAnalyzer ?? const ImageQualityAnalyzer(),
       _engineSelector = engineSelector ?? const InferenceEngineSelector(),
       _confidencePolicy = confidencePolicy ?? const ConfidencePolicy();

  final LocalStorage _storage;
  final DiagnosisRepository _diagnosisRepository;
  final ModuleKnowledgeLoader _knowledgeLoader;
  final ImageQualityAnalyzer _qualityAnalyzer;
  final InferenceEngineSelector _engineSelector;
  final ConfidencePolicy _confidencePolicy;
  static const Uuid _uuid = Uuid();

  Future<DiagnosisOutcome> diagnose(DiagnosisRequest request) async {
    final module = request.module;
    final manifest = ModuleManifest.fromJson(
      _decodeManifest(module.manifestJson),
    );
    if (!manifest.supportsDiagnosis) {
      throw AppException(
        AppErrorCodes.unsupported,
        'Modul ${module.moduleName} tidak mendukung diagnosis foto.',
      );
    }
    final model = manifest.model;
    if (model == null) {
      throw AppException(
        AppErrorCodes.unsupported,
        AppConstants.noProductionModel,
      );
    }

    final quality = _qualityAnalyzer.analyzeBytes(request.imageBytes);
    if (!quality.isAcceptable) {
      throw AppException(
        AppErrorCodes.validation,
        quality.issues.first,
        details: quality.issues.join(' | '),
      );
    }

    final engine = _engineSelector.select(manifest);
    final output = await engine.run(
      imageBytes: request.imageBytes,
      manifest: manifest,
    );
    final assessment = _confidencePolicy.assess(
      output.topConfidence,
      isMock: output.isMock,
    );

    final bundle = await _knowledgeLoader.load(module);
    final topLabel = manifest.labelByIndex(output.topIndex);
    if (topLabel == null) {
      throw AppException(
        AppErrorCodes.validation,
        'Output model tidak cocok dengan label modul.',
      );
    }
    final disease = bundle.diseaseForLabel(topLabel);

    final status = _statusFor(
      isMock: output.isMock,
      confidence: output.topConfidence,
      isConfident: assessment.isConfident,
      isHealthy: topLabel.isHealthy,
    );

    final now = DateTime.now();
    final id = _uuid.v4();
    final reportNumber = _reportNumber(now);
    final imageRelativePath = await _storage.saveImage(
      request.imageBytes,
      extension: request.imageExtension,
    );

    final alternatives = output.topK
        .map(
          (c) => DiagnosisAlternative(
            label: c.labelId,
            displayLabel: c.displayName,
            confidence: c.confidence,
          ),
        )
        .toList(growable: false);

    final limitations = <String>[
      AppConstants.diagnosisDisclaimer,
      AppConstants.confidenceDisclaimer,
      if (output.isMock) AppConstants.mockBanner,
      ...output.notes,
      if (quality.warnings.isNotEmpty)
        'Peringatan kualitas foto: ${quality.warnings.join("; ")}',
      if (request.notes != null && request.notes!.trim().isNotEmpty)
        'Catatan pengguna: ${request.notes!.trim()}',
    ].join('\n');

    final record = DiagnosisRecord(
      id: id,
      reportNumber: reportNumber,
      plantRecordId: request.plantRecordId,
      moduleId: module.moduleId,
      moduleName: module.moduleName,
      moduleVersion: module.version,
      modelVersion: model.version,
      plantType: module.plantName,
      timestamp: now,
      imagePath: imageRelativePath,
      predictedLabel: topLabel.id,
      displayLabel: topLabel.displayName,
      confidence: output.topConfidence,
      status: status,
      isMock: output.isMock,
      explanation: _buildExplanation(
        topLabel: topLabel.displayName,
        assessment: assessment,
        isMock: output.isMock,
        diseaseDescription: disease?.description,
        userNotes: request.notes,
      ),
      symptoms: disease?.symptoms ?? const [],
      causes: disease?.causes ?? const [],
      recommendations:
          disease?.immediateActions ??
          (topLabel.isHealthy
              ? const ['Lanjutkan perawatan rutin dan pantau kondisi tanaman.']
              : const [
                  'Ambil foto lebih jelas dan bandingkan dengan panduan modul.',
                ]),
      prevention: disease?.prevention ?? const [],
      safety: disease?.safety.isNotEmpty == true
          ? disease!.safety
          : const [
              'Gunakan hasil sebagai bantuan awal, bukan kepastian.',
              'Konsultasikan tenaga ahli pertanian untuk kepastian sebelum tindakan kimia.',
            ],
      alternatives: alternatives,
      guideIds: _relatedGuideIds(
        bundleGuides: bundle.guides.map((g) => g.guideId).toList(),
        disease: disease,
      ),
      limitations: limitations,
      engineId: output.engine,
    );

    final image = DiagnosisImage(
      id: _uuid.v4(),
      diagnosisId: id,
      filePath: imageRelativePath,
      kind: 'original',
      createdAt: now,
    );

    await _diagnosisRepository.save(record, images: [image]);
    AppLogger.info(
      'Diagnosis disimpan: ${record.id} ${record.displayLabel} ${(record.confidence * 100).toStringAsFixed(1)}%',
    );

    return DiagnosisOutcome(
      record: record,
      quality: quality,
      topK: alternatives,
    );
  }

  DiagnosisStatus _statusFor({
    required bool isMock,
    required double confidence,
    required bool isConfident,
    required bool isHealthy,
  }) {
    if (isMock) {
      // Mock results are saved for flow testing but never as a real accepted diagnosis.
      return confidence >= 0.35
          ? DiagnosisStatus.lowConfidence
          : DiagnosisStatus.unknownClass;
    }
    if (!isConfident) {
      return confidence < 0.20
          ? DiagnosisStatus.unknownClass
          : DiagnosisStatus.lowConfidence;
    }
    return DiagnosisStatus.accepted;
  }

  String _buildExplanation({
    required String topLabel,
    required ConfidenceAssessment assessment,
    required bool isMock,
    String? diseaseDescription,
    String? userNotes,
  }) {
    final parts = <String>[];
    if (isMock) {
      parts.add(
        'Hasil ini berasal dari modul/engine MOCK untuk pengujian alur aplikasi.',
      );
    }
    parts.add('Kelas teratas: $topLabel.');
    parts.add(assessment.message);
    if (diseaseDescription != null && diseaseDescription.trim().isNotEmpty) {
      parts.add(diseaseDescription.trim());
    }
    if (userNotes != null && userNotes.trim().isNotEmpty) {
      parts.add('Catatan pengguna: ${userNotes.trim()}');
    }
    return parts.join(' ');
  }

  List<String> _relatedGuideIds({
    required List<String> bundleGuides,
    required dynamic disease,
  }) {
    // Keep it simple and safe: attach all module guides for now; UI can filter.
    // Disease-specific mapping can be added when guide IDs are standardized.
    return bundleGuides.take(10).toList(growable: false);
  }

  String _reportNumber(DateTime now) {
    final y = now.year.toString().padLeft(4, '0');
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    final suffix = now.microsecondsSinceEpoch.toRadixString(36).toUpperCase();
    return 'PCR-$y$m$d-$suffix';
  }

  Map<String, dynamic> _decodeManifest(String json) {
    try {
      final decoded = jsonDecode(json);
      return decoded is Map<String, dynamic> ? decoded : <String, dynamic>{};
    } catch (_) {
      throw AppException(
        AppErrorCodes.validation,
        'Manifest modul tersimpan rusak.',
      );
    }
  }
}
