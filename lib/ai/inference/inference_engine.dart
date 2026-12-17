import '../../modules/manifest/module_manifest.dart';

/// Raw output from an inference engine.
class InferenceOutput {
  const InferenceOutput({
    required this.engine,
    required this.isMock,
    required this.scores,
    required this.topIndex,
    required this.topConfidence,
    required this.topK,
    this.notes = const [],
  });

  /// Engine identifier (e.g. "mock", "tflite").
  final String engine;
  final bool isMock;

  /// Per-class scores in manifest label order.
  final List<double> scores;

  final int topIndex;
  final double topConfidence;
  final List<InferenceCandidate> topK;
  final List<String> notes;
}

class InferenceCandidate {
  const InferenceCandidate({
    required this.index,
    required this.labelId,
    required this.displayName,
    required this.confidence,
  });

  final int index;
  final String labelId;
  final String displayName;
  final double confidence;
}

abstract class InferenceEngine {
  String get name;
  bool get isMock;
  bool get isAvailable;

  /// Runs inference for [imageBytes] using [manifest].
  ///
  /// Implementations must never fabricate a real-model result. If no real model
  /// is available, use [MockInferenceEngine] or throw.
  Future<InferenceOutput> run({
    required List<int> imageBytes,
    required ModuleManifest manifest,
  });
}
