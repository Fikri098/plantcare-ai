// ignore_for_file: prefer_initializing_formals
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

import '../../core/constants/app_constants.dart';
import '../../core/errors/app_exception.dart';
import '../../core/logging/app_logger.dart';
import '../../core/security/checksum.dart';
import '../../core/security/module_signature.dart';
import '../../core/storage/local_storage.dart';
import '../../core/utils/semver.dart';
import '../../data/models/enums.dart';
import '../../data/models/installed_module.dart';
import '../../data/models/module_file_record.dart';
import '../../data/models/plant_guide.dart';
import '../../data/repositories/guide_repository.dart';
import '../../data/repositories/module_repository.dart';
import '../catalog/module_catalog.dart';
import '../knowledge/module_knowledge_loader.dart';
import '../manifest/module_manifest.dart';
import '../validation/module_validator.dart';
import 'install_progress.dart';

typedef ProgressCallback = void Function(InstallProgress progress);

/// Installs module packages from a local file, bundled asset, or HTTPS URL.
///
/// The install flow is:
/// 1. obtain package bytes into staging
/// 2. extract safely
/// 3. validate manifest/checksums/signature/compatibility
/// 4. move into final modules directory atomically
/// 5. register module + file index in DB and import guide metadata
///
/// A failed install never activates a partially-validated module.
class ModuleInstaller {
  ModuleInstaller({
    required LocalStorage storage,
    required ModuleRepository moduleRepository,
    required GuideRepository guideRepository,
    required ModuleKnowledgeLoader knowledgeLoader,
    required ModuleSignatureVerifier signatureVerifier,
    Dio? dio,
    String appVersion = AppConstants.appVersion,
  }) : _storage = storage,
       _moduleRepository = moduleRepository,
       _guideRepository = guideRepository,
       _knowledgeLoader = knowledgeLoader,
       _signatureVerifier = signatureVerifier,
       _dio = dio ?? Dio(),
       _validator = ModuleValidator(appVersion: appVersion),
       _appVersion = appVersion;

  final LocalStorage _storage;
  final ModuleRepository _moduleRepository;
  final GuideRepository _guideRepository;
  final ModuleKnowledgeLoader _knowledgeLoader;
  final ModuleSignatureVerifier _signatureVerifier;
  final Dio _dio;
  final ModuleValidator _validator;
  final String _appVersion;

  Future<InstalledModule> installFromCatalog(
    ModuleCatalogEntry entry, {
    ProgressCallback? onProgress,
  }) async {
    return installFromSource(
      source: entry.downloadUrl,
      expectedArchiveSha256: entry.checksumSha256,
      displayName: entry.moduleName,
      onProgress: onProgress,
    );
  }

