import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

const _allowedStatuses = {
  'APPROVED_FOR_APK',
  'CONDITIONAL_REVIEW',
  'QUARANTINED_CONFLICT',
  'REJECTED_DISALLOWED',
};

const _requiredAssetFields = {
  'asset_id',
  'local_path',
  'upstream_url',
  'retrieved_from_url',
  'source_version',
  'declared_license',
  'audit_status',
  'eligibility_status',
  'apk_bundled',
  'attribution_required',
  'attribution_text',
  'sha256',
  'approval_review',
};

class AssetComplianceResult {
  const AssetComplianceResult({
    required this.blockers,
    required this.attributionNotice,
  });

  final List<String> blockers;
  final String attributionNotice;
}

class ReleaseImageScan {
  const ReleaseImageScan({
    required this.imagePaths,
    required this.imageHashes,
    required this.blockers,
  });

  final Set<String> imagePaths;
  final Map<String, String> imageHashes;
  final List<String> blockers;
}

AssetComplianceResult validateAssetCompliance({
  required Map<String, dynamic> manifest,
  required Set<String> packagedImagePaths,
  required Map<String, String> actualSha256ByPath,
  required List<String> releaseAssetRoots,
}) {
  final blockers = <String>[];
  if (manifest['schema_version'] != 1) {
    blockers.add('Manifest schema_version must be 1.');
  }

  final policy = manifest['policy'];
  if (policy is! Map<String, dynamic>) {
    blockers.add('Manifest policy object is missing.');
  }
  final sandboxRoots = policy is Map<String, dynamic>
      ? _stringList(policy['sandbox_roots'])
      : const <String>[];
  if (sandboxRoots.isEmpty) {
    blockers.add('Manifest policy.sandbox_roots must list sandbox paths.');
  }
  for (final root in releaseAssetRoots) {
    for (final sandboxRoot in sandboxRoots) {
      if (!_isSafeRootPath(sandboxRoot)) {
        blockers.add('Unsafe sandbox root in the manifest: "$sandboxRoot".');
        continue;
      }
      if (_pathsOverlap(root, sandboxRoot)) {
        blockers.add(
          'Release asset path "$root" overlaps sandbox "$sandboxRoot".',
        );
      }
    }
  }

  final rawAssets = manifest['assets'];
  if (rawAssets is! List) {
    blockers.add('Manifest assets must be a JSON array.');
    return AssetComplianceResult(
      blockers: blockers,
      attributionNotice: _formatAttributions(const []),
    );
  }

  final recordsById = <String>{};
  final recordsByPath = <String, Map<String, dynamic>>{};
  final bundledRecords = <Map<String, dynamic>>[];
  final attributionRecords = <Map<String, dynamic>>[];

  for (var index = 0; index < rawAssets.length; index++) {
    final rawAsset = rawAssets[index];
    if (rawAsset is! Map<String, dynamic>) {
      blockers.add('assets[$index] must be a JSON object.');
      continue;
    }
    final asset = rawAsset;
    for (final field in _requiredAssetFields) {
      if (!asset.containsKey(field)) {
        blockers.add('assets[$index] is missing required field "$field".');
      }
    }

    final assetId = asset['asset_id'];
    if (assetId is! String || assetId.trim().isEmpty) {
      blockers.add('assets[$index].asset_id must be a non-empty string.');
    } else if (!recordsById.add(assetId)) {
      blockers.add('Duplicate asset_id "$assetId".');
    }

    final status = asset['eligibility_status'];
    if (status is! String || !_allowedStatuses.contains(status)) {
      blockers.add(
        'Asset "$assetId" has unsupported eligibility_status "$status".',
      );
    }
    final apkBundled = asset['apk_bundled'];
    if (apkBundled is! bool) {
      blockers.add('Asset "$assetId" apk_bundled must be boolean.');
    }
    final attributionRequired = asset['attribution_required'];
    if (attributionRequired is! bool) {
      blockers.add('Asset "$assetId" attribution_required must be boolean.');
    }
    if (!_nonEmptyString(asset['source_version']) ||
        !_nonEmptyString(asset['declared_license']) ||
        !_nonEmptyString(asset['audit_status'])) {
      blockers.add(
        'Asset "$assetId" needs source_version, declared_license, and audit_status.',
      );
    }
    for (final field in ['upstream_url', 'retrieved_from_url']) {
      final url = asset[field];
      if (url != null && (url is! String || !_isHttpsUrl(url))) {
        blockers.add('Asset "$assetId" $field must be an HTTPS URL or null.');
      }
    }
    final attributionText = asset['attribution_text'];
    if (attributionText is! String) {
      blockers.add('Asset "$assetId" attribution_text must be a string.');
    }

    final localPathValue = asset['local_path'];
    String? localPath;
    if (localPathValue != null) {
      if (localPathValue is! String || !_isSafeLocalPath(localPathValue)) {
        blockers.add('Asset "$assetId" has an unsafe local_path.');
      } else {
        localPath = _normalizePath(localPathValue);
        if (recordsByPath.containsKey(localPath)) {
          blockers.add('Duplicate local_path "$localPath" in the ledger.');
        } else {
          recordsByPath[localPath] = asset;
        }
      }
    }

    final expectedHash = asset['sha256'];
    if (expectedHash != null &&
        (expectedHash is! String ||
            !RegExp(r'^[a-fA-F0-9]{64}$').hasMatch(expectedHash))) {
      blockers.add(
        'Asset "$assetId" sha256 must be 64 hexadecimal characters.',
      );
    }
    if (localPath != null) {
      final actualHash = actualSha256ByPath[localPath];
      if (actualHash == null) {
        blockers.add(
          'Asset "$assetId" local file is missing or could not be hashed: $localPath.',
        );
      } else if (expectedHash is! String) {
        blockers.add(
          'Asset "$assetId" has a local file but no expected sha256.',
        );
      } else if (actualHash.toLowerCase() != expectedHash.toLowerCase()) {
        blockers.add('Asset "$assetId" sha256 mismatch for $localPath.');
      }
    } else if (expectedHash != null) {
      blockers.add('Asset "$assetId" has sha256 but no local_path.');
    }

    if (status != 'APPROVED_FOR_APK' && apkBundled == true) {
      blockers.add('Asset "$assetId" is $status but apk_bundled is true.');
    }
    if (status == 'APPROVED_FOR_APK') {
      final review = asset['approval_review'];
      final auditStatus = asset['audit_status'];
      final independentlyReviewed =
          auditStatus == 'INDEPENDENT_RIGHTS_REVIEWED' &&
          _hasIndependentApprovalReview(review) &&
          _isHttpsUrl(asset['upstream_url']) &&
          _isHttpsUrl(asset['retrieved_from_url']) &&
          asset['declared_license'] != 'UNVERIFIED';
      final ownerAttestedOriginal =
          auditStatus == 'OWNER_ATTESTED_ORIGINAL_ARTWORK' &&
          assetId is String &&
          assetId.startsWith('android-launcher-icon-') &&
          attributionRequired == false &&
          asset['upstream_url'] == null &&
          asset['retrieved_from_url'] == null &&
          _hasOwnerAttestation(review);
      if (!independentlyReviewed && !ownerAttestedOriginal) {
        blockers.add(
          'Asset "$assetId" approval lacks a valid independent review or '
          'explicit owner attestation for original generated artwork.',
        );
      }
      if (attributionRequired == true &&
          (attributionText is! String || attributionText.trim().isEmpty)) {
        blockers.add(
          'Approved asset "$assetId" requires non-empty attribution_text.',
        );
      }
    }

    if (apkBundled == true) {
      if (localPath == null) {
        blockers.add(
          'Asset "$assetId" is marked apk_bundled but has no local_path.',
        );
      }
      bundledRecords.add(asset);
    }
    if (status == 'APPROVED_FOR_APK' &&
        apkBundled == true &&
        attributionRequired == true &&
        attributionText is String &&
        attributionText.trim().isNotEmpty) {
      attributionRecords.add(asset);
    }
  }

  for (final imagePathValue in packagedImagePaths) {
    final imagePath = _normalizePath(imagePathValue);
    final record = recordsByPath[imagePath];
    if (record == null) {
      blockers.add('Release image has no ledger entry: $imagePath.');
      continue;
    }
    if (record['eligibility_status'] != 'APPROVED_FOR_APK') {
      blockers.add(
        'Release image "$imagePath" is not APPROVED_FOR_APK '
        '(${record['eligibility_status']}).',
      );
    } else if (record['apk_bundled'] != true) {
      blockers.add(
        'Release image "$imagePath" is present but apk_bundled is not true.',
      );
    }
  }

  for (final record in bundledRecords) {
    final pathValue = record['local_path'];
    if (pathValue is String &&
        !packagedImagePaths.contains(_normalizePath(pathValue))) {
      blockers.add(
        'Asset "${record['asset_id']}" claims apk_bundled=true but was not '
        'found in scanned release image paths.',
      );
    }
  }

  return AssetComplianceResult(
    blockers: blockers,
    attributionNotice: _formatAttributions(attributionRecords),
  );
}

