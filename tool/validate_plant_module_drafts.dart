import 'dart:convert';
import 'dart:io';

const _profileCatalogPath = 'assets/module_templates/plant_profiles.json';
const _draftsPath = 'modules/drafts';
const _expectedPlantIds = {
  'maize',
  'chili',
  'tomato',
  'shallot',
  'soybean',
  'potato',
  'cassava',
  'banana',
  'mango',
};
const _allowedReviewStatuses = {
  'pending',
  'in_review',
  'expert_reviewed',
  'changes_requested',
};
const _allowedGuideCategories = {
  'disease',
  'nutrition',
  'dailyCare',
  'growthRecovery',
  'prevention',
};
const _knowledgeKeys = [
  'sources',
  'diseases',
  'guides',
  'treatment_guides',
  'prevention_guides',
  'interactive_flows',
];

Future<void> main(List<String> arguments) async {
  final requireReleaseReady = arguments.contains('--release');
  final catalog = _readObject(File(_profileCatalogPath));
  final plants = catalog['plants'];
  if (plants is! List || plants.isEmpty) {
    throw const FormatException('Plant profile catalog must contain plants.');
  }

  final problems = <String>[];
  final blockers = <String>[];
  final seenPlantIds = <String>{};

  for (final value in plants) {
    if (value is! Map<String, dynamic>) {
      problems.add('Catalog contains a non-object plant profile.');
      continue;
    }
    final plantId = value['plant_id'];
    if (plantId is! String || plantId.isEmpty) {
      problems.add('Catalog profile is missing plant_id.');
      continue;
    }
    if (!seenPlantIds.add(plantId)) {
      problems.add('Duplicate plant_id: $plantId');
      continue;
    }

    _validateProfile(value, catalog, problems);
    final moduleDirectory = Directory(
      '$_draftsPath${Platform.pathSeparator}$plantId',
    );
    if (!moduleDirectory.existsSync()) {
      problems.add('$plantId: generated draft folder is missing.');
      continue;
    }
    _validateDraft(moduleDirectory, plantId, problems, blockers);
  }

  if (seenPlantIds.length != 9) {
    problems.add('Expected nine plant profiles; found ${seenPlantIds.length}.');
  }
  if (!seenPlantIds.containsAll(_expectedPlantIds) ||
      !_expectedPlantIds.containsAll(seenPlantIds)) {
    problems.add('Plant profiles must match the agreed nine-crop catalog.');
  }

  if (problems.isNotEmpty) {
    for (final problem in problems) {
      stderr.writeln('ERROR: $problem');
    }
  }
  stdout.writeln(
    'Validated ${seenPlantIds.length} draft profiles; '
    '${blockers.length} release blocker(s) remain.',
  );
  if (blockers.isNotEmpty) {
    stdout.writeln(
      'Draft status: not release-ready. Each guide needs traceable sources '
      'and expert review.',
    );
    for (final blocker in blockers.take(12)) {
      stdout.writeln('BLOCKED: $blocker');
    }
    if (blockers.length > 12) {
      stdout.writeln('... and ${blockers.length - 12} more blocker(s).');
    }
  }

  if (problems.isNotEmpty || (requireReleaseReady && blockers.isNotEmpty)) {
    exitCode = 1;
  }
}

List<String> validateGuideReadiness(
  String plantId,
  List<Map<String, dynamic>> guides,
  List<Map<String, dynamic>> sources,
) {
  final blockers = <String>[];
  _validateGuides(plantId, guides, sources, blockers);
  return blockers;
}

void _validateProfile(
  Map<String, dynamic> profile,
  Map<String, dynamic> catalog,
  List<String> problems,
) {
  final plantId = profile['plant_id'] as String;
  if (profile['display_name'] is! String ||
      (profile['display_name'] as String).isEmpty) {
    problems.add('$plantId: display_name is required.');
  }
  if (profile['candidate_conditions'] is! List ||
      (profile['candidate_conditions'] as List).isEmpty) {
    problems.add(
      '$plantId: add candidate conditions or explicitly review scope.',
    );
  }
  if (catalog['diagnosis_status'] != 'model_unavailable' ||
      catalog['model_status'] != 'model_unavailable' ||
      catalog['dataset_status'] != 'not_available' ||
      catalog['candidate_status'] != 'candidate_unverified') {
    problems.add('$plantId: model and dataset must remain unavailable.');
  }
  final features = catalog['supported_features'];
  if (features is! List || features.contains('diagnosis')) {
    problems.add('$plantId: draft profile must not enable diagnosis.');
  }
  final candidates = profile['candidate_conditions'];
  if (candidates is List) {
    final candidateIds = <String>{};
    for (final candidate in candidates) {
      if (candidate is! Map<String, dynamic> ||
          candidate['id'] is! String ||
          !candidateIds.add(candidate['id'] as String)) {
        problems.add('$plantId: candidate conditions need unique string IDs.');
      }
    }
  }
}

