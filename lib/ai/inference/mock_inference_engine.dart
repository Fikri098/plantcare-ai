import 'dart:math';

import '../../core/logging/app_logger.dart';
import '../../modules/manifest/module_manifest.dart';
import 'inference_engine.dart';

/// Deterministic mock inference engine used ONLY for development fixtures.
///
/// It hashes image bytes to produce stable scores so the same photo gives the
/// same mock result. It is explicitly labelled as mock and must never be shown
/// as a real diagnosis.
class MockInferenceEngine implements InferenceEngine {
  const MockInferenceEngine();

  @override
  String get name => 'mock';

  @override
  bool get isMock => true;

  @override
  bool get isAvailable => true;

  @override
  Future<InferenceOutput> run({
    required List<int> imageBytes,
    required ModuleManifest manifest,
  }) async {
    if (!manifest.isMock) {
      AppLogger.warn('MockInferenceEngine dipakai untuk modul non-mock; ini hanya boleh untuk pengembangan.');
    }
    final labels = manifest.classLabels;
    if (labels.isEmpty) {
      throw StateError('Manifest tidak memiliki class_labels.');
    }

    // Deterministic pseudo-random from image bytes.
    var seed = 2166136261;
    for (var i = 0; i < imageBytes.length; i += max(1, imageBytes.length ~/ 512)) {
      seed ^= imageBytes[i];
      seed = (seed * 16777619) & 0x7fffffff;
    }
    final random = Random(seed);

    // Generate raw logits then softmax-ish normalize.
    final raw = List<double>.generate(labels.length, (_) => random.nextDouble() + 0.05);
    // Add a small bias so one class is "top" clearly.
    final topBiasIndex = seed % labels.length;
    raw[topBiasIndex] += 1.2;
    final sum = raw.fold<double>(0, (a, b) => a + b);
    final scores = raw.map((v) => v / sum).toList(growable: false);

    var topIndex = 0;
    var topScore = -1.0;
    for (var i = 0; i < scores.length; i++) {
      if (scores[i] > topScore) {
        topScore = scores[i];
        topIndex = i;
      }
    }

    final candidates = <InferenceCandidate>[];
    for (var i = 0; i < labels.length; i++) {
      final label = labels[i];
      candidates.add(InferenceCandidate(
        index: i,
        labelId: label.id,
        displayName: label.displayName,
        confidence: scores[i],
      ));
    }
    candidates.sort((a, b) => b.confidence.compareTo(a.confidence));

    return InferenceOutput(
      engine: name,
      isMock: true,
      scores: scores,
      topIndex: topIndex,
      topConfidence: scores[topIndex],
      topK: candidates.take(3).toList(growable: false),
      notes: const [
        'Hasil dibuat oleh MockInferenceEngine (deterministik dari hash gambar).',
        'Bukan output model AI produksi dan bukan diagnosis nyata.',
      ],
    );
  }
}
