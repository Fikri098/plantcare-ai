import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_spacing.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/info_banner.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../data/models/installed_module.dart';
import '../../../modules/catalog/module_catalog.dart';
import '../../../modules/catalog/draft_template_archive_service.dart';
import '../../../modules/installation/install_progress.dart';
import '../data/modules_providers.dart';

class ModulesScreen extends ConsumerStatefulWidget {
  const ModulesScreen({super.key, this.initialTab = 0});
  final int initialTab;

  @override
  ConsumerState<ModulesScreen> createState() => _ModulesScreenState();
}

class _ModulesScreenState extends ConsumerState<ModulesScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 1),
    );
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final installState = ref.watch(installControllerProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Modul Tanaman'),
        bottom: TabBar(
          controller: _tab,
          tabs: const [
            Tab(text: 'Terinstal'),
            Tab(text: 'Store / Katalog'),
          ],
        ),
      ),
      body: Column(
        children: [
          if (installState.isLoading)
            const LinearProgressIndicator(minHeight: 2),
          if (installState.hasValue && installState.value != null)
            _ProgressBanner(progress: installState.value!),
          if (installState.hasError)
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: InfoBanner.error(
                title: 'Instalasi gagal',
                message: installState.error.toString(),
              ),
            ),
          Expanded(
            child: TabBarView(
              controller: _tab,
              children: const [_InstalledTab(), _CatalogTab()],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressBanner extends StatelessWidget {
  const _ProgressBanner({required this.progress});
  final InstallProgress progress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      color: theme.colorScheme.surfaceContainerHighest,
      child: Row(
        children: [
          Expanded(
            child: Text(progress.message, style: theme.textTheme.bodySmall),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(progress.phase.label, style: theme.textTheme.labelSmall),
        ],
      ),
    );
  }
}

class _InstalledTab extends ConsumerWidget {
  const _InstalledTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final modules = ref.watch(installedModulesProvider);
    return AsyncValueView(
      value: modules,
      onRetry: () => ref.invalidate(installedModulesProvider),
      data: (items) {
        if (items.isEmpty) {
          return EmptyState(
            icon: Icons.extension_outlined,
            title: 'Belum ada modul',
            message:
                'Buka Store/Katalog dan pilih “Aktifkan modul” untuk paket '
                'bawaan, atau “Unduh & pasang modul” untuk paket online. '
                'Aplikasi mengelola pemasangan langsung; file tidak perlu '
                'dipindahkan.',
            action: const Text('Draf tanaman belum bisa diaktifkan.'),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(AppSpacing.pagePadding),
          itemCount: items.length,
          separatorBuilder: (_, index) => const SizedBox(height: AppSpacing.sm),
          itemBuilder: (context, index) =>
              _InstalledModuleCard(module: items[index]),
        );
      },
    );
  }
}

class _InstalledModuleCard extends ConsumerWidget {
  const _InstalledModuleCard({required this.module});
  final InstalledModule module;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  module.moduleName,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              if (module.isMock) const StatusChip.warning('MOCK'),
              const SizedBox(width: AppSpacing.xs),
              StatusChip(
                label: module.enabled ? 'Aktif' : 'Nonaktif',
                tone: module.enabled ? StatusTone.success : StatusTone.neutral,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${module.plantName} • v${module.version} • '
            '${module.classCount > 0 ? "${module.classCount} kelas diagnosis" : "knowledge-only"}',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Penerbit: ${module.publisherName}${module.signatureVerified ? " (terverifikasi)" : " (tanpa verifikasi produksi)"}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          Text(
            'Dipasang: ${Formatters.dateTime(module.installedAt)} • ${Formatters.bytes(module.sizeBytes)}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              OutlinedButton(
                onPressed: () => ref
                    .read(installControllerProvider.notifier)
                    .toggleEnabled(module.moduleId, !module.enabled),
                child: Text(module.enabled ? 'Nonaktifkan' : 'Aktifkan'),
              ),
              TextButton(
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('Hapus modul?'),
                      content: Text(
                        'Modul ${module.moduleName} akan dihapus dari perangkat. Riwayat diagnosis tetap tersimpan.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: const Text('Batal'),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: const Text('Hapus'),
                        ),
                      ],
                    ),
                  );
                  if (ok == true) {
                    await ref
                        .read(installControllerProvider.notifier)
                        .uninstall(module.moduleId);
                  }
                },
                child: const Text('Hapus'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CatalogTab extends ConsumerWidget {
  const _CatalogTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(catalogProvider);
    final drafts = ref.watch(plantModuleDraftsProvider);
    final installed =
        ref.watch(installedModulesProvider).asData?.value ??
        const <InstalledModule>[];
    final installedIds = installed.map((e) => e.moduleId).toSet();
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(catalogProvider);
        await ref.read(catalogProvider.future);
      },
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.pagePadding),
        children: [
          const InfoBanner.info(
            message:
                'Paket bawaan APK diaktifkan langsung dari aplikasi. Paket '
                'katalog online diunduh dan dipasang otomatis; tidak perlu '
                'memindahkan file. ZIP draf hanya untuk ekspor dan tidak dapat '
                'dipasang.',
          ),
          const SizedBox(height: AppSpacing.md),
          const SectionHeader(title: 'Draf modul lokal (belum bisa dipasang)'),
          drafts.when(
            data: (items) => Column(
              children: [
                for (final draft in items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: _DraftModuleCard(draft: draft),
                  ),
              ],
            ),
            loading: () => const Padding(
              padding: EdgeInsets.all(AppSpacing.md),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (error, _) => InfoBanner.error(
              title: 'Gagal memuat draf modul',
              message: '$error',
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          const SectionHeader(title: 'Modul contoh bawaan (untuk pengujian)'),
          _CatalogEntryCard(
            entry: ModuleCatalogEntry.sample,
            isInstalled: installedIds.contains(
              ModuleCatalogEntry.sample.moduleId,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          const SectionHeader(title: 'Katalog modul'),
          catalog.when(
            data: (result) {
              final children = <Widget>[];
              if (result.message != null) {
                children.add(
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: InfoBanner.warning(message: result.message!),
                  ),
                );
              }
              if (result.lastSyncedAt != null) {
                children.add(
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: Text(
                      'Sinkron terakhir: ${Formatters.dateTime(result.lastSyncedAt!)}${result.fromCache ? " (cache)" : ""}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                );
              }
              if (result.entries.isEmpty) {
                children.add(
                  const EmptyState(
                    icon: Icons.cloud_off_outlined,
                    title: 'Katalog belum tersedia',
                    message: AppConstants.offlineCatalogMessage,
                  ),
                );
              } else {
                for (final entry in result.entries) {
                  children.add(
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: _CatalogEntryCard(
                        entry: entry,
                        isInstalled: installedIds.contains(entry.moduleId),
                      ),
                    ),
                  );
                }
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: children,
              );
            },
            loading: () => const Padding(
              padding: EdgeInsets.all(AppSpacing.xl),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) =>
                InfoBanner.error(title: 'Gagal memuat katalog', message: '$e'),
          ),
        ],
      ),
    );
  }
}

class _DraftModuleCard extends StatefulWidget {
  const _DraftModuleCard({required this.draft});

  final PlantModuleDraft draft;

  @override
  State<_DraftModuleCard> createState() => _DraftModuleCardState();
}

class _DraftModuleCardState extends State<_DraftModuleCard> {
  bool _isDownloading = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.draft.displayName,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              const StatusChip.warning('DRAF'),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${widget.draft.scientificName} • '
            '${widget.draft.candidateCount} kandidat cakupan',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.sm),
          const Text(
            'Model dan dataset belum tersedia. Kandidat belum terverifikasi; '
            'panduan menunggu sumber dan tinjauan ahli.',
          ),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton.icon(
            onPressed: _isDownloading ? null : _downloadTemplate,
            icon: _isDownloading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.download_outlined),
            label: Text(
              _isDownloading ? 'Menyiapkan ZIP…' : 'Ekspor draf (ZIP)',
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _downloadTemplate() async {
    setState(() => _isDownloading = true);
    try {
      final savedPath = await DraftTemplateArchiveService().download(
        widget.draft.plantId,
      );
      if (!mounted) return;
      final message = savedPath == null
          ? 'Draf modul ${widget.draft.displayName} berhasil diekspor.'
          : 'ZIP draf modul diekspor ke: $savedPath';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } on AppException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unduhan gagal: ${error.message}')),
      );
    } finally {
      if (mounted) setState(() => _isDownloading = false);
    }
  }
}

