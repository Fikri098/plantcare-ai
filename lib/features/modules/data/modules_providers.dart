import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';

import '../../../app/di/providers.dart';
import '../../../data/models/installed_module.dart';
import '../../../modules/catalog/module_catalog.dart';
import '../../../modules/installation/install_progress.dart';

final installedModulesProvider = FutureProvider<List<InstalledModule>>((
  ref,
) async {
  return ref.watch(moduleRepositoryProvider).all();
});

final diagnosisModulesProvider = FutureProvider<List<InstalledModule>>((
  ref,
) async {
  return ref
      .watch(moduleRepositoryProvider)
      .withDiagnosisSupport(onlyEnabled: true);
});

final catalogProvider = FutureProvider<CatalogLoadResult>((ref) async {
  return ref.watch(catalogRepositoryProvider).load();
});

final plantModuleDraftsProvider = FutureProvider<List<PlantModuleDraft>>((
  ref,
) async {
  final source = await rootBundle.loadString(
    'assets/module_templates/plant_profiles.json',
  );
  return PlantModuleDraftCatalog.fromJsonString(source).entries;
});

class InstallController extends Notifier<AsyncValue<InstallProgress?>> {
  @override
  AsyncValue<InstallProgress?> build() => const AsyncData(null);

  Future<void> installCatalog(ModuleCatalogEntry entry) async {
    state = const AsyncLoading();
    try {
      final installer = await ref.read(moduleInstallerProvider.future);
      await installer.installFromCatalog(
        entry,
        onProgress: (p) {
          state = AsyncData(p);
        },
      );
      ref.invalidate(installedModulesProvider);
      ref.invalidate(diagnosisModulesProvider);
      ref.invalidate(catalogProvider);
      state = const AsyncData(
        InstallProgress(
          phase: InstallPhase.completed,
          message: 'Modul berhasil dipasang.',
          progress: 1,
        ),
      );
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  Future<void> uninstall(String moduleId) async {
    state = const AsyncLoading();
    try {
      final installer = await ref.read(moduleInstallerProvider.future);
      await installer.uninstall(moduleId);
      ref.invalidate(installedModulesProvider);
      ref.invalidate(diagnosisModulesProvider);
      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  Future<void> toggleEnabled(String moduleId, bool enabled) async {
    await ref.read(moduleRepositoryProvider).setEnabled(moduleId, enabled);
    ref.invalidate(installedModulesProvider);
    ref.invalidate(diagnosisModulesProvider);
  }
}

final installControllerProvider =
    NotifierProvider<InstallController, AsyncValue<InstallProgress?>>(
      InstallController.new,
    );
