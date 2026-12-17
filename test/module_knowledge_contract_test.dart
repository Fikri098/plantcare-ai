import 'package:flutter_test/flutter_test.dart';

import 'package:plantcare_ai/data/models/enums.dart';
import 'package:plantcare_ai/data/models/plant_guide.dart';
import 'package:plantcare_ai/modules/knowledge/disease_info.dart';
import 'package:plantcare_ai/modules/manifest/module_manifest.dart';

void main() {
  test('knowledge-only manifest needs no model or diagnosis labels', () {
    final manifest = ModuleManifest.fromJson({
      'module_schema_version': 1,
      'module_id': 'org.plantcare.rice.knowledge',
      'module_name': 'Padi Knowledge',
      'version': '0.2.0',
      'minimum_app_version': '1.0.0',
      'plant_id': 'rice',
      'plant_name': 'Padi',
      'publisher': {
        'id': 'org.plantcare',
        'name': 'PlantCare',
        'key_id': 'publisher-key',
      },
      'is_mock': false,
      'license': {'name': 'CC-BY-4.0'},
      'diagnosis_status': 'model_unavailable',
      'supported_features': ['guides', 'assistant'],
      'class_labels': [],
      'knowledge_base': {'diseases': 'knowledge/diseases.json'},
      'files': {'knowledge/diseases.json': 'a' * 64},
    });

    expect(manifest.model, isNull);
    expect(manifest.classCount, 0);
    expect(manifest.supportsDiagnosis, isFalse);
  });

  test('diagnosis manifest still requires model and class labels', () {
    expect(
      () => ModuleManifest.fromJson({
        'module_schema_version': 1,
        'module_id': 'org.plantcare.rice',
        'module_name': 'Padi',
        'version': '1.0.0',
        'minimum_app_version': '1.0.0',
        'plant_id': 'rice',
        'plant_name': 'Padi',
        'publisher': {
          'id': 'org.plantcare',
          'name': 'PlantCare',
          'key_id': 'publisher-key',
        },
        'is_mock': false,
        'license': {'name': 'CC-BY-4.0'},
        'supported_features': ['diagnosis'],
        'files': {'model/model.tflite': 'a' * 64},
      }),
      throwsA(isA<Exception>()),
    );
  });

  test('knowledge document selects classes before varieties', () {
    final document = ModuleKnowledgeDocument.fromJsonString('''
      {
        "varieties": [{"id": "inpari"}],
        "classes": [{"id": "blast", "visible_symptoms": ["bercak"]}]
      }
    ''');

    expect(document.items, hasLength(1));
    expect(document.items.single['id'], 'blast');
  });

  test('canonical items document exposes shared metadata', () {
    final document = ModuleKnowledgeDocument.fromJsonString('''
      {
        "metadata": {"source_status": "unverified"},
        "items": [{"id": "blast"}]
      }
    ''');

    expect(document.items.single['id'], 'blast');
    expect(document.metadata['source_status'], 'unverified');
  });

  test('rice disease aliases and source ids map to normalized knowledge', () {
    const source = GuideSource(
      id: 'src-1',
      title: 'Panduan resmi',
      organization: 'Instansi',
      url: 'https://example.test',
    );
    final disease = DiseaseInfo.fromJson(
      {
        'class_id': 'blast',
        'name': ' blas ',
        'visible_symptoms': ['bercak'],
        'probable_causes': ['patogen'],
        'recommended_guide_ids': ['guide-1'],
        'source_ids': ['src-1'],
        'verification_status': 'unverified',
        'verified_at': '2026-01-01',
      },
      sourceIndex: {'src-1': source},
    );

    expect(disease.id, 'blast');
    expect(disease.displayName, ' blas ');
    expect(disease.symptoms, ['bercak']);
    expect(disease.causes, ['patogen']);
    expect(disease.guideIds, ['guide-1']);
    expect(disease.references.single.id, 'src-1');
    expect(disease.lastVerifiedAt, '2026-01-01');
  });

  test(
    'rice guide aliases normalize category, materials, stage and references',
    () {
      const source = GuideSource(
        id: 'src-1',
        title: 'Panduan resmi',
        organization: 'Instansi',
      );
      final guide = PlantGuide.fromModuleJson(
        {
          'guide_id': 'guide-1',
          'title': 'Penanganan awal',
          'category': 'initial_disease_management',
          'growth_stage': 'vegetatif',
          'target_condition': 'gejala awal',
          'symptoms_or_cause': ['bercak'],
          'tools_or_materials': ['alat'],
          'source_ids': ['src-1'],
          'verification_status': 'unverified',
          'verified_at': '2026-01-01',
          'expert_review_status': 'in_review',
          'expert_reviewer': 'Reviewer A',
          'expert_reviewer_role': 'Ahli proteksi tanaman',
          'reviewed_at': '2026-01-02',
        },
        moduleId: 'rice',
        plantId: 'rice',
        plantName: 'Padi',
        isMock: false,
        defaultCategory: GuideCategory.dailyCare,
        sourceIndex: {'src-1': source},
      );

      expect(guide.category, GuideCategory.disease);
      expect(guide.applicableGrowthStage, 'vegetatif');
      expect(guide.targetConditions, ['gejala awal']);
      expect(guide.symptoms, ['bercak']);
      expect(guide.materials, ['alat']);
      expect(guide.references.single.id, 'src-1');
      expect(guide.lastVerifiedAt, '2026-01-01');
      expect(guide.expertReviewStatus, 'in_review');
      expect(guide.expertReviewStatusLabel, 'Sedang ditinjau ahli');
      expect(guide.reviewer, 'Reviewer A');
      expect(guide.expertReviewerRole, 'Ahli proteksi tanaman');
      expect(guide.expertReviewedAt, '2026-01-02');
      expect(guide.toContentJson()['expert_review_status'], 'in_review');
    },
  );

  test('interactive flow resolves outcomes and outcome_id links', () {
    final flow = InteractiveFlow.fromJson({
      'flow_id': 'rice-check',
      'start_node_id': 'q1',
      'nodes': [
        {
          'node_id': 'q1',
          'type': 'question',
          'question': 'Ada gejala?',
          'options': [
            {'option_id': 'yes', 'label': 'Ya', 'outcome_id': 'inspect'},
          ],
        },
      ],
      'outcomes': {
        'inspect': {
          'title': 'Periksa lebih lanjut',
          'next_action_note': 'Pantau dan cocokkan gejalanya.',
          'recommended_guide_ids': ['guide-1'],
          'suspected_class_id': 'blast',
        },
      },
    });

    expect(flow.id, 'rice-check');
    expect(flow.isComplete(), isTrue);
    expect(flow.nodes['q1']?.options.single.nextNodeId, 'inspect');
    expect(flow.nodes['inspect']?.resultBody, 'Pantau dan cocokkan gejalanya.');
    expect(flow.nodes['inspect']?.guideIds, ['guide-1']);
    expect(flow.nodes['inspect']?.suspectedClassId, 'blast');
  });
}
