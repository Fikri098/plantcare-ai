const unknownEvaluationLabelId = 'unknown';

class EvaluationLabel {
  const EvaluationLabel({required this.id, required this.displayName});

  final String id;
  final String displayName;
}

class EvaluationSample {
  const EvaluationSample({
    required this.sampleId,
    required this.actualLabelId,
    required this.predictedLabelId,
    required this.confidence,
  });

  final String sampleId;
  final String actualLabelId;
  final String? predictedLabelId;
  final double confidence;
}

class ClassEvaluationMetrics {
  const ClassEvaluationMetrics({
    required this.labelId,
    required this.displayName,
    required this.support,
    required this.truePositives,
    required this.falsePositives,
    required this.falseNegatives,
    required this.precision,
    required this.recall,
    required this.f1,
  });

  final String labelId;
  final String displayName;
  final int support;
  final int truePositives;
  final int falsePositives;
  final int falseNegatives;
  final double precision;
  final double recall;
  final double f1;

  Map<String, Object> toJson() => {
    'label_id': labelId,
    'display_name': displayName,
    'support': support,
    'true_positives': truePositives,
    'false_positives': falsePositives,
    'false_negatives': falseNegatives,
    'precision': precision,
    'recall': recall,
    'f1': f1,
  };
}

class ClassificationEvaluationReport {
  const ClassificationEvaluationReport({
    required this.sampleCount,
    required this.acceptedCount,
    required this.correctCount,
    required this.coverage,
    required this.accuracy,
    required this.selectiveAccuracy,
    required this.macroF1,
    required this.confidenceThreshold,
    required this.classMetrics,
    required this.missingClasses,
    required this.confusionMatrix,
  });

  final int sampleCount;
  final int acceptedCount;
  final int correctCount;
  final double coverage;
  final double accuracy;
  final double selectiveAccuracy;
  final double macroF1;
  final double confidenceThreshold;
  final List<ClassEvaluationMetrics> classMetrics;
  final List<String> missingClasses;

  /// Actual labels are rows; predictions are columns, including `unknown`.
  final Map<String, Map<String, int>> confusionMatrix;

  Map<String, Object> toJson() => {
    'sample_count': sampleCount,
    'accepted_count': acceptedCount,
    'correct_count': correctCount,
    'coverage': coverage,
    'accuracy': accuracy,
    'selective_accuracy': selectiveAccuracy,
    'macro_f1_observed_classes': macroF1,
    'confidence_threshold': confidenceThreshold,
    'missing_classes': missingClasses,
    'per_class': classMetrics.map((metrics) => metrics.toJson()).toList(),
    'confusion_matrix': confusionMatrix,
  };
}

class ClassificationEvaluator {
  const ClassificationEvaluator();

