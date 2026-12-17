import 'dart:convert';
import 'dart:io';

import 'package:plantcare_ai/ai/evaluation/classification_evaluator.dart';
import 'package:plantcare_ai/core/security/checksum.dart';
import 'package:plantcare_ai/core/security/safe_paths.dart';

Future<void> main(List<String> args) async {
  if (args.contains('--help')) {
    _printUsage();
    return;
  }

  final options = _parseOptions(args);
  final manifestFile = File(_requiredOption(options, '--manifest'));
  final labelsFile = File(_requiredOption(options, '--labels'));
  final predictionsFile = File(_requiredOption(options, '--predictions'));
  final threshold = double.tryParse(_requiredOption(options, '--threshold'));
  if (threshold == null) {
    throw const FormatException('--threshold must be a number from 0 to 1.');
  }

  final manifest = _readEvaluationManifest(
    await manifestFile.readAsBytes(),
    manifestFile.path,
  );
  final modelFilePath = SafePaths.resolveWithin(
    manifestFile.parent.path,
    manifest.modelPath,
  );
  final modelFile = File(modelFilePath);
  if (!await modelFile.exists()) {
    throw FormatException('Model file does not exist: ${manifest.modelPath}');
  }
  final modelChecksum = await Checksum.ofFile(modelFile);
  if (modelChecksum.toLowerCase() != manifest.modelChecksum.toLowerCase()) {
    throw const FormatException(
      'Model file SHA-256 does not match the manifest checksum.',
    );
  }

  final labels = await _readGroundTruth(labelsFile);
  final predictionBundle = _decodeObject(
    await predictionsFile.readAsBytes(),
    predictionsFile.path,
  );
  _validatePredictionMetadata(predictionBundle, manifest);
  final predictions = _readPredictions(predictionBundle);

  final labelIds = labels.map((label) => label.sampleId).toSet();
  final predictionIds = predictions.map((sample) => sample.sampleId).toSet();
  if (labelIds.length != predictions.length ||
      !labelIds.containsAll(predictionIds) ||
      !predictionIds.containsAll(labelIds)) {
    throw const FormatException(
      'Ground-truth dan prediksi harus memiliki sample_id yang sama persis.',
    );
  }

  final labelBySampleId = {for (final label in labels) label.sampleId: label};
  final samples = predictions
      .map(
        (prediction) => EvaluationSample(
          sampleId: prediction.sampleId,
          actualLabelId: labelBySampleId[prediction.sampleId]!.classId,
          predictedLabelId: prediction.predictedLabelId,
          confidence: prediction.confidence,
        ),
      )
      .toList(growable: false);

  final report = const ClassificationEvaluator().evaluate(
    labels: manifest.labels,
    samples: samples,
    confidenceThreshold: threshold,
  );

  stdout.writeln(
    const JsonEncoder.withIndent('  ').convert({
      'module_id': manifest.moduleId,
      'module_version': manifest.moduleVersion,
      'model_version': manifest.modelVersion,
      'model_sha256': modelChecksum,
      'engine_id': predictionBundle['engine_id'],
      'report': report.toJson(),
    }),
  );
}

void _printUsage() {
  stdout.writeln(
    'Usage: dart run tool/evaluate_rice_model.dart '
    '--manifest <manifest.json> --labels <labels.json> '
    '--predictions <predictions.json> --threshold <0..1>',
  );
  stdout.writeln(
    'Predictions must come from a real, non-MOCK inference engine.',
  );
}

Map<String, String> _parseOptions(List<String> args) {
  const supported = {'--manifest', '--labels', '--predictions', '--threshold'};
  final options = <String, String>{};
  for (var index = 0; index < args.length; index += 2) {
    final name = args[index];
    if (!supported.contains(name) || index + 1 >= args.length) {
      throw FormatException('Invalid option or missing value: $name');
    }
    if (options.containsKey(name)) {
      throw FormatException('Option specified more than once: $name');
    }
    options[name] = args[index + 1];
  }
  return options;
}