List<String> flutterAssetPathsFromPubspec(String contents) {
  final lines = contents.split(RegExp(r'\r?\n'));
  var flutterIndex = -1;
  for (var index = 0; index < lines.length; index++) {
    final line = lines[index];
    if (line.trim() == 'flutter:' && line.length == line.trimLeft().length) {
      flutterIndex = index;
      break;
    }
  }
  if (flutterIndex < 0) {
    throw const FormatException(
      'pubspec.yaml has no top-level flutter section.',
    );
  }

  var assetsIndex = -1;
  for (var index = flutterIndex + 1; index < lines.length; index++) {
    final line = lines[index];
    if (line.trim().isEmpty || line.trimLeft().startsWith('#')) continue;
    final indent = line.length - line.trimLeft().length;
    if (indent < 2) break;
    if (indent == 2 && line.trim() == 'assets:') {
      assetsIndex = index;
      break;
    }
  }
  if (assetsIndex < 0) {
    throw const FormatException('pubspec.yaml has no flutter.assets list.');
  }

  final paths = <String>[];
  for (var index = assetsIndex + 1; index < lines.length; index++) {
    final line = lines[index];
    final trimmed = line.trim();
    if (trimmed.isEmpty || trimmed.startsWith('#')) continue;
    final indent = line.length - line.trimLeft().length;
    if (indent < 4) break;
    if (indent != 4 || !trimmed.startsWith('-')) {
      throw FormatException(
        'Unsupported flutter.assets YAML at line ${index + 1}.',
      );
    }
    var value = trimmed.substring(1).trim();
    final commentIndex = value.indexOf(' #');
    if (commentIndex >= 0) value = value.substring(0, commentIndex).trim();
    if (value.length >= 2 &&
        ((value.startsWith("'") && value.endsWith("'")) ||
            (value.startsWith('"') && value.endsWith('"')))) {
      value = value.substring(1, value.length - 1);
    }
    if (value.isEmpty || value.contains('*')) {
      throw FormatException(
        'Unsupported or empty flutter asset path at line ${index + 1}.',
      );
    }
    final normalized = _normalizePath(value);
    if (!_isSafeRootPath(normalized)) {
      throw FormatException('Unsafe Flutter asset path at line ${index + 1}.');
    }
    paths.add(normalized);
  }
  return paths;
}

