import 'dart:io';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../tool/validate_asset_compliance.dart';

const _sha = 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';

Map<String, dynamic> _manifest({
  String status = 'APPROVED_FOR_APK',
  bool apkBundled = true,
  String sha = _sha,
  Map<String, dynamic>? approvalReview,
  List<String> sandboxRoots = const ['ml_data/'],
}) {
  return {
    'schema_version': 1,
    'policy': {
      'sandbox_roots': sandboxRoots,
      'android_source_roots': ['android/app/src'],
      'image_extensions': ['.png', '.jpg', '.jpeg'],
    },
    'assets': [
      {
        'asset_id': 'icon',
        'local_path': 'assets/icon.png',
        'upstream_url': 'https://example.org/source',
        'retrieved_from_url': 'https://example.org/source/file',
        'source_version': 'v1',
        'declared_license': 'CC BY 4.0',
        'audit_status': 'INDEPENDENT_RIGHTS_REVIEWED',
        'eligibility_status': status,
        'apk_bundled': apkBundled,
        'attribution_required': true,
        'attribution_text': 'Creator, source, and license.',
        'sha256': sha,
        'approval_review':
            approvalReview ??
            {
              'reviewer': 'Reviewer',
              'reviewed_at': '2026-12-17',
              'rights_basis': 'Direct written authorization',
              'evidence_urls': ['https://example.org/authorization'],
            },
      },
    ],
  };
}

void main() {
  test('allows approved image with review evidence and matching hash', () {
    final result = validateAssetCompliance(
      manifest: _manifest(),
      packagedImagePaths: {'assets/icon.png'},
      actualSha256ByPath: {'assets/icon.png': _sha},
      releaseAssetRoots: ['assets/'],
    );

    expect(result.blockers, isEmpty);
    expect(result.attributionNotice, contains('Creator, source, and license.'));
  });

  test(
    'blocks conditional image in release path and omits its attribution',
    () {
      final result = validateAssetCompliance(
        manifest: _manifest(status: 'CONDITIONAL_REVIEW'),
        packagedImagePaths: {'assets/icon.png'},
        actualSha256ByPath: {'assets/icon.png': _sha},
        releaseAssetRoots: ['assets/'],
      );

      expect(result.blockers.join('\n'), contains('not APPROVED_FOR_APK'));
      expect(result.blockers.join('\n'), contains('apk_bundled is true'));
      expect(result.attributionNotice, isNot(contains('Creator, source')));
    },
  );

  test('blocks approval without evidence and checksum mismatch', () {
    final manifest = _manifest(sha: 'b' * 64);
    final asset = (manifest['assets'] as List).single as Map<String, dynamic>;
    asset.remove('approval_review');
    final result = validateAssetCompliance(
      manifest: manifest,
      packagedImagePaths: {'assets/icon.png'},
      actualSha256ByPath: {'assets/icon.png': _sha},
      releaseAssetRoots: ['assets/'],
    );

    expect(result.blockers.join('\n'), contains('sha256 mismatch'));
    expect(
      result.blockers.join('\n'),
      contains('approval lacks a valid independent review or explicit owner'),
    );
  });

  test('accepts a user-confirmed original project artwork attestation', () {
    final baseManifest = _manifest();
    final asset = <String, dynamic>{
      ...((baseManifest['assets'] as List).single as Map<String, dynamic>),
    }
      ..['asset_id'] = 'android-launcher-icon-mdpi'
      ..['audit_status'] = 'OWNER_ATTESTED_ORIGINAL_ARTWORK'
      ..['upstream_url'] = null
      ..['retrieved_from_url'] = null
      ..['attribution_required'] = false
      ..['attribution_text'] = ''
      ..['approval_review'] = {
        'reviewer': 'Project owner (explicit user confirmation)',
        'reviewed_at': '2026-12-17',
        'rights_basis': 'Owner confirms rights to original generated artwork.',
        'owner_attestation': 'Approved for APK distribution.',
        'evidence_refs': [
          'tool/generate_launcher_icons.dart',
          'android/app/src/main/res/mipmap-mdpi/ic_launcher.png',
        ],
      };
    final manifest = <String, dynamic>{
      'schema_version': 1,
      'policy': baseManifest['policy'],
      'assets': <Map<String, dynamic>>[asset],
    };

    final result = validateAssetCompliance(
      manifest: manifest,
      packagedImagePaths: {'assets/icon.png'},
      actualSha256ByPath: {'assets/icon.png': _sha},
      releaseAssetRoots: ['assets/'],
    );

    expect(result.blockers, isEmpty);
    expect(result.attributionNotice, contains('No approved bundled assets'));
    expect(asset['eligibility_status'], 'APPROVED_FOR_APK');
  });

  test('blocks Flutter asset roots that overlap the sandbox', () {
    final result = validateAssetCompliance(
      manifest: _manifest(status: 'CONDITIONAL_REVIEW', apkBundled: false),
      packagedImagePaths: const {},
      actualSha256ByPath: {'assets/icon.png': _sha},
      releaseAssetRoots: ['ml_data/'],
    );

    expect(result.blockers.join('\n'), contains('overlaps sandbox'));
  });

  test('reads Flutter asset directory entries from pubspec', () {
    const pubspec = '''
name: sample
dependencies:
  flutter:
    sdk: flutter
flutter:
  uses-material-design: true
  assets:
    - assets/photos/
    - "assets/logo.png"
  fonts:
    - family: Test
''';

    expect(flutterAssetPathsFromPubspec(pubspec), [
      'assets/photos',
      'assets/logo.png',
    ]);
  });

  test('finds and hashes image files embedded in release ZIP assets', () async {
    final temporaryDirectory = await Directory.current.createTemp(
      '.asset-compliance-test-',
    );
    try {
      final zip = Archive()
        ..addFile(ArchiveFile('photos/leaf.png', 3, [1, 2, 3]));
      final zipBytes = ZipEncoder().encode(zip);
      final zipFile = File(p.join(temporaryDirectory.path, 'fixture.zip'));
      await zipFile.writeAsBytes(zipBytes);
      final relativeRoot = p
          .relative(temporaryDirectory.path, from: Directory.current.path)
          .replaceAll(r'\', '/');
      final imagePath = '$relativeRoot/fixture.zip!/photos/leaf.png';

      final scan = await scanReleaseImages(
        [relativeRoot],
        imageExtensions: {'.png'},
      );

      expect(scan.blockers, isEmpty);
      expect(scan.imagePaths, contains(imagePath));
      expect(scan.imageHashes[imagePath], sha256.convert([1, 2, 3]).toString());
    } finally {
      await temporaryDirectory.delete(recursive: true);
    }
  });
}