void _validateDraft(
  Directory moduleDirectory,
  String plantId,
  List<String> problems,
  List<String> blockers,
) {
  final manifestFile = File(
    '${moduleDirectory.path}${Platform.pathSeparator}manifest.template.json',
  );
  if (!manifestFile.existsSync()) {
    problems.add('$plantId: manifest.template.json is missing.');
    return;
  }
  final manifest = _readObject(manifestFile);
  final files = manifest['files'];
  if (manifest['template_only'] != true ||
      manifest.containsKey('model') ||
      files is! Map ||
      files.isNotEmpty ||
      manifest['diagnosis_status'] != 'model_unavailable' ||
      manifest['supported_features'] is! List ||
      (manifest['supported_features'] as List).contains('diagnosis') ||
      manifest['class_labels'] is! List ||
      (manifest['class_labels'] as List).isNotEmpty) {
    problems.add('$plantId: manifest template must be knowledge-only.');
  }

  final draftProfileFile = File(
    '${moduleDirectory.path}${Platform.pathSeparator}draft_profile.json',
  );
  Map<String, dynamic>? draftProfile;
  if (!draftProfileFile.existsSync()) {
    problems.add('$plantId: draft_profile.json is missing.');
  } else {
    draftProfile = _readObject(draftProfileFile);
    if (draftProfile['model_status'] != 'model_unavailable' ||
        draftProfile['dataset_status'] != 'not_available' ||
        draftProfile['diagnosis_status'] != 'model_unavailable') {
      problems.add(
        '$plantId: draft profile must keep model/dataset unavailable.',
      );
    }
    final candidateConditions = draftProfile['candidate_conditions'];
    if (candidateConditions is! List ||
        candidateConditions.any(
          (condition) =>
              condition is! Map<String, dynamic> ||
              condition['status'] != 'candidate_unverified',
        )) {
      problems.add('$plantId: candidate conditions must remain unverified.');
    }
  }

  final knowledgeBase = manifest['knowledge_base'];
  if (knowledgeBase is! Map<String, dynamic>) {
    problems.add('$plantId: knowledge_base map is missing.');
    return;
  }
  final documents = <String, Map<String, dynamic>>{};
  for (final key in _knowledgeKeys) {
    final relative = knowledgeBase[key];
    if (relative is! String) {
      problems.add('$plantId: knowledge_base.$key is missing.');
      continue;
    }
    if (!_isSafeRelativePath(relative)) {
      problems.add('$plantId: unsafe knowledge path: $relative.');
      continue;
    }
    final file = File(
      '${moduleDirectory.path}${Platform.pathSeparator}'
      '${relative.replaceAll('/', Platform.pathSeparator)}',
    );
    if (!file.existsSync()) {
      problems.add('$plantId: knowledge file is missing: $relative.');
      continue;
    }
    final document = _readObject(file);
    final items = document['items'];
    if (items is! List) {
      problems.add('$plantId: $relative must contain an items array.');
      continue;
    }
    documents[key] = document;
  }

  final sourceItems = documents['sources']?['items'];
  final sources = sourceItems is List ? sourceItems : const <dynamic>[];
  for (final key in ['guides', 'treatment_guides', 'prevention_guides']) {
    final guides = documents[key]?['items'];
    if (guides is List) {
      _validateGuides(plantId, guides, sources, blockers);
    }
  }

  final expectedCategories = draftProfile?['required_guide_categories'];
  final guideItems = documents['guides']?['items'];
  if (expectedCategories is List && guideItems is List) {
    final actualCategories = guideItems
        .whereType<Map<String, dynamic>>()
        .map((guide) => guide['category'])
        .toSet();
    for (final category in expectedCategories) {
      if (!actualCategories.contains(category)) {
        problems.add('$plantId: missing required guide category $category.');
      }
    }
  }
}

