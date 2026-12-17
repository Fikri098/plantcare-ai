import '../../core/errors/app_exception.dart';
import '../../modules/manifest/module_manifest.dart';
import 'inference_engine.dart';

/// Placeholder for modules that declare real model inference but no production
/// runtime/model is bundled yet. It fails honestly instead of faking a result.
class UnavailableInferenceEngine implements InferenceEngine {
  const UnavailableInferenceEngine();

  @override
  String get name => 'unavailable';

  @override
  bool get isMock => false;

  @override
  bool get isAvailable => false;

  @override
  Future<InferenceOutput> run({
    required List<int> imageBytes,
    required ModuleManifest manifest,
  }) async {
    throw AppException(
      AppErrorCodes.unsupported,
      'Model AI produksi untuk modul ini belum tersedia di aplikasi. '
      'Diagnosis otomatis tidak dapat dijalankan secara jujur tanpa model tervalidasi.',
      details:
          'module=${manifest.moduleId} '
          'model=${manifest.model?.path ?? "unavailable"} '
          'format=${manifest.model?.format ?? "unavailable"}',
    );
  }
}
