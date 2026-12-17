import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ai/quality/image_quality_analyzer.dart';
import '../../core/constants/app_constants.dart';
import '../../core/logging/app_logger.dart';
import '../../core/security/module_signature.dart';
import '../../core/storage/local_storage.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/care_repository.dart';
import '../../data/repositories/catalog_repository.dart';
import '../../data/repositories/diagnosis_repository.dart';
import '../../data/repositories/guide_repository.dart';
import '../../data/repositories/module_repository.dart';
import '../../data/repositories/monitoring_repository.dart';
import '../../data/repositories/notification_repository.dart';
import '../../data/repositories/pdf_repository.dart';
import '../../data/repositories/plant_repository.dart';
import '../../data/repositories/settings_repository.dart';
import '../../modules/installation/module_installer.dart';
import '../../modules/knowledge/module_knowledge_loader.dart';
import '../../services/diagnosis_service.dart';

final localStorageProvider = Provider<LocalStorage>((ref) {
  throw UnimplementedError('LocalStorage belum diinisialisasi.');
});

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final dioProvider = Provider<Dio>((ref) {
  return Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
      sendTimeout: const Duration(seconds: 30),
      headers: const {'User-Agent': 'PlantCareAI/${AppConstants.appVersion}'},
    ),
  );
});

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepository(ref.watch(appDatabaseProvider));
});

final moduleRepositoryProvider = Provider<ModuleRepository>((ref) {
  return ModuleRepository(ref.watch(appDatabaseProvider));
});

final diagnosisRepositoryProvider = Provider<DiagnosisRepository>((ref) {
  return DiagnosisRepository(ref.watch(appDatabaseProvider));
});

final guideRepositoryProvider = Provider<GuideRepository>((ref) {
  return GuideRepository(ref.watch(appDatabaseProvider));
});

final plantRepositoryProvider = Provider<PlantRepository>((ref) {
  return PlantRepository(ref.watch(appDatabaseProvider));
});

final careRepositoryProvider = Provider<CareRepository>((ref) {
  return CareRepository(ref.watch(appDatabaseProvider));
});

final monitoringRepositoryProvider = Provider<MonitoringRepository>((ref) {
  return MonitoringRepository(ref.watch(appDatabaseProvider));
});

final pdfRepositoryProvider = Provider<PdfRepository>((ref) {
  return PdfRepository(ref.watch(appDatabaseProvider));
});

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return NotificationRepository(ref.watch(appDatabaseProvider));
});

final catalogRepositoryProvider = Provider<CatalogRepository>((ref) {
  return CatalogRepository(ref.watch(settingsRepositoryProvider), dio: ref.watch(dioProvider));
});

final moduleKnowledgeLoaderProvider = Provider<ModuleKnowledgeLoader>((ref) {
  return ModuleKnowledgeLoader(ref.watch(localStorageProvider));
});

final signatureVerifierProvider = FutureProvider<ModuleSignatureVerifier>((ref) async {
  try {
    final json = await rootBundle.loadString('assets/security/trusted_publishers.json');
    return ModuleSignatureVerifier.fromJsonString(json);
  } catch (error) {
    AppLogger.warn('Gagal memuat trusted_publishers.json, signature akan ditolak kecuali policy lain.', error: error);
    return ModuleSignatureVerifier(const {});
  }
});

final moduleInstallerProvider = FutureProvider<ModuleInstaller>((ref) async {
  final verifier = await ref.watch(signatureVerifierProvider.future);
  return ModuleInstaller(
    storage: ref.watch(localStorageProvider),
    moduleRepository: ref.watch(moduleRepositoryProvider),
    guideRepository: ref.watch(guideRepositoryProvider),
    knowledgeLoader: ref.watch(moduleKnowledgeLoaderProvider),
    signatureVerifier: verifier,
    dio: ref.watch(dioProvider),
  );
});

final imageQualityAnalyzerProvider = Provider<ImageQualityAnalyzer>((ref) => const ImageQualityAnalyzer());

final diagnosisServiceProvider = Provider<DiagnosisService>((ref) {
  return DiagnosisService(
    storage: ref.watch(localStorageProvider),
    diagnosisRepository: ref.watch(diagnosisRepositoryProvider),
    knowledgeLoader: ref.watch(moduleKnowledgeLoaderProvider),
    qualityAnalyzer: ref.watch(imageQualityAnalyzerProvider),
  );
});
