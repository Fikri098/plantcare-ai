import 'package:dio/dio.dart';

import '../../core/constants/app_constants.dart';
import '../../core/errors/app_exception.dart';
import '../../core/logging/app_logger.dart';
import '../../modules/catalog/module_catalog.dart';
import 'settings_repository.dart';

/// Loads the module catalog from a configured HTTPS endpoint with local cache.
///
/// Policy:
/// - Network fetch is optional; diagnosis works without it.
/// - Only HTTPS catalog URLs are accepted.
/// - On success, the raw catalog JSON is cached for offline use.
/// - On failure, the cached catalog is returned when available.
/// - The built-in sample module is always available to the UI as a separate
///   development fixture (it is not fabricated as a real catalog entry).
class CatalogRepository {
  CatalogRepository(this._settings, {Dio? dio}) : _dio = dio ?? Dio();

  final SettingsRepository _settings;
  final Dio _dio;

  static const String defaultCatalogUrl = '';

  Future<CatalogLoadResult> load({bool forceRefresh = false}) async {
    final cacheJson = await _settings.get(SettingsKeys.catalogCacheJson);
    final lastSyncRaw = await _settings.get(SettingsKeys.lastCatalogSync);
    final lastSync = lastSyncRaw == null ? null : DateTime.tryParse(lastSyncRaw);
    final configuredUrl = (await _settings.get(SettingsKeys.catalogUrl))?.trim() ?? defaultCatalogUrl;

    final cached = _parseCache(cacheJson, lastSync);

    if (!forceRefresh && cached.hasEverLoaded) {
      // Return cache immediately when not forcing refresh and no URL is configured.
      if (configuredUrl.isEmpty) {
        return cached;
      }
    }

    if (configuredUrl.isEmpty) {
      return CatalogLoadResult(
        entries: cached.entries,
        fromCache: true,
        hasEverLoaded: cached.hasEverLoaded,
        lastSyncedAt: cached.lastSyncedAt,
        message: cached.hasEverLoaded
            ? 'Menggunakan katalog cache lokal. URL katalog belum dikonfigurasi.'
            : 'URL katalog modul belum dikonfigurasi. Anda masih bisa memasang modul contoh bawaan.',
      );
    }

    final uri = Uri.tryParse(configuredUrl);
    if (uri == null || uri.scheme.toLowerCase() != 'https') {
      return CatalogLoadResult(
        entries: cached.entries,
        fromCache: true,
        hasEverLoaded: cached.hasEverLoaded,
        lastSyncedAt: cached.lastSyncedAt,
        message: 'URL katalog tidak valid. Gunakan HTTPS. Menampilkan cache lokal bila ada.',
      );
    }

    try {
      final response = await _dio.get<String>(
        configuredUrl,
        options: Options(
          responseType: ResponseType.plain,
          sendTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 20),
          headers: const {'Accept': 'application/json'},
        ),
      );
      final body = response.data;
      if (body == null || body.trim().isEmpty) {
        throw AppException(AppErrorCodes.network, 'Katalog kosong.');
      }
      final document = CatalogDocument.fromJsonString(body);
      final now = DateTime.now();
      await _settings.putAll({
        SettingsKeys.catalogCacheJson: body,
        SettingsKeys.lastCatalogSync: now.toUtc().toIso8601String(),
      });
      return CatalogLoadResult(
        entries: document.entries,
        fromCache: false,
        hasEverLoaded: true,
        lastSyncedAt: now,
        message: document.entries.isEmpty
            ? 'Katalog berhasil dimuat tetapi belum ada modul terdaftar.'
            : null,
      );
    } catch (error) {
      AppLogger.warn('Gagal memuat katalog modul', error: error);
      if (cached.hasEverLoaded) {
        return CatalogLoadResult(
          entries: cached.entries,
          fromCache: true,
          hasEverLoaded: true,
          lastSyncedAt: cached.lastSyncedAt,
          message: 'Tidak dapat memuat katalog terbaru. Menampilkan data cache.',
        );
      }
      return CatalogLoadResult(
        entries: const [],
        fromCache: true,
        hasEverLoaded: false,
        lastSyncedAt: null,
        message: AppConstants.offlineCatalogMessage,
      );
    }
  }

  Future<void> setCatalogUrl(String url) async {
    await _settings.put(SettingsKeys.catalogUrl, url.trim());
  }

  Future<String> getCatalogUrl() async {
    return (await _settings.get(SettingsKeys.catalogUrl))?.trim() ?? defaultCatalogUrl;
  }

  Future<void> clearCache() async {
    await _settings.remove(SettingsKeys.catalogCacheJson);
    await _settings.remove(SettingsKeys.lastCatalogSync);
  }

  CatalogLoadResult _parseCache(String? cacheJson, DateTime? lastSync) {
    if (cacheJson == null || cacheJson.trim().isEmpty) {
      return CatalogLoadResult.empty;
    }
    try {
      final document = CatalogDocument.fromJsonString(cacheJson);
      return CatalogLoadResult(
        entries: document.entries,
        fromCache: true,
        hasEverLoaded: true,
        lastSyncedAt: lastSync,
      );
    } catch (error) {
      AppLogger.warn('Cache katalog rusak, diabaikan', error: error);
      return CatalogLoadResult.empty;
    }
  }
}