class _CatalogEntryCard extends ConsumerWidget {
  const _CatalogEntryCard({required this.entry, required this.isInstalled});
  final ModuleCatalogEntry entry;
  final bool isInstalled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final reason = entry.incompatibilityReason(AppConstants.appVersion);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  entry.moduleName,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              if (entry.isMock) const StatusChip.warning('MOCK'),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${entry.plantName} • v${entry.version} • '
            '${entry.features.contains("diagnosis") ? "${entry.classCount} kelas diagnosis" : "knowledge-only"}',
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(entry.description),
          if (reason != null) ...[
            const SizedBox(height: AppSpacing.sm),
            InfoBanner.error(message: reason),
          ],
          const SizedBox(height: AppSpacing.md),
          FilledButton.icon(
            onPressed: (isInstalled || reason != null)
                ? null
                : () async {
                    await ref
                        .read(installControllerProvider.notifier)
                        .installCatalog(entry);
                    if (!context.mounted ||
                        ref.read(installControllerProvider).hasError) {
                      return;
                    }
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          entry.isBundledAsset
                              ? 'Modul ${entry.moduleName} diaktifkan dan siap dipilih pada Diagnosis.'
                              : 'Modul ${entry.moduleName} berhasil dipasang di aplikasi.',
                        ),
                      ),
                    );
                  },
            icon: Icon(
              isInstalled
                  ? Icons.check
                  : entry.isBundledAsset
                  ? Icons.lock_open_outlined
                  : Icons.download,
            ),
            label: Text(
              isInstalled
                  ? 'Sudah terpasang'
                  : entry.isBundledAsset
                  ? 'Aktifkan modul'
                  : 'Unduh & pasang modul',
            ),
          ),
        ],
      ),
    );
  }
}
