/// Global, immutable application constants.
///
/// Keep user-facing strings here only when they are reused across features.
class AppConstants {
  AppConstants._();

  static const String appName = 'PlantCare AI';
  static const String appTagline =
      'Diagnosis tanaman berbantuan AI, panduan perawatan, dan laporan PDF — offline.';
  static const String appVersion = '1.0.0';
  static const String buildNumber = '1';

  /// Version of the local SQLite schema. Bump together with a migration.
  static const int databaseVersion = 1;

  /// Module schema version understood by this app build.
  static const int supportedModuleSchemaVersion = 1;

  /// Maximum accepted module archive size (bytes) — 512 MB guard rail.
  static const int maxModuleArchiveBytes = 512 * 1024 * 1024;

  /// Maximum number of entries in a module archive.
  static const int maxModuleArchiveEntries = 5000;

  static const String diagnosisDisclaimer =
      'Hasil ini adalah bantuan identifikasi berbasis model AI pada perangkat, '
      'bukan diagnosis laboratorium dan bukan kepastian mutlak. Selalu '
      'verifikasi dengan pengamatan langsung atau tenaga ahli pertanian.';

  static const String confidenceDisclaimer =
      'Skor keyakinan menunjukkan seberapa yakin model memilih kelas tersebut '
      'pada gambar ini. Skor ini bukan probabilitas tanaman benar-benar '
      'terinfeksi penyakit tertentu.';

  static const String mockBanner =
      'MODE MOCK — modul contoh teknis tanpa model AI produksi. Hasil di bawah '
      'bukan diagnosis nyata dan hanya untuk menguji alur aplikasi.';

  static const String offlineCatalogMessage =
      'Katalog modul belum pernah dimuat dan tidak ada koneksi internet. '
      'Sambungkan internet lalu muat ulang katalog, atau pasang modul contoh.';

  static const String noProductionModel =
      'Modul ini tidak menyertakan model AI produksi yang tervalidasi. '
      'Diagnosis otomatis tidak tersedia.';
}