String _requiredOption(Map<String, String> options, String name) {
  final value = options[name];
  if (value == null || value.trim().isEmpty) {
    throw FormatException('Required option is missing: $name');
  }
  return value;
}

Future<List<_GroundTruthLabel>> _readGroundTruth(File file) async {
  final decoded = jsonDecode(await file.readAsString());
  if (decoded is! List) {
    throw FormatException('${file.path} must contain a JSON array.');
  }
  final baseDirectory = file.parent.path;
  final labels = <_GroundTruthLabel>[];
  final seenSampleIds = <String>{};
  for (final value in decoded) {
    if (value is! Map<String, dynamic>) {
      throw FormatException(
        'Each ground-truth row in ${file.path} must be an object.',
      );
    }
    final sampleId = _requiredString(value, 'sample_id', file.path);
    final imagePath = _requiredString(value, 'image_path', file.path);
    final classId = _requiredString(value, 'class_id', file.path);
    if (!seenSampleIds.add(sampleId)) {
      throw FormatException('Duplicate sample_id in ${file.path}: $sampleId');
    }
    final resolvedImagePath = SafePaths.resolveWithin(baseDirectory, imagePath);
    if (!await File(resolvedImagePath).exists()) {
      throw FormatException('Test image does not exist: $imagePath');
    }
    labels.add(_GroundTruthLabel(sampleId: sampleId, classId: classId));
  }
  if (labels.isEmpty) {
    throw FormatException('${file.path} must contain at least one test image.');
  }
  return labels;
}

List<_Prediction> _readPredictions(Map<String, dynamic> bundle) {
  final rows = bundle['predictions'];
  if (rows is! List || rows.isEmpty) {
    throw const FormatException('predictions must be a non-empty JSON array.');
  }
  final predictions = <_Prediction>[];
  final seenSampleIds = <String>{};
  for (final value in rows) {
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Each prediction must be a JSON object.');
    }
    final sampleId = _requiredString(value, 'sample_id', 'predictions');
    if (!seenSampleIds.add(sampleId)) {
      throw FormatException('Duplicate prediction sample_id: $sampleId');
    }
    final predictedLabelId = value['predicted_label_id'];
    if (predictedLabelId != null && predictedLabelId is! String) {
      throw const FormatException(
        'predicted_label_id must be a class id or null.',
      );
    }
    final confidence = value['confidence'];
    if (confidence is! num) {
      throw const FormatException('confidence must be a number.');
    }
    predictions.add(
      _Prediction(
        sampleId: sampleId,
        predictedLabelId: predictedLabelId as String?,
        confidence: confidence.toDouble(),
      ),
    );
  }
  return predictions;
}

Map<String, dynamic> _decodeObject(List<int> bytes, String source) {
  final decoded = jsonDecode(utf8.decode(bytes));
  if (decoded is! Map<String, dynamic>) {
    throw FormatException('$source must contain a JSON object.');
  }
  return decoded;
}

void _validatePredictionMetadata(
  Map<String, dynamic> bundle,
  _EvaluationManifest manifest,
) {
  if (bundle['module_id'] != manifest.moduleId ||
      bundle['module_version'] != manifest.moduleVersion ||
      bundle['model_version'] != manifest.modelVersion) {
    throw const FormatException(
      'Prediction metadata must match module and model versions in manifest.',
    );
  }
  final engineId = bundle['engine_id'];
  if (engineId is! String ||
      engineId.trim().isEmpty ||
      engineId.toLowerCase() == 'mock' ||
      bundle['is_mock'] != false) {
    throw const FormatException(
      'Predictions must identify a real, non-MOCK inference engine.',
    );
  }
}

