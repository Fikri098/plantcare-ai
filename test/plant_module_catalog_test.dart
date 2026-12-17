import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:plantcare_ai/modules/catalog/draft_template_archive_service.dart';
import 'package:plantcare_ai/modules/catalog/module_catalog.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Map<String, dynamic> profile({
    List<String> features = const ['guides'],
    String modelStatus = 'model_unavailable',
    String datasetStatus = 'not_available',
    String candidateStatus = 'candidate_unverified',
  }) => {
    'template_version': 1,
    'model_status': modelStatus,
    'dataset_status': datasetStatus,
    'candidate_status': candidateStatus,
    'diagnosis_status': 'model_unavailable',
    'supported_features': features,
    'plants': [
      {
        'plant_id': 'maize',
        'module_id': 'org.plantcare.maize',
        'display_name': 'Jagung',
        'scientific_name': 'Zea mays',
        'candidate_conditions': [
          {'id': 'maize_blight', 'display_name': 'Hawar daun'},
        ],
      },
    ],
  };

  test('draft profile loads candidate crops without enabling diagnosis', () {
    final catalog = PlantModuleDraftCatalog.fromJsonString(
      jsonEncode(profile()),
    );

    expect(catalog.entries, hasLength(1));
    expect(catalog.entries.single.displayName, 'Jagung');
    expect(catalog.entries.single.candidateCount, 1);
    expect(catalog.entries.single.modelStatus, 'model_unavailable');
  });

  test('bundled catalog exposes all nine crops with corn first', () async {
    final source = await rootBundle.loadString(
      'assets/module_templates/plant_profiles.json',
    );
    final catalog = PlantModuleDraftCatalog.fromJsonString(source);

    expect(catalog.entries, hasLength(9));
    expect(catalog.entries.first.plantId, 'maize');
    expect(
      catalog.entries.every(
        (entry) => entry.modelStatus == 'model_unavailable',
      ),
      isTrue,
    );
  });

  test(
    'all crop guides link to a source and remain pending expert review',
    () async {
      final catalogSource = await rootBundle.loadString(
        'assets/module_templates/plant_profiles.json',
      );
      final plants =
          (jsonDecode(catalogSource) as Map<String, dynamic>)['plants']
              as List<dynamic>;
      const requiredCategories = {
        'disease',
        'nutrition',
        'dailyCare',
        'growthRecovery',
        'prevention',
      };

      for (final plant in plants.cast<Map<String, dynamic>>()) {
        final plantId = plant['plant_id'] as String;
        final sourcesJson = await rootBundle.loadString(
          'modules/drafts/$plantId/knowledge/sources.json',
        );
        final guidesJson = await rootBundle.loadString(
          'modules/drafts/$plantId/knowledge/guides.json',
        );
        final sources =
            (jsonDecode(sourcesJson) as Map<String, dynamic>)['items']
                as List<dynamic>;
        final guides =
            (jsonDecode(guidesJson) as Map<String, dynamic>)['items']
                as List<dynamic>;
        final sourceIds = sources
            .cast<Map<String, dynamic>>()
            .map((source) => source['id'])
            .toSet();

        expect(guides, hasLength(requiredCategories.length), reason: plantId);
        expect(
          guides
              .map((guide) => (guide as Map<String, dynamic>)['category'])
              .toSet(),
          requiredCategories,
          reason: plantId,
        );
        for (final guide in guides.cast<Map<String, dynamic>>()) {
          expect(guide['source_ids'], isNotEmpty, reason: plantId);
          expect(
            (guide['source_ids'] as List).every(sourceIds.contains),
            isTrue,
            reason: plantId,
          );
          expect(guide['source_status'], 'unverified', reason: plantId);
          expect(guide['expert_review_status'], 'pending', reason: plantId);
        }
      }
    },
  );

  test(
    'downloadable corn archive contains the non-installable template files',
    () async {
      final bytes = await DraftTemplateArchiveService().createArchive('maize');
      final archive = ZipDecoder().decodeBytes(bytes);
      final names = archive.files.map((file) => file.name).toSet();

      expect(names, contains('maize/README.md'));
      expect(names, contains('maize/manifest.template.json'));
      expect(names, contains('maize/knowledge/guides.json'));
      expect(names, isNot(contains('maize/manifest.json')));
    },
  );

  test(
    'draft profile rejects a diagnosis feature before model availability',
    () {
      expect(
        () => PlantModuleDraftCatalog.fromJsonString(
          jsonEncode(profile(features: ['guides', 'diagnosis'])),
        ),
        throwsA(isA<Exception>()),
      );
    },
  );

  test('draft profile rejects candidate conditions not marked unverified', () {
    final invalid = profile();
    ((invalid['plants'] as List).single
        as Map<String, dynamic>)['candidate_conditions'] = [
      {'id': 'maize_blight', 'status': 'verified'},
    ];

    expect(
      () => PlantModuleDraftCatalog.fromJsonString(jsonEncode(invalid)),
      throwsA(isA<Exception>()),
    );
  });
}
