import '../../modules/manifest/module_manifest.dart';
import 'inference_engine.dart';
import 'mock_inference_engine.dart';
import 'unavailable_inference_engine.dart';

/// Selects the appropriate inference engine for a module.
///
/// IMPORTANT: this never silently upgrades a mock module to "real" inference.
/// Production TFLite runtime is intentionally not wired yet; modules that claim
/// real inference but are not mock will be routed to [UnavailableInferenceEngine]
/// until a validated runtime is integrated.
class InferenceEngineSelector {
  const InferenceEngineSelector({
    this.mockEngine = const MockInferenceEngine(),
    this.unavailableEngine = const UnavailableInferenceEngine(),
  });

  final MockInferenceEngine mockEngine;
  final UnavailableInferenceEngine unavailableEngine;

  InferenceEngine select(ModuleManifest manifest) {
    if (manifest.isMock) return mockEngine;
    // Future: check manifest.model.format == 'tflite' and return a real engine.
    return unavailableEngine;
  }
}
