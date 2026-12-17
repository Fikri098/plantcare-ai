/// Lifecycle status for a plant module. Persisted by [name].
enum ModuleStatus {
  available,
  downloading,
  downloaded,
  validating,
  installing,
  installed,
  updateAvailable,
  failed,
  incompatible;

  static ModuleStatus fromName(String? value) {
    return ModuleStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => ModuleStatus.failed,
    );
  }

  String get label {
    switch (this) {
      case ModuleStatus.available:
        return 'Tersedia';
      case ModuleStatus.downloading:
        return 'Mengunduh';
      case ModuleStatus.downloaded:
        return 'Terunduh';
      case ModuleStatus.validating:
        return 'Memvalidasi';
      case ModuleStatus.installing:
        return 'Memasang';
      case ModuleStatus.installed:
        return 'Terpasang';
      case ModuleStatus.updateAvailable:
        return 'Pembaruan tersedia';
      case ModuleStatus.failed:
        return 'Gagal';
      case ModuleStatus.incompatible:
        return 'Tidak kompatibel';
    }
  }
}

/// Outcome classification of a diagnosis attempt.
enum DiagnosisStatus {
  accepted,
  lowConfidence,
  ambiguous,
  unsupportedImage,
  unknownClass,
  modelUnavailable;

  static DiagnosisStatus fromName(String? value) => DiagnosisStatus.values.firstWhere(
        (e) => e.name == value,
        orElse: () => DiagnosisStatus.modelUnavailable,
      );

  String get label {
    switch (this) {
      case DiagnosisStatus.accepted:
        return 'Hasil diterima';
      case DiagnosisStatus.lowConfidence:
        return 'Keyakinan rendah';
      case DiagnosisStatus.ambiguous:
        return 'Hasil ambigu';
      case DiagnosisStatus.unsupportedImage:
        return 'Gambar tidak didukung';
      case DiagnosisStatus.unknownClass:
        return 'Kelas tidak dikenal';
      case DiagnosisStatus.modelUnavailable:
        return 'Model tidak tersedia';
    }
  }

  bool get isConclusive => this == DiagnosisStatus.accepted;
}

/// Recovery monitoring status, driven by recorded observations only.
enum RecoveryStatus {
  notTreated,
  underTreatment,
  monitoring,
  improving,
  noSignificantImprovement,
  worsening,
  requiresExpertReview;

  static RecoveryStatus fromName(String? value) => RecoveryStatus.values.firstWhere(
        (e) => e.name == value,
        orElse: () => RecoveryStatus.monitoring,
      );

  String get label {
    switch (this) {
      case RecoveryStatus.notTreated:
        return 'Belum ditangani';
      case RecoveryStatus.underTreatment:
        return 'Sedang ditangani';
      case RecoveryStatus.monitoring:
        return 'Dalam pemantauan';
      case RecoveryStatus.improving:
        return 'Membaik';
      case RecoveryStatus.noSignificantImprovement:
        return 'Belum ada perbaikan berarti';
      case RecoveryStatus.worsening:
        return 'Memburuk';
      case RecoveryStatus.requiresExpertReview:
        return 'Perlu tinjauan ahli';
    }
  }
}

enum GuideCategory {
  disease,
  nutrition,
  dailyCare,
  growthRecovery,
  prevention;

  static GuideCategory fromName(String? value) => GuideCategory.values.firstWhere(
        (e) => e.name == value,
        orElse: () => GuideCategory.dailyCare,
      );

  String get label {
    switch (this) {
      case GuideCategory.disease:
        return 'Pengelolaan Penyakit';
      case GuideCategory.nutrition:
        return 'Nutrisi Tanaman';
      case GuideCategory.dailyCare:
        return 'Perawatan Harian';
      case GuideCategory.growthRecovery:
        return 'Pertumbuhan & Pemulihan';
      case GuideCategory.prevention:
        return 'Pencegahan';
    }
  }
}

enum PdfKind {
  diagnosis,
  guide,
  combined;

  static PdfKind fromName(String? value) => PdfKind.values.firstWhere(
        (e) => e.name == value,
        orElse: () => PdfKind.diagnosis,
      );

  String get label {
    switch (this) {
      case PdfKind.diagnosis:
        return 'Laporan Diagnosis';
      case PdfKind.guide:
        return 'Panduan Perawatan';
      case PdfKind.combined:
        return 'Laporan Gabungan';
    }
  }
}

enum AppThemeMode {
  system,
  light,
  dark;

  static AppThemeMode fromName(String? value) => AppThemeMode.values.firstWhere(
        (e) => e.name == value,
        orElse: () => AppThemeMode.system,
      );
}
