import 'package:flutter_test/flutter_test.dart';

import '../tool/validate_plant_module_drafts.dart';

void main() {
  const source = {
    'id': 'official-guide',
    'title': 'Agriculture source',
    'organization': 'Food and Agriculture Organization',
    'url': 'https://www.fao.org/',
    'source_status': 'verified',
    'last_verified_at': '2026-12-01',
  };
  const reviewedGuide = {
    'guide_id': 'maize-care',
    'title': 'Maize care guidance',
    'category': 'dailyCare',
    'description': 'Reviewed care instructions.',
    'steps': ['Follow the verified recommendations.'],
    'source_ids': ['official-guide'],
    'source_status': 'verified',
    'last_verified_at': '2026-12-01',
    'expert_review_status': 'expert_reviewed',
    'expert_reviewer': 'Reviewer name',
    'expert_reviewer_role': 'Agronomist',
    'reviewed_at': '2026-12-01',
  };

  test(
    'release readiness accepts traceable source and recorded expert review',
    () {
      expect(
        validateGuideReadiness('maize', [reviewedGuide], [source]),
        isEmpty,
      );
    },
  );

  test('release readiness blocks missing sources and pending review', () {
    final blockers = validateGuideReadiness(
      'maize',
      [
        {
          ...reviewedGuide,
          'source_ids': <String>[],
          'expert_review_status': 'pending',
        },
      ],
      [source],
    );

    expect(blockers, hasLength(2));
    expect(blockers.join('\n'), contains('source_id'));
    expect(blockers.join('\n'), contains('expert review is pending'));
  });

  test('release readiness rejects untraceable source URLs', () {
    final blockers = validateGuideReadiness(
      'maize',
      [reviewedGuide],
      [
        {...source, 'url': 'TODO'},
      ],
    );

    expect(blockers, hasLength(1));
    expect(blockers.single, contains('not traceable'));
  });

  test('release readiness blocks sources not verified against full text', () {
    final blockers = validateGuideReadiness(
      'maize',
      [reviewedGuide],
      [
        {
          ...source,
          'source_status': 'metadata_checked_full_text_pending',
          'last_verified_at': '',
        },
      ],
    );

    expect(blockers, hasLength(1));
    expect(blockers.single, contains('not traceable'));
  });

  test('release readiness blocks a guide with pending source verification', () {
    final blockers = validateGuideReadiness(
      'maize',
      [
        {
          ...reviewedGuide,
          'source_status': 'unverified',
          'last_verified_at': '',
        },
      ],
      [source],
    );

    expect(blockers, hasLength(1));
    expect(blockers.single, contains('source content needs verification'));
  });
}