  ClassificationEvaluationReport evaluate({
    required List<EvaluationLabel> labels,
    required List<EvaluationSample> samples,
    required double confidenceThreshold,
  }) {
    if (labels.isEmpty) {
      throw ArgumentError('At least one evaluation label is required.');
    }
    if (!confidenceThreshold.isFinite ||
        confidenceThreshold < 0 ||
        confidenceThreshold > 1) {
      throw ArgumentError.value(
        confidenceThreshold,
        'confidenceThreshold',
        'Must be a finite number between 0 and 1.',
      );
    }
    if (samples.isEmpty) {
      throw ArgumentError('At least one evaluation sample is required.');
    }

    final labelsById = <String, EvaluationLabel>{};
    for (final label in labels) {
      if (label.id.trim().isEmpty ||
          label.id == unknownEvaluationLabelId ||
          label.displayName.trim().isEmpty) {
        throw ArgumentError('Evaluation labels must have valid unique ids.');
      }
      if (labelsById.containsKey(label.id)) {
        throw ArgumentError('Duplicate evaluation label id: ${label.id}');
      }
      labelsById[label.id] = label;
    }

    final sampleIds = <String>{};
    final predictionsByActual = <String, Map<String, int>>{
      for (final label in labels) label.id: <String, int>{},
    };
    for (final label in labels) {
      predictionsByActual[label.id]![unknownEvaluationLabelId] = 0;
      for (final predictedLabel in labels) {
        predictionsByActual[label.id]![predictedLabel.id] = 0;
      }
    }

    var acceptedCount = 0;
    var correctCount = 0;
    final truePositives = <String, int>{
      for (final label in labels) label.id: 0,
    };
    final falsePositives = <String, int>{
      for (final label in labels) label.id: 0,
    };
    final falseNegatives = <String, int>{
      for (final label in labels) label.id: 0,
    };
    final supports = <String, int>{for (final label in labels) label.id: 0};

    for (final sample in samples) {
      if (sample.sampleId.trim().isEmpty || !sampleIds.add(sample.sampleId)) {
        throw ArgumentError(
          'Evaluation sample ids must be non-empty and unique.',
        );
      }
      if (!labelsById.containsKey(sample.actualLabelId)) {
        throw ArgumentError(
          'Unknown actual label "${sample.actualLabelId}" in '
          'sample "${sample.sampleId}".',
        );
      }
      final predictedLabelId = sample.predictedLabelId;
      if (predictedLabelId != null &&
          !labelsById.containsKey(predictedLabelId)) {
        throw ArgumentError(
          'Unknown predicted label "$predictedLabelId" in '
          'sample "${sample.sampleId}".',
        );
      }
      if (!sample.confidence.isFinite ||
          sample.confidence < 0 ||
          sample.confidence > 1) {
        throw ArgumentError.value(
          sample.confidence,
          'confidence',
          'Must be a finite number between 0 and 1.',
        );
      }

      final effectivePrediction =
          predictedLabelId == null || sample.confidence < confidenceThreshold
          ? unknownEvaluationLabelId
          : predictedLabelId;
      final actual = sample.actualLabelId;
      predictionsByActual[actual]![effectivePrediction] =
          predictionsByActual[actual]![effectivePrediction]! + 1;
      supports[actual] = supports[actual]! + 1;

      if (effectivePrediction != unknownEvaluationLabelId) {
        acceptedCount++;
      }
      if (effectivePrediction == actual) {
        correctCount++;
        truePositives[actual] = truePositives[actual]! + 1;
      } else {
        falseNegatives[actual] = falseNegatives[actual]! + 1;
        if (effectivePrediction != unknownEvaluationLabelId) {
          falsePositives[effectivePrediction] =
              falsePositives[effectivePrediction]! + 1;
        }
      }
    }

    final classMetrics = labels
        .map((label) {
          final support = supports[label.id]!;
          final tp = truePositives[label.id]!;
          final fp = falsePositives[label.id]!;
          final fn = falseNegatives[label.id]!;
          final precision = tp + fp == 0 ? 0.0 : tp / (tp + fp);
          final recall = support == 0 ? 0.0 : tp / support;
          final f1 = precision + recall == 0
              ? 0.0
              : 2 * precision * recall / (precision + recall);
          return ClassEvaluationMetrics(
            labelId: label.id,
            displayName: label.displayName,
            support: support,
            truePositives: tp,
            falsePositives: fp,
            falseNegatives: fn,
            precision: precision,
            recall: recall,
            f1: f1,
          );
        })
        .toList(growable: false);

    final observedMetrics = classMetrics.where(
      (metrics) => metrics.support > 0,
    );
    final observedClassCount = observedMetrics.length;
    final macroF1 = observedClassCount == 0
        ? 0.0
        : observedMetrics.fold<double>(0, (sum, metrics) => sum + metrics.f1) /
              observedClassCount;
    final missingClasses = classMetrics
        .where((metrics) => metrics.support == 0)
        .map((metrics) => metrics.labelId)
        .toList(growable: false);
    return ClassificationEvaluationReport(
      sampleCount: samples.length,
      acceptedCount: acceptedCount,
      correctCount: correctCount,
      coverage: acceptedCount / samples.length,
      accuracy: correctCount / samples.length,
      selectiveAccuracy: acceptedCount == 0 ? 0 : correctCount / acceptedCount,
      macroF1: macroF1,
      confidenceThreshold: confidenceThreshold,
      classMetrics: classMetrics,
      missingClasses: missingClasses,
      confusionMatrix: predictionsByActual,
    );
  }
}
