import 'package:flutter_test/flutter_test.dart';
import 'package:plantcare_ai/ai/evaluation/classification_evaluator.dart';

void main() {
  const evaluator = ClassificationEvaluator();
  const labels = [
    EvaluationLabel(id: 'healthy', displayName: 'Sehat'),
    EvaluationLabel(id: 'blast', displayName: 'Blas'),
    EvaluationLabel(id: 'blight', displayName: 'Hawar'),
  ];

  test(
    'reports per-class scores, unknown predictions, and missing classes',
    () {
      final report = evaluator.evaluate(
        labels: labels,
        confidenceThreshold: 0.5,
        samples: const [
          EvaluationSample(
            sampleId: 'image-1',
            actualLabelId: 'healthy',
            predictedLabelId: 'healthy',
            confidence: 0.9,
          ),
          EvaluationSample(
            sampleId: 'image-2',
            actualLabelId: 'healthy',
            predictedLabelId: 'blast',
            confidence: 0.8,
          ),
          EvaluationSample(
            sampleId: 'image-3',
            actualLabelId: 'blast',
            predictedLabelId: 'blast',
            confidence: 0.3,
          ),
          EvaluationSample(
            sampleId: 'image-4',
            actualLabelId: 'blast',
            predictedLabelId: 'blast',
            confidence: 0.9,
          ),
        ],
      );

      expect(report.sampleCount, 4);
      expect(report.acceptedCount, 3);
      expect(report.correctCount, 2);
      expect(report.coverage, 0.75);
      expect(report.accuracy, 0.5);
      expect(report.selectiveAccuracy, closeTo(2 / 3, 0.000001));
      expect(report.missingClasses, ['blight']);
      expect(report.confusionMatrix['blast']![unknownEvaluationLabelId], 1);
      expect(report.classMetrics[1].support, 2);
      expect(report.classMetrics[1].precision, 0.5);
      expect(report.classMetrics[1].recall, 0.5);
      expect(report.classMetrics[1].f1, 0.5);
    },
  );

  test('rejects duplicate sample ids and labels outside the manifest', () {
    const duplicateSamples = [
      EvaluationSample(
        sampleId: 'same',
        actualLabelId: 'healthy',
        predictedLabelId: 'healthy',
        confidence: 1,
      ),
      EvaluationSample(
        sampleId: 'same',
        actualLabelId: 'healthy',
        predictedLabelId: 'healthy',
        confidence: 1,
      ),
    ];
    expect(
      () => evaluator.evaluate(
        labels: labels,
        samples: duplicateSamples,
        confidenceThreshold: 0,
      ),
      throwsArgumentError,
    );

    expect(
      () => evaluator.evaluate(
        labels: labels,
        samples: const [
          EvaluationSample(
            sampleId: 'image',
            actualLabelId: 'unlisted',
            predictedLabelId: 'healthy',
            confidence: 1,
          ),
        ],
        confidenceThreshold: 0,
      ),
      throwsArgumentError,
    );
  });

  test('treats a null prediction as unknown even above threshold', () {
    final report = evaluator.evaluate(
      labels: labels,
      confidenceThreshold: 0.35,
      samples: const [
        EvaluationSample(
          sampleId: 'image',
          actualLabelId: 'healthy',
          predictedLabelId: null,
          confidence: 0.9,
        ),
      ],
    );

    expect(report.acceptedCount, 0);
    expect(report.accuracy, 0);
    expect(report.confusionMatrix['healthy']![unknownEvaluationLabelId], 1);
  });
}