  Future<InstalledModule> installFromSource({
    required String source,
    String? expectedArchiveSha256,
    String? displayName,
    ProgressCallback? onProgress,
  }) async {
    final label = displayName ?? _labelForSource(source);
    _emit(
      onProgress,
      InstallProgress(
        phase: InstallPhase.checking,
        message: 'Menyiapkan paket $label…',
      ),
    );
    final stagingRoot = Directory(
      p.join(
        _storage.staging.path,
        'install_${DateTime.now().microsecondsSinceEpoch}',
      ),
    );
    final extractedDir = Directory(p.join(stagingRoot.path, 'extracted'));
    await extractedDir.create(recursive: true);

    InstalledModule? previous;
    Directory? backupDir;
    Directory? finalDir;

    try {
      final archiveFile = await _obtainArchive(
        source: source,
        stagingRoot: stagingRoot,
        expectedArchiveSha256: expectedArchiveSha256,
        onProgress: onProgress,
      );

      _emit(
        onProgress,
        const InstallProgress(
          phase: InstallPhase.extracting,
          message: 'Mengekstrak paket modul…',
          progress: 0.05,
        ),
      );
      await ModuleValidator.extractZip(
        archiveFile: archiveFile,
        destination: extractedDir,
        onProgress: (done, total) {
          final ratio = total <= 0 ? null : (done / total).clamp(0.0, 1.0);
          _emit(
            onProgress,
            InstallProgress(
              phase: InstallPhase.extracting,
              message: 'Mengekstrak file modul ($done)…',
              progress: ratio,
            ),
          );
        },
      );

      _emit(
        onProgress,
        const InstallProgress(
          phase: InstallPhase.validating,
          message: 'Memvalidasi manifest dan checksum…',
          progress: 0.6,
        ),
      );
      final manifestFile = File(p.join(extractedDir.path, 'manifest.json'));
      if (!await manifestFile.exists()) {
        throw AppException(
          AppErrorCodes.validation,
          'manifest.json tidak ditemukan di paket modul.',
        );
      }
      final manifestBytes = await manifestFile.readAsBytes();
      final signatureEnvelope = await _readSignatureEnvelope(extractedDir);

      final result = await _validator.validateDirectory(
        directory: extractedDir,
        manifestBytes: manifestBytes,
        signatureEnvelope: signatureEnvelope,
        signatureVerifier: _signatureVerifier,
        onProgress: (message) => _emit(
          onProgress,
          InstallProgress(
            phase: InstallPhase.validating,
            message: message,
            progress: 0.75,
          ),
        ),
      );

      previous = await _moduleRepository.byId(result.manifest.moduleId);
      _assertCanReplace(previous, result.manifest);

      _emit(
        onProgress,
        const InstallProgress(
          phase: InstallPhase.installing,
          message: 'Memasang modul ke penyimpanan lokal…',
          progress: 0.9,
        ),
      );
      finalDir = Directory(
        p.join(_storage.modules.path, _safeId(result.manifest.moduleId)),
      );
      if (await finalDir.exists()) {
        backupDir = Directory(
          p.join(
            _storage.staging.path,
            'backup_${result.manifest.moduleId}_${DateTime.now().microsecondsSinceEpoch}',
          ),
        );
        await _moveDirectory(finalDir, backupDir);
      }
      await _moveDirectory(extractedDir, finalDir);

      final installed = _buildInstalledModule(
        manifest: result.manifest,
        installPath: p.join('modules', _safeId(result.manifest.moduleId)),
        sizeBytes: result.totalBytes,
        signatureVerified: result.signature.verified,
        existing: previous,
      );

      final fileRecords = await _collectFileRecords(finalDir, result.manifest);
      await _moduleRepository.register(installed, files: fileRecords);
      await _importGuides(installed);

      if (backupDir != null && await backupDir.exists()) {
        await backupDir.delete(recursive: true);
      }
      _emit(
        onProgress,
        InstallProgress(
          phase: InstallPhase.completed,
          message: '${installed.moduleName} berhasil dipasang.',
          progress: 1.0,
        ),
      );
      return installed;
    } catch (error, stackTrace) {
      AppLogger.error(
        'Instalasi modul gagal',
        error: error,
        stackTrace: stackTrace,
      );
      // Roll back a replaced module when possible.
      if (backupDir != null && await backupDir.exists()) {
        try {
          if (finalDir != null && await finalDir.exists()) {
            await finalDir.delete(recursive: true);
          }
          await _moveDirectory(
            backupDir,
            finalDir ?? Directory(p.join(_storage.modules.path, 'unknown')),
          );
          if (previous != null) {
            await _moduleRepository.register(previous);
          }
        } catch (rollbackError) {
          AppLogger.error('Rollback instalasi gagal', error: rollbackError);
        }
      }
      _emit(
        onProgress,
        InstallProgress(
          phase: InstallPhase.failed,
          message: _friendlyError(error),
          progress: null,
        ),
      );
      rethrow;
    } finally {
      if (await stagingRoot.exists()) {
        try {
          await stagingRoot.delete(recursive: true);
        } catch (_) {
          // Best-effort cleanup.
        }
      }
    }
  }

  Future<void> uninstall(String moduleId) async {
    final module = await _moduleRepository.byId(moduleId);
    if (module == null) return;
    await _guideRepository.removeForModule(moduleId);
    await _moduleRepository.delete(moduleId);
    final dir = Directory(_storage.resolve(module.installPath).path);
    if (await dir.exists()) {
      await dir.delete(recursive: true);
    }
  }