_EvaluationManifest _readEvaluationManifest(List<int> bytes, String source) {
  final manifest = _decodeObject(bytes, source);
  if ((manifest['is_mock'] != null && manifest['is_mock'] is! bool) ||
      manifest['is_mock'] == true ||
      manifest['diagnosis_status'] != 'available' ||
      manifest['supported_features'] is! List ||
      !(manifest['supported_features'] as List).contains('diagnosis')) {
    throw const FormatException(
      'Evaluation requires a non-MOCK diagnosis module manifest.',
    );
  }

  final model = manifest['model'];
  if (model is! Map<String, dynamic>) {
    throw const FormatException('Manifest must declare a diagnosis model.');
  }
  final modelPath = _requiredString(model, 'path', source);
  final modelVersion = _requiredString(model, 'version', source);
  final output = model['output'];
  if (output is! Map<String, dynamic> || output['class_count'] is! int) {
    throw const FormatException(
      'Manifest model output must declare an integer class_count.',
    );
  }
  if (!SafePaths.isSafeArchiveEntry(modelPath)) {
    throw FormatException('Unsafe model path in manifest: $modelPath');
  }

  final files = manifest['files'];
  if (files is! Map<String, dynamic> || files[modelPath] is! String) {
    throw const FormatException(
      'Manifest must declare the model file SHA-256 checksum.',
    );
  }
  final modelChecksum = files[modelPath] as String;
  if (!RegExp(r'^[a-fA-F0-9]{64}$').hasMatch(modelChecksum)) {
    throw const FormatException(
      'Manifest model checksum must be a 64-character SHA-256 hex string.',
    );
  }

  final rawLabels = manifest['class_labels'];
  if (rawLabels is! List || rawLabels.isEmpty) {
    throw const FormatException(
      'Manifest must declare at least one model class label.',
    );
  }
  final labels = <EvaluationLabel>[];
  for (var index = 0; index < rawLabels.length; index++) {
    final value = rawLabels[index];
    if (value is! Map<String, dynamic> || value['index'] != index) {
      throw const FormatException(
        'Manifest class labels must be objects with contiguous indices.',
      );
    }
    labels.add(
      EvaluationLabel(
        id: _requiredString(value, 'id', source),
        displayName: _requiredString(value, 'display_name', source),
      ),
    );
  }
  final uniqueLabelIds = labels.map((label) => label.id).toSet();
  if (uniqueLabelIds.length != labels.length ||
      uniqueLabelIds.contains(unknownEvaluationLabelId)) {
    throw const FormatException(
      'Manifest class label ids must be unique and cannot use "unknown".',
    );
  }
  if (output['class_count'] != labels.length) {
    throw const FormatException(
      'Model class_count does not match manifest class_labels.',
    );
  }

  return _EvaluationManifest(
    moduleId: _requiredString(manifest, 'module_id', source),
    moduleVersion: _requiredString(manifest, 'version', source),
    modelVersion: modelVersion,
    modelPath: modelPath,
    modelChecksum: modelChecksum,
    labels: labels,
  );
}

String _requiredString(Map<String, dynamic> row, String key, String source) {
  final value = row[key];
  if (value is! String || value.trim().isEmpty) {
    throw FormatException('$source: "$key" must be a non-empty string.');
  }
  return value;
}

class _GroundTruthLabel {
  const _GroundTruthLabel({required this.sampleId, required this.classId});

  final String sampleId;
  final String classId;
}

class _EvaluationManifest {
  const _EvaluationManifest({
    required this.moduleId,
    required this.moduleVersion,
    required this.modelVersion,
    required this.modelPath,
    required this.modelChecksum,
    required this.labels,
  });

  final String moduleId;
  final String moduleVersion;
  final String modelVersion;
  final String modelPath;
  final String modelChecksum;
  final List<EvaluationLabel> labels;
}

class _Prediction {
  const _Prediction({
    required this.sampleId,
    required this.predictedLabelId,
    required this.confidence,
  });

  final String sampleId;
  final String? predictedLabelId;
  final double confidence;
}