Future<void> main(List<String> arguments) async {
  String? attributionPath;
  for (var index = 0; index < arguments.length; index++) {
    if (arguments[index] == '--release') continue;
    if (arguments[index] == '--write-attributions') {
      if (index + 1 >= arguments.length) {
        stderr.writeln('--write-attributions requires an output path.');
        exitCode = 64;
        return;
      }
      attributionPath = arguments[++index];
      continue;
    }
    stderr.writeln('Unknown argument: ${arguments[index]}');
    stderr.writeln(
      'Usage: dart tool/validate_asset_compliance.dart --release '
      '[--write-attributions <path>]',
    );
    exitCode = 64;
    return;
  }

  final manifestFile = File(p.join('config', 'assets_audit_manifest.json'));
  if (!manifestFile.existsSync()) {
    stderr.writeln('Asset audit manifest not found: ${manifestFile.path}');
    exitCode = 1;
    return;
  }
  final decoded = jsonDecode(manifestFile.readAsStringSync());
  if (decoded is! Map<String, dynamic>) {
    stderr.writeln('Asset audit manifest must contain a JSON object.');
    exitCode = 1;
    return;
  }
  final manifest = decoded;

  final pubspec = File('pubspec.yaml').readAsStringSync();
  final flutterAssetRoots = flutterAssetPathsFromPubspec(pubspec);
  final policy = manifest['policy'];
  final androidRoots = policy is Map<String, dynamic>
      ? _stringList(policy['android_source_roots'])
      : const <String>[];
  if (androidRoots.isEmpty) {
    stderr.writeln('Manifest policy.android_source_roots must not be empty.');
    exitCode = 1;
    return;
  }

  final imageExtensions = policy is Map<String, dynamic>
      ? _stringList(policy['image_extensions']).toSet()
      : const <String>{};
  if (imageExtensions.isEmpty ||
      imageExtensions.any(
        (extension) =>
            !RegExp(r'^\.[a-z0-9]+$').hasMatch(extension.toLowerCase()),
      )) {
    stderr.writeln('Manifest policy.image_extensions is missing or invalid.');
    exitCode = 1;
    return;
  }
  final releaseRoots = [...flutterAssetRoots, ...androidRoots];
  if (releaseRoots.any((root) => !_isSafeRootPath(root))) {
    stderr.writeln('A release asset root is absolute or contains traversal.');
    exitCode = 1;
    return;
  }

  final scan = await scanReleaseImages(
    releaseRoots,
    imageExtensions: imageExtensions,
  );
  final blockers = [...scan.blockers];

  final actualHashes = <String, String>{...scan.imageHashes};
  final rawAssets = manifest['assets'];
  if (rawAssets is List) {
    for (final rawAsset in rawAssets.whereType<Map<String, dynamic>>()) {
      final review = rawAsset['approval_review'];
      if (rawAsset['audit_status'] == 'OWNER_ATTESTED_ORIGINAL_ARTWORK' &&
          review is Map<String, dynamic>) {
        final evidenceRefs = review['evidence_refs'];
        if (evidenceRefs is List) {
          for (final evidenceRef in evidenceRefs.whereType<String>()) {
            if (!_isSafeRootPath(evidenceRef) ||
                FileSystemEntity.typeSync(evidenceRef) !=
                    FileSystemEntityType.file) {
              blockers.add(
                'Owner-attestation evidence file is missing or unsafe: '
                '$evidenceRef.',
              );
            }
          }
        }
      }
      final localPath = rawAsset['local_path'];
      if (localPath is! String || !_isSafeLocalPath(localPath)) continue;
      final normalized = _normalizePath(localPath);
      if (normalized.contains('!/')) continue;
      final file = File(normalized);
      if (!file.existsSync()) continue;
      actualHashes[normalized] = (await sha256.bind(file.openRead()).first)
          .toString();
    }
  }

  final result = validateAssetCompliance(
    manifest: manifest,
    packagedImagePaths: scan.imagePaths,
    actualSha256ByPath: actualHashes,
    releaseAssetRoots: releaseRoots,
  );
  blockers.addAll(result.blockers);

  if (attributionPath != null) {
    final output = File(attributionPath);
    await output.parent.create(recursive: true);
    await output.writeAsString(result.attributionNotice);
    stdout.writeln('Attribution notice written to ${output.path}.');
  }

  stdout.writeln(
    'Scanned ${scan.imagePaths.length} image(s) in Flutter and Android '
    'release source paths; ${blockers.length} '
    'manifest/build blocker(s).',
  );
  if (blockers.isNotEmpty) {
    for (final blocker in blockers) {
      stderr.writeln('BLOCKED: $blocker');
    }
    exitCode = 1;
    return;
  }
  stdout.writeln('Asset compliance passed.');
}