  Future<File> _obtainArchive({
    required String source,
    required Directory stagingRoot,
    required String? expectedArchiveSha256,
    required ProgressCallback? onProgress,
  }) async {
    final archivePath = p.join(stagingRoot.path, 'module.zip');
    final file = File(archivePath);

    if (source.startsWith('asset:')) {
      _emit(
        onProgress,
        const InstallProgress(
          phase: InstallPhase.downloading,
          message: 'Menyalin modul contoh bawaan…',
          progress: 0.1,
        ),
      );
      final assetKey = source.substring('asset:'.length);
      final data = await rootBundle.load(assetKey);
      await file.writeAsBytes(data.buffer.asUint8List(), flush: true);
    } else if (source.startsWith('file:')) {
      _emit(
        onProgress,
        const InstallProgress(
          phase: InstallPhase.downloading,
          message: 'Membaca file modul lokal…',
          progress: 0.1,
        ),
      );
      final uri = Uri.parse(source);
      final sourceFile = File(uri.toFilePath());
      if (!await sourceFile.exists()) {
        throw AppException(
          AppErrorCodes.notFound,
          'File modul tidak ditemukan.',
        );
      }
      await sourceFile.copy(file.path);
    } else if (source.startsWith('http://') || source.startsWith('https://')) {
      if (source.startsWith('http://')) {
        throw AppException(
          AppErrorCodes.validation,
          'Unduhan modul harus memakai HTTPS.',
        );
      }
      _emit(
        onProgress,
        const InstallProgress(
          phase: InstallPhase.downloading,
          message: 'Mengunduh modul…',
          progress: 0.0,
        ),
      );
      await _dio.download(
        source,
        file.path,
        deleteOnError: true,
        onReceiveProgress: (received, total) {
          final ratio = total <= 0 ? null : (received / total).clamp(0.0, 1.0);
          _emit(
            onProgress,
            InstallProgress(
              phase: InstallPhase.downloading,
              message: total <= 0
                  ? 'Mengunduh modul…'
                  : 'Mengunduh modul (${(ratio! * 100).toStringAsFixed(0)}%)…',
              progress: ratio,
            ),
          );
        },
      );
    } else {
      // Treat as a plain local path.
      final sourceFile = File(source);
      if (!await sourceFile.exists()) {
        throw AppException(
          AppErrorCodes.notFound,
          'Sumber modul tidak dikenali atau tidak ditemukan.',
        );
      }
      _emit(
        onProgress,
        const InstallProgress(
          phase: InstallPhase.downloading,
          message: 'Membaca file modul lokal…',
          progress: 0.1,
        ),
      );
      await sourceFile.copy(file.path);
    }

    final size = await file.length();
    if (size <= 0) {
      throw AppException(AppErrorCodes.validation, 'Paket modul kosong.');
    }
    if (size > AppConstants.maxModuleArchiveBytes) {
      throw AppException(
        AppErrorCodes.validation,
        'Paket modul melebihi batas ukuran.',
      );
    }
    if (expectedArchiveSha256 != null &&
        expectedArchiveSha256.trim().isNotEmpty) {
      _emit(
        onProgress,
        const InstallProgress(
          phase: InstallPhase.checking,
          message: 'Memeriksa checksum arsip…',
          progress: 0.05,
        ),
      );
      final actual = await Checksum.ofFile(file);
      if (!Checksum.constantTimeEquals(
        actual.toLowerCase(),
        expectedArchiveSha256.toLowerCase(),
      )) {
        throw AppException(
          AppErrorCodes.integrity,
          'Checksum arsip modul tidak cocok.',
        );
      }
    }
    return file;
  }

