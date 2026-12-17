import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import '../../core/constants/app_constants.dart';
import '../../core/errors/app_exception.dart';
import '../../core/security/checksum.dart';
import '../../core/security/module_signature.dart';
import '../../core/security/safe_paths.dart';
import '../manifest/module_manifest.dart';

class ModuleValidationResult {
  const ModuleValidationResult({
    required this.manifest,
    required this.signature,
    required this.verifiedFiles,
    required this.totalBytes,
  });

  final ModuleManifest manifest;
  final SignatureResult signature;
  final Map<String, String> verifiedFiles;
  final int totalBytes;
}

/// Validates an extracted module directory against its manifest, checksums and
/// signature policy.
class ModuleValidator {
  const ModuleValidator({required this.appVersion});

  final String appVersion;

  Future<ModuleValidationResult> validateDirectory({
    required Directory directory,
    required Uint8List manifestBytes,
    required SignatureEnvelope? signatureEnvelope,
    required ModuleSignatureVerifier signatureVerifier,
    void Function(String message)? onProgress,
  }) async {
    final manifest = ModuleManifest.fromBytes(manifestBytes);
    onProgress?.call(
      'Manifest terbaca: ${manifest.moduleName} ${manifest.version}',
    );

    final incompatibility = manifest.incompatibilityReason(appVersion);
    if (incompatibility != null) {
      throw AppException(AppErrorCodes.incompatible, incompatibility);
    }

    // Signature policy: verified signatures are always required for production
    // modules; unsigned packages are only accepted for clearly-marked mock
    // development modules.
    final signature = signatureVerifier.verify(
      manifestBytes: manifestBytes,
      envelope: signatureEnvelope,
    );
    if (signatureEnvelope != null && !signature.verified) {
      throw AppException(
        AppErrorCodes.integrity,
        'Tanda tangan modul tidak valid: ${signature.reason ?? "tidak diketahui"}',
      );
    }
    if (signatureEnvelope == null && !manifest.isMock) {
      throw AppException(
        AppErrorCodes.integrity,
        'Modul produksi wajib ditandatangani oleh penerbit tepercaya.',
      );
    }

    onProgress?.call(
      'Tanda tangan: ${signature.verified ? "terverifikasi" : "modul contoh tanpa tanda tangan"}',
    );

    var totalBytes = 0;
    final verified = <String, String>{};
    for (final entry in manifest.fileChecksums.entries) {
      final relative = entry.key;
      if (!SafePaths.isSafeArchiveEntry(relative)) {
        throw AppException(
          AppErrorCodes.integrity,
          'Path file tidak aman: $relative',
        );
      }
      final file = File(SafePaths.resolveWithin(directory.path, relative));
      if (!await file.exists()) {
        throw AppException(
          AppErrorCodes.integrity,
          'File wajib hilang: $relative',
        );
      }
      final size = await file.length();
      totalBytes += size;
      final actual = await Checksum.ofFile(file);
      if (!Checksum.constantTimeEquals(
        actual.toLowerCase(),
        entry.value.toLowerCase(),
      )) {
        throw AppException(
          AppErrorCodes.integrity,
          'Checksum tidak cocok untuk $relative.',
        );
      }
      verified[relative] = actual;
    }

    if (manifest.supportsDiagnosis) {
      final model = manifest.model;
      if (model == null || !verified.containsKey(model.path)) {
        throw AppException(
          AppErrorCodes.integrity,
          'Model diagnosis tidak terdaftar pada checksum manifest.',
        );
      }
    }

    for (final entry in manifest.knowledgeBasePaths.entries) {
      final relative = entry.value;
      if (!SafePaths.isSafeArchiveEntry(relative)) {
        throw AppException(
          AppErrorCodes.integrity,
          'Path knowledge tidak aman: $relative',
        );
      }
      if (!verified.containsKey(relative)) {
        throw AppException(
          AppErrorCodes.integrity,
          'File knowledge tidak terdaftar pada checksum manifest: $relative',
        );
      }
      final file = File(SafePaths.resolveWithin(directory.path, relative));
      if (!await file.exists()) {
        throw AppException(
          AppErrorCodes.integrity,
          'File knowledge hilang: ${entry.key} → $relative',
        );
      }
    }

    if (totalBytes > AppConstants.maxModuleArchiveBytes) {
      throw AppException(
        AppErrorCodes.integrity,
        'Ukuran modul melebihi batas ${AppConstants.maxModuleArchiveBytes} byte.',
      );
    }

    onProgress?.call('Checksum ${verified.length} file terverifikasi');
    return ModuleValidationResult(
      manifest: manifest,
      signature: signature,
      verifiedFiles: verified,
      totalBytes: totalBytes,
    );
  }

  /// Extracts a ZIP archive into a staging directory with traversal and
  /// zip-bomb guards. Returns the archive file entries.
  static Future<List<String>> extractZip({
    required File archiveFile,
    required Directory destination,
    void Function(int extracted, int total)? onProgress,
  }) async {
    final size = await archiveFile.length();
    if (size > AppConstants.maxModuleArchiveBytes) {
      throw AppException(
        AppErrorCodes.integrity,
        'Arsip melebihi batas ukuran.',
      );
    }
    final extracted = <String>[];
    // Deliberately use an in-memory decode: module archives are size-capped and
    // this keeps the extraction code simple and auditable. Large production
    // modules should migrate to streaming extraction.
    final archive = ZipDecoder().decodeBytes(
      await archiveFile.readAsBytes(),
      verify: true,
    );
    var count = 0;
    var totalUncompressed = 0;
    for (final entry in archive) {
      if (!entry.isFile) continue;
      count++;
      if (count > AppConstants.maxModuleArchiveEntries) {
        throw AppException(
          AppErrorCodes.integrity,
          'Arsip berisi terlalu banyak file.',
        );
      }
      final name = entry.name;
      if (!SafePaths.isSafeArchiveEntry(name)) {
        throw AppException(
          AppErrorCodes.integrity,
          'Entri arsip tidak aman: $name',
        );
      }
      final bytes = entry.content;
      totalUncompressed += bytes.length;
      if (totalUncompressed > AppConstants.maxModuleArchiveBytes) {
        throw AppException(
          AppErrorCodes.integrity,
          'Arsip terdekompresi terlalu besar.',
        );
      }
      final target = File(SafePaths.resolveWithin(destination.path, name));
      await target.parent.create(recursive: true);
      await target.writeAsBytes(bytes, flush: true);
      extracted.add(name);
      onProgress?.call(extracted.length, count);
    }
    if (!extracted.contains('manifest.json')) {
      throw AppException(
        AppErrorCodes.validation,
        'manifest.json harus berada di root paket modul.',
      );
    }
    return extracted;
  }
}