Future<ReleaseImageScan> scanReleaseImages(
  List<String> roots, {
  required Set<String> imageExtensions,
}) async {
  final imagePaths = <String>{};
  final imageHashes = <String, String>{};
  final blockers = <String>[];

  bool isImagePath(String path) =>
      imageExtensions.any(path.toLowerCase().endsWith);

  for (final rootValue in roots) {
    final root = _normalizePath(rootValue);
    final type = FileSystemEntity.typeSync(root, followLinks: false);
    if (type == FileSystemEntityType.notFound) {
      blockers.add('Declared release asset path does not exist: $root.');
      continue;
    }
    if (type == FileSystemEntityType.link) {
      blockers.add('Release asset root must not be a symlink: $root.');
      continue;
    }

    final files = <File>[];
    if (type == FileSystemEntityType.file) {
      files.add(File(root));
    } else if (type == FileSystemEntityType.directory) {
      await for (final entity in Directory(
        root,
      ).list(recursive: true, followLinks: false)) {
        if (entity is File) files.add(entity);
      }
    } else {
      blockers.add('Unsupported release asset path type: $root.');
      continue;
    }

    for (final file in files) {
      final relativePath = _normalizePath(
        p.relative(file.path, from: Directory.current.path),
      );
      if (isImagePath(relativePath)) {
        imagePaths.add(relativePath);
      }
      if (p.extension(relativePath).toLowerCase() != '.zip') continue;

      final archive = ZipDecoder().decodeBytes(
        await file.readAsBytes(),
        verify: true,
      );
      for (final entry in archive) {
        if (!entry.isFile || !isImagePath(entry.name)) continue;
        if (!_isSafeArchiveEntry(entry.name)) {
          blockers.add(
            'Image entry in release archive has an unsafe path: '
            '$relativePath!/${entry.name}.',
          );
          continue;
        }
        final packagedPath = '$relativePath!/${entry.name}';
        final bytes = entry.content as List<int>;
        if (!imagePaths.add(packagedPath)) {
          blockers.add(
            'Duplicate image entry in release archive: $packagedPath.',
          );
        } else {
          imageHashes[packagedPath] = sha256.convert(bytes).toString();
        }
      }
    }
  }

  return ReleaseImageScan(
    imagePaths: imagePaths,
    imageHashes: imageHashes,
    blockers: blockers,
  );
}