  Future<SignatureEnvelope?> _readSignatureEnvelope(
    Directory extractedDir,
  ) async {
    final file = File(p.join(extractedDir.path, 'signature.json'));
    if (!await file.exists()) return null;
    try {
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is! Map<String, dynamic>) {
        throw AppException(
          AppErrorCodes.validation,
          'signature.json harus berupa objek JSON.',
        );
      }
      return SignatureEnvelope.fromJson(decoded);
    } on AppException {
      rethrow;
    } catch (error) {
      throw AppException(
        AppErrorCodes.validation,
        'signature.json tidak valid.',
        details: '$error',
      );
    }
  }

  void _assertCanReplace(InstalledModule? previous, ModuleManifest next) {
    final incompatibility = next.incompatibilityReason(_appVersion);
    if (incompatibility != null) {
      throw AppException(AppErrorCodes.incompatible, incompatibility);
    }
    if (previous == null) return;
    final cmp = SemanticVersion.compare(next.version, previous.version);
    if (cmp < 0) {
      throw AppException(
        AppErrorCodes.validation,
        'Versi modul ${next.version} lebih lama dari versi terpasang ${previous.version}.',
      );
    }
    // Same version is allowed for repair/reinstall.
  }

  InstalledModule _buildInstalledModule({
    required ModuleManifest manifest,
    required String installPath,
    required int sizeBytes,
    required bool signatureVerified,
    InstalledModule? existing,
  }) {
    final now = DateTime.now();
    return InstalledModule(
      moduleId: manifest.moduleId,
      moduleName: manifest.moduleName,
      plantId: manifest.plantId,
      plantName: manifest.plantName,
      version: manifest.version,
      schemaVersion: manifest.moduleSchemaVersion,
      minimumAppVersion: manifest.minimumAppVersion,
      publisherName: manifest.publisher.name,
      publisherId: manifest.publisher.id,
      licenseName: manifest.license.name,
      isMock: manifest.isMock,
      enabled: existing?.enabled ?? true,
      installPath: installPath,
      manifestJson: manifest.manifestJsonPretty,
      installedAt: existing?.installedAt ?? now,
      updatedAt: now,
      status: ModuleStatus.installed,
      sizeBytes: sizeBytes,
      classCount: manifest.classCount,
      signatureVerified: signatureVerified,
      referenceJson: jsonEncode(
        manifest.references
            .map(
              (r) => {
                'title': r.title,
                'organization': r.organization,
                'url': r.url,
                'publication_date': r.publicationDate,
                'last_verified_at': r.lastVerifiedAt,
                'evidence_level': r.evidenceLevel,
              },
            )
            .toList(growable: false),
      ),
    );
  }

  Future<List<ModuleFileRecord>> _collectFileRecords(
    Directory dir,
    ModuleManifest manifest,
  ) async {
    final records = <ModuleFileRecord>[];
    await for (final entity in dir.list(recursive: true, followLinks: false)) {
      if (entity is! File) continue;
      final relative = _relativeFromRoot(dir, entity.path);
      final role = _roleFor(relative, manifest);
      String? sha;
      if (manifest.fileChecksums.containsKey(relative)) {
        sha = manifest.fileChecksums[relative];
      }
      records.add(
        ModuleFileRecord(
          moduleId: manifest.moduleId,
          relativePath: relative,
          role: role,
          sha256: sha,
          sizeBytes: await entity.length(),
        ),
      );
    }
    return records;
  }

  String _roleFor(String relative, ModuleManifest manifest) {
    if (relative == 'manifest.json') return 'manifest';
    if (relative == 'signature.json') return 'signature';
    if (relative == manifest.model?.path) return 'model';
    if (manifest.knowledgeBasePaths.values.contains(relative))
      return 'knowledge';
    if (relative.startsWith('assets/')) return 'asset';
    return 'file';
  }

  Future<void> _importGuides(InstalledModule module) async {
    // The install directory is already at its final path; load() resolves
    // from LocalStorage root using installPath.
    final bundle = await _knowledgeLoader.load(module);
    await _guideRepository.replaceForModule(
      module.moduleId,
      _materializeGuides(bundle.guides, bundle.sources, module),
    );
  }

  List<PlantGuide> _materializeGuides(
    List<PlantGuide> guides,
    List<GuideSource> sources,
    InstalledModule module,
  ) {
    final fallbackSources = sources.isNotEmpty
        ? sources
        : module.isMock
        ? const [
            GuideSource(
              title: 'Modul contoh internal (mock)',
              organization: 'PlantCare Dev',
              evidenceLevel: 'mock',
            ),
          ]
        : const <GuideSource>[];
    return guides
        .map(
          (g) => PlantGuide(
            guideId: g.guideId,
            plantId: g.plantId.isEmpty ? module.plantId : g.plantId,
            plantName: g.plantName.isEmpty ? module.plantName : g.plantName,
            moduleId: module.moduleId,
            title: g.title,
            category: g.category,
            summary: g.summary,
            description: g.description,
            applicableGrowthStage: g.applicableGrowthStage,
            targetConditions: g.targetConditions,
            symptoms: g.symptoms,
            causes: g.causes,
            materials: g.materials,
            steps: g.steps,
            safety: g.safety,
            prevention: g.prevention,
            monitoringCriteria: g.monitoringCriteria,
            references: g.references.isNotEmpty
                ? g.references
                : fallbackSources,
            sourceStatus: g.sourceStatus,
            contentVersion: g.contentVersion,
            lastVerifiedAt: g.lastVerifiedAt,
            reviewer: g.reviewer,
            isMock: module.isMock,
          ),
        )
        .toList(growable: false);
  }

  Future<void> _moveDirectory(Directory from, Directory to) async {
    await to.parent.create(recursive: true);
    try {
      await from.rename(to.path);
    } on FileSystemException {
      // Cross-device move fallback.
      await to.create(recursive: true);
      await for (final entity in from.list(
        recursive: false,
        followLinks: false,
      )) {
        final newPath = p.join(to.path, p.basename(entity.path));
        if (entity is Directory) {
          await _moveDirectory(entity, Directory(newPath));
        } else if (entity is File) {
          await entity.copy(newPath);
          await entity.delete();
        }
      }
      await from.delete(recursive: true);
    }
  }

  String _safeId(String moduleId) {
    final safe = moduleId.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    return safe.isEmpty ? 'module' : safe;
  }

  String _relativeFromRoot(Directory root, String fullPath) {
    final rel = p.relative(fullPath, from: root.path);
    return rel.split(p.separator).join('/');
  }

  String _labelForSource(String source) {
    if (source.startsWith('asset:')) return 'modul contoh';
    final uri = Uri.tryParse(source);
    if (uri != null && uri.pathSegments.isNotEmpty)
      return uri.pathSegments.last;
    return p.basename(source);
  }

  void _emit(ProgressCallback? callback, InstallProgress progress) {
    callback?.call(progress);
    AppLogger.info('[install:${progress.phase.name}] ${progress.message}');
  }

  String _friendlyError(Object error) {
    if (error is AppException) return error.message;
    if (error is DioException) {
      return 'Gagal mengunduh modul. Periksa koneksi internet atau URL katalog.';
    }
    if (error is FileSystemException) {
      return 'Gagal mengakses penyimpanan lokal saat memasang modul.';
    }
    return 'Instalasi modul gagal: $error';
  }
}
