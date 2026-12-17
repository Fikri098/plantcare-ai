import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:plantcare_ai/core/errors/app_exception.dart';
import 'package:plantcare_ai/core/security/checksum.dart';
import 'package:plantcare_ai/core/security/module_signature.dart';
import 'package:plantcare_ai/modules/validation/module_validator.dart';

void main() {
  late Directory fixtureDirectory;
  late List<int> knowledgeBytes;
  late List<int> unrelatedBytes;

  setUp(() async {
    fixtureDirectory = await Directory.systemTemp.createTemp(
      'plantcare-module-validator-',
    );
    final knowledgeFile = File(
      '${fixtureDirectory.path}${Platform.pathSeparator}knowledge'
      '${Platform.pathSeparator}guides.json',
    );
    await knowledgeFile.parent.create(recursive: true);
    knowledgeBytes = utf8.encode('{"schema_version":1,"items":[]}');
    unrelatedBytes = utf8.encode('unrelated');
    await knowledgeFile.writeAsBytes(knowledgeBytes);
    await File('${fixtureDirectory.path}${Platform.pathSeparator}unrelated.txt')
        .writeAsBytes(unrelatedBytes);
  });

  tearDown(() async {
    if (await fixtureDirectory.exists()) {
      await fixtureDirectory.delete(recursive: true);
    }
  });

  Future<ModuleValidationResult> validate(List<int> manifestBytes) {
    return const ModuleValidator(appVersion: '1.0.0').validateDirectory(
      directory: fixtureDirectory,
      manifestBytes: Uint8List.fromList(manifestBytes),
      signatureEnvelope: null,
      signatureVerifier: ModuleSignatureVerifier(const {}),
    );
  }

  List<int> manifestBytes({required Map<String, String> checksums}) {
    return utf8.encode(
      jsonEncode({
        'module_schema_version': 1,
        'module_id': 'test.module',
        'module_name': 'Test module',
        'version': '1.0.0',
        'minimum_app_version': '1.0.0',
        'plant_id': 'test-plant',
        'plant_name': 'Tanaman Uji',
        'publisher': {
          'id': 'test-publisher',
          'name': 'Test Publisher',
          'key_id': 'test-key',
        },
        'is_mock': true,
        'license': {'name': 'Test'},
        'diagnosis_status': 'model_unavailable',
        'supported_features': ['guides'],
        'class_labels': [],
        'knowledge_base': {'guides': 'knowledge/guides.json'},
        'files': checksums,
      }),
    );
  }

  test(
    'rejects knowledge files missing from the manifest checksum map',
    () async {
      final bytes = manifestBytes(
        checksums: {'unrelated.txt': Checksum.ofBytes(unrelatedBytes)},
      );

      await expectLater(
        validate(bytes),
        throwsA(
          isA<AppException>().having(
            (error) => error.code,
            'code',
            AppErrorCodes.integrity,
          ),
        ),
      );
    },
  );

  test('accepts knowledge files covered by manifest checksums', () async {
    final bytes = manifestBytes(
      checksums: {
        'unrelated.txt': Checksum.ofBytes(unrelatedBytes),
        'knowledge/guides.json': Checksum.ofBytes(knowledgeBytes),
      },
    );

    final result = await validate(bytes);

    expect(result.verifiedFiles, contains('knowledge/guides.json'));
  });
}