bool _hasIndependentApprovalReview(Object? value) {
  if (value is! Map<String, dynamic>) return false;
  final reviewer = value['reviewer'];
  final rightsBasis = value['rights_basis'];
  final reviewedAt = value['reviewed_at'];
  final evidenceUrls = value['evidence_urls'];
  if (!_nonEmptyString(reviewer) ||
      !_nonEmptyString(rightsBasis) ||
      DateTime.tryParse(reviewedAt is String ? reviewedAt : '') == null ||
      evidenceUrls is! List ||
      evidenceUrls.isEmpty) {
    return false;
  }
  return evidenceUrls.every((item) {
    return _isHttpsUrl(item);
  });
}

bool _hasOwnerAttestation(Object? value) {
  if (value is! Map<String, dynamic>) return false;
  final reviewer = value['reviewer'];
  final rightsBasis = value['rights_basis'];
  final reviewedAt = value['reviewed_at'];
  final ownerAttestation = value['owner_attestation'];
  final evidenceRefs = value['evidence_refs'];
  return _nonEmptyString(reviewer) &&
      _nonEmptyString(rightsBasis) &&
      DateTime.tryParse(reviewedAt is String ? reviewedAt : '') != null &&
      _nonEmptyString(ownerAttestation) &&
      evidenceRefs is List &&
      evidenceRefs.isNotEmpty &&
      evidenceRefs.every((item) => item is String && _isSafeRootPath(item));
}

bool _nonEmptyString(Object? value) =>
    value is String && value.trim().isNotEmpty;

bool _isHttpsUrl(Object? value) {
  if (value is! String) return false;
  final uri = Uri.tryParse(value);
  return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
}

List<String> _stringList(Object? value) {
  if (value is! List) return const [];
  return value.whereType<String>().map(_normalizePath).toList();
}

bool _pathsOverlap(String first, String second) {
  final a = _normalizePath(first).replaceAll(RegExp(r'/+$'), '');
  final b = _normalizePath(second).replaceAll(RegExp(r'/+$'), '');
  return a == b || a.startsWith('$b/') || b.startsWith('$a/');
}

bool _isSafeLocalPath(String path) {
  if (path.isEmpty || path.startsWith('/') || path.contains(r'\')) return false;
  if (path.contains('!/')) {
    final pieces = path.split('!/');
    return pieces.length == 2 &&
        _isSafeLocalPath(pieces.first) &&
        _isSafeArchiveEntry(pieces.last);
  }
  if (path.contains(':')) return false;
  return path
      .split('/')
      .every((part) => part.isNotEmpty && part != '.' && part != '..');
}

bool _isSafeRootPath(String path) {
  final withoutTrailingSeparator = path.replaceAll(RegExp(r'/+$'), '');
  return withoutTrailingSeparator.isNotEmpty &&
      _isSafeLocalPath(withoutTrailingSeparator);
}

bool _isSafeArchiveEntry(String path) {
  if (path.isEmpty || path.startsWith('/') || path.contains(r'\')) return false;
  return path
      .split('/')
      .every((part) => part.isNotEmpty && part != '.' && part != '..');
}

String _normalizePath(String path) =>
    p.normalize(path.replaceAll(r'\', '/')).replaceAll(r'\', '/');

String _formatAttributions(List<Map<String, dynamic>> assets) {
  final buffer = StringBuffer('PlantCare AI - Asset Attributions\n\n');
  if (assets.isEmpty) {
    buffer.writeln('No approved bundled assets require attribution.');
    return buffer.toString();
  }
  for (final asset in assets) {
    buffer
      ..writeln(asset['asset_id'])
      ..writeln(asset['attribution_text'])
      ..writeln();
  }
  return buffer.toString();
}