void _validateGuides(
  String plantId,
  List<dynamic> guides,
  List<dynamic> rawSources,
  List<String> blockers,
) {
  final sources = <String, Map<String, dynamic>>{};
  for (final value in rawSources) {
    if (value is Map<String, dynamic> && value['id'] is String) {
      final id = value['id'] as String;
      if (sources.containsKey(id)) {
        blockers.add('$plantId: duplicate source id "$id".');
      } else {
        sources[id] = value;
      }
    }
  }

  for (final value in guides) {
    if (value is! Map<String, dynamic>) {
      blockers.add('$plantId: guide record must be a JSON object.');
      continue;
    }
    final guideId = value['guide_id'] as String? ?? '<missing guide_id>';
    final title = value['title'] as String? ?? '';
    if (guideId == '<missing guide_id>' ||
        title.trim().isEmpty ||
        title.startsWith('[TODO]')) {
      blockers.add('$plantId/$guideId: add a final guide_id and title.');
    }
    if (!_allowedGuideCategories.contains(value['category'])) {
      blockers.add('$plantId/$guideId: set a supported guide category.');
    }
    final description = value['description'] as String? ?? '';
    final steps = value['steps'];
    if (description.trim().isEmpty && (steps is! List || steps.isEmpty)) {
      blockers.add('$plantId/$guideId: add reviewed guide content.');
    }
    final sourceIds = value['source_ids'];
    if (sourceIds is! List || sourceIds.isEmpty) {
      blockers.add('$plantId/$guideId: add at least one source_id.');
    } else {
      for (final sourceId in sourceIds) {
        final source = sourceId is String ? sources[sourceId] : null;
        if (source == null || !_hasTraceableSource(source)) {
          blockers.add(
            '$plantId/$guideId: source "$sourceId" is missing, unverified, '
            'or not traceable.',
          );
        }
      }
    }

    if (value['source_status'] != 'verified' ||
        DateTime.tryParse(value['last_verified_at'] as String? ?? '') == null) {
      blockers.add(
        '$plantId/$guideId: source content needs verification and '
        'last_verified_at.',
      );
    }

    final status = value['expert_review_status'];
    if (!_allowedReviewStatuses.contains(status)) {
      blockers.add('$plantId/$guideId: set expert_review_status.');
    } else if (status != 'expert_reviewed') {
      blockers.add(
        '$plantId/$guideId: expert review is $status, not complete.',
      );
    } else if ((value['expert_reviewer'] as String? ?? '').trim().isEmpty ||
        (value['expert_reviewer_role'] as String? ?? '').trim().isEmpty ||
        DateTime.tryParse(value['reviewed_at'] as String? ?? '') == null) {
      blockers.add(
        '$plantId/$guideId: expert review needs reviewer, role/credential, and reviewed_at.',
      );
    }
  }
}

bool _hasTraceableSource(Map<String, dynamic> source) {
  final title = source['title'];
  final organization = source['organization'];
  final rawUrl = source['url'];
  final lastVerifiedAt = DateTime.tryParse(
    source['last_verified_at'] as String? ?? '',
  );
  if (title is! String ||
      title.trim().isEmpty ||
      organization is! String ||
      organization.trim().isEmpty ||
      rawUrl is! String ||
      rawUrl.trim().isEmpty ||
      source['source_status'] != 'verified' ||
      lastVerifiedAt == null ||
      rawUrl.contains('TODO') ||
      rawUrl.contains('example.com')) {
    return false;
  }
  final uri = Uri.tryParse(rawUrl);
  final host = uri?.host.toLowerCase() ?? '';
  return uri != null &&
      (uri.scheme == 'https' || uri.scheme == 'http') &&
      host.isNotEmpty &&
      host != 'example.com' &&
      host != 'example.org' &&
      host != 'example.net' &&
      !host.endsWith('.example');
}

bool _isSafeRelativePath(String path) {
  if (path.isEmpty ||
      path.startsWith('/') ||
      path.contains(r'\') ||
      path.contains(':')) {
    return false;
  }
  return path
      .split('/')
      .every((part) => part.isNotEmpty && part != '.' && part != '..');
}

Map<String, dynamic> _readObject(File file) {
  final decoded = jsonDecode(file.readAsStringSync());
  if (decoded is! Map<String, dynamic>) {
    throw FormatException('${file.path} must contain a JSON object.');
  }
  return decoded;
}
