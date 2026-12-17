import 'dart:convert';
import 'dart:io';

const _profilesPath = 'assets/module_templates/plant_profiles.json';
const _knowledgeTemplatePath =
    'assets/module_templates/knowledge_bundle.template.json';
const _outputPath = 'modules/drafts';
const _encoder = JsonEncoder.withIndent('  ');

Future<void> main() async {
  final profiles = _readJson(_profilesPath);
  final knowledgeTemplate = _readJson(_knowledgeTemplatePath);
  final plants = profiles['plants'];
  if (plants is! List || plants.isEmpty) {
    throw const FormatException('Plant profile catalog must contain plants.');
  }

  final outputRoot = Directory(_outputPath);
  for (final rawPlant in plants) {
    if (rawPlant is! Map<String, dynamic>) {
      throw const FormatException('Every plant profile must be an object.');
    }
    final plantId = rawPlant['plant_id'];
    if (plantId is! String || plantId.isEmpty) {
      throw const FormatException('Plant profile is missing plant_id.');
    }

    final moduleDirectory = Directory(
      '${outputRoot.path}${Platform.pathSeparator}$plantId',
    );
    if (await moduleDirectory.exists()) {
      throw FileSystemException(
        'Draft already exists; refusing to overwrite user content.',
        moduleDirectory.path,
      );
    }

    final knowledgeDirectory = Directory(
      '${moduleDirectory.path}${Platform.pathSeparator}knowledge',
    );
    await knowledgeDirectory.create(recursive: true);

    final profile = <String, dynamic>{
      ...rawPlant,
      'template_version': profiles['template_version'],
      'diagnosis_status': profiles['diagnosis_status'],
      'model_status': profiles['model_status'],
      'dataset_status': profiles['dataset_status'],
      'supported_features': profiles['supported_features'],
      'required_guide_categories': profiles['required_guide_categories'],
      'content_status': 'draft',
      'candidate_conditions': (rawPlant['candidate_conditions'] as List)
          .map(
            (condition) => {
              ...(condition as Map<String, dynamic>),
              'status': 'candidate_unverified',
            },
          )
          .toList(growable: false),
    };
    await _writeJson(
      '${moduleDirectory.path}${Platform.pathSeparator}draft_profile.json',
      profile,
    );

    final knowledgeBase = <String, String>{
      'sources': 'knowledge/sources.json',
      'diseases': 'knowledge/diseases.json',
      'guides': 'knowledge/guides.json',
      'treatment_guides': 'knowledge/treatment_guides.json',
      'prevention_guides': 'knowledge/prevention_guides.json',
      'interactive_flows': 'knowledge/interactive_flows.json',
    };
    await _writeJson(
      '${moduleDirectory.path}${Platform.pathSeparator}manifest.template.json',
      {
        'template_only': true,
        'module_schema_version': profiles['module_schema_version'],
        'module_id': rawPlant['module_id'],
        'module_name': '${rawPlant['display_name']} Knowledge Draft',
        'version': '0.1.0-draft',
        'minimum_app_version': 'TODO',
        'plant_id': plantId,
        'plant_name': rawPlant['display_name'],
        'publisher': {'id': 'TODO', 'name': 'TODO', 'key_id': 'TODO'},
        'is_mock': false,
        'license': {'name': 'TODO'},
        'diagnosis_status': profiles['diagnosis_status'],
        'supported_features': profiles['supported_features'],
        'class_labels': [],
        'knowledge_base': knowledgeBase,
        'files': <String, String>{},
        'references': <Object>[],
      },
    );

    final bundle = _replacePlantId(knowledgeTemplate, plantId);
    for (final entry in knowledgeBase.entries) {
      final name = entry.key;
      final fileName = entry.value.split('/').last;
      await _writeJson(
        '${knowledgeDirectory.path}${Platform.pathSeparator}$fileName',
        bundle[name] as Map<String, dynamic>,
      );
    }
  }

  stdout.writeln(
    'Generated ${plants.length} draft modules under $_outputPath.',
  );
}

Map<String, dynamic> _readJson(String path) {
  final decoded = jsonDecode(File(path).readAsStringSync());
  if (decoded is! Map<String, dynamic>) {
    throw FormatException('$path must contain a JSON object.');
  }
  return decoded;
}

Future<void> _writeJson(String path, Object value) async {
  await File(path).writeAsString('${_encoder.convert(value)}\n');
}

Map<String, dynamic> _replacePlantId(
  Map<String, dynamic> template,
  String plantId,
) {
  final result = <String, dynamic>{};
  for (final entry in template.entries) {
    final value = entry.value;
    if (value is Map<String, dynamic>) {
      result[entry.key] = _replacePlantId(value, plantId);
    } else if (value is List) {
      result[entry.key] = value
          .map(
            (item) => item is Map<String, dynamic>
                ? _replacePlantId(item, plantId)
                : item is String
                ? item.replaceAll('{{plant_id}}', plantId)
                : item,
          )
          .toList(growable: false);
    } else if (value is String) {
      result[entry.key] = value.replaceAll('{{plant_id}}', plantId);
    } else {
      result[entry.key] = value;
    }
  }
  return result;
}
