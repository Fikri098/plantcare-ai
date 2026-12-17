/// Progress snapshot emitted during module download/validation/installation.
class InstallProgress {
  const InstallProgress({
    required this.phase,
    required this.message,
    this.progress,
  });

  final InstallPhase phase;
  final String message;

  /// 0.0-1.0 when known, otherwise null (indeterminate).
  final double? progress;

  static const checking = InstallProgress(
    phase: InstallPhase.checking,
    message: 'Memeriksa paket modul…',
  );

  InstallProgress copyWith({
    InstallPhase? phase,
    String? message,
    double? progress,
  }) {
    return InstallProgress(
      phase: phase ?? this.phase,
      message: message ?? this.message,
      progress: progress ?? this.progress,
    );
  }
}

enum InstallPhase {
  checking('Memeriksa'),
  downloading('Mengunduh'),
  extracting('Mengekstrak'),
  validating('Memvalidasi'),
  installing('Memasang'),
  completed('Selesai'),
  failed('Gagal');

  const InstallPhase(this.label);
  final String label;
}
