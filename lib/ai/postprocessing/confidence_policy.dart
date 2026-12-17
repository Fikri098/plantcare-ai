import '../inference/inference_engine.dart';

enum ConfidenceLevel {
  high('Tinggi'),
  medium('Sedang'),
  low('Rendah'),
  veryLow('Sangat rendah');

  const ConfidenceLevel(this.label);
  final String label;
}

class ConfidenceAssessment {
  const ConfidenceAssessment({
    required this.level,
    required this.isConfident,
    required this.message,
  });

  final ConfidenceLevel level;

  /// When false, UI should show uncertainty/unknown state instead of asserting.
  final bool isConfident;
  final String message;
}

/// Maps a raw confidence score to an honest UI state.
///
/// Thresholds are intentionally conservative. They are NOT calibrated accuracy
/// metrics and must not be presented as probability of real-world correctness.
class ConfidencePolicy {
  const ConfidencePolicy({
    this.highThreshold = 0.75,
    this.mediumThreshold = 0.55,
    this.lowThreshold = 0.35,
  });

  final double highThreshold;
  final double mediumThreshold;
  final double lowThreshold;

  ConfidenceAssessment assess(double confidence, {required bool isMock}) {
    final pct = (confidence * 100).clamp(0, 100).toStringAsFixed(1);
    if (isMock) {
      return ConfidenceAssessment(
        level: _level(confidence),
        isConfident: confidence >= mediumThreshold,
        message:
            'Skor $pct% berasal dari engine MOCK (bukan model AI produksi). '
            'Gunakan hanya untuk uji alur aplikasi.',
      );
    }
    if (confidence >= highThreshold) {
      return ConfidenceAssessment(
        level: ConfidenceLevel.high,
        isConfident: true,
        message:
            'Model cukup yakin ($pct%) pada gambar ini. Tetap verifikasi dengan pengamatan langsung.',
      );
    }
    if (confidence >= mediumThreshold) {
      return ConfidenceAssessment(
        level: ConfidenceLevel.medium,
        isConfident: true,
        message:
            'Model memiliki keyakinan sedang ($pct%). Periksa gejala lain sebelum mengambil tindakan.',
      );
    }
    if (confidence >= lowThreshold) {
      return ConfidenceAssessment(
        level: ConfidenceLevel.low,
        isConfident: false,
        message:
            'Keyakinan rendah ($pct%). Hasil tidak cukup kuat untuk ditampilkan sebagai diagnosis utama.',
      );
    }
    return ConfidenceAssessment(
      level: ConfidenceLevel.veryLow,
      isConfident: false,
      message:
          'Keyakinan sangat rendah ($pct%). Sistem tidak dapat mengidentifikasi kondisi dengan andal dari foto ini.',
    );
  }

  ConfidenceLevel _level(double confidence) {
    if (confidence >= highThreshold) return ConfidenceLevel.high;
    if (confidence >= mediumThreshold) return ConfidenceLevel.medium;
    if (confidence >= lowThreshold) return ConfidenceLevel.low;
    return ConfidenceLevel.veryLow;
  }

  List<InferenceCandidate> topK(List<InferenceCandidate> candidates, {int k = 3}) {
    final sorted = [...candidates]..sort((a, b) => b.confidence.compareTo(a.confidence));
    return sorted.take(k).toList(growable: false);
  }
}
