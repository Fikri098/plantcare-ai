import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/app_router.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/info_banner.dart';
import '../../../core/widgets/section_header.dart';
import '../data/dashboard_providers.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(dashboardSummaryProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('PlantCare AI'),
        actions: [
          IconButton(
            tooltip: 'Pengaturan',
            onPressed: () => context.push(AppRoutes.settings),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: AsyncValueView(
        value: summary,
        onRetry: () => ref.invalidate(dashboardSummaryProvider),
        data: (data) {
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(dashboardSummaryProvider),
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.pagePadding),
              children: [
                Text(
                  AppConstants.appTagline,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
                if (kIsWeb) ...[
                  const SizedBox(height: AppSpacing.md),
                  const InfoBanner.warning(
                    title: 'Preview web',
                    message:
                        'Mode ini untuk pratinjau tampilan. Android tetap platform utama; instalasi modul, kamera, dan pengelolaan file lokal hanya didukung di Android.',
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                if (!data.hasModules)
                  InfoBanner.warning(
                    title: 'Belum ada modul tanaman',
                    message:
                        'Pasang modul tanaman terlebih dahulu agar diagnosis dan panduan spesifik tanaman tersedia. Anda bisa mulai dari modul contoh (MOCK) untuk menguji alur.',
                    action: TextButton(
                      onPressed: () => context.push(AppRoutes.store),
                      child: const Text('Buka Store Modul'),
                    ),
                  ),
                if (data.hasModules) ...[
                  InfoBanner.info(
                    message:
                        'Diagnosis berjalan di perangkat. Hasil bersifat bantuan awal — bukan kepastian mutlak. Gunakan foto daun/gejala yang jelas.',
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                const SectionHeader(title: 'Ringkasan'),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    _StatCard(label: 'Modul', value: '${data.modulesEnabled}/${data.modulesInstalled}', icon: Icons.extension_outlined),
                    _StatCard(label: 'Tanaman', value: '${data.plantsCount}', icon: Icons.yard_outlined),
                    _StatCard(label: 'Diagnosis', value: '${data.diagnosesCount}', icon: Icons.biotech_outlined),
                    _StatCard(label: 'PDF', value: '${data.exportsCount}', icon: Icons.picture_as_pdf_outlined),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                const SectionHeader(title: 'Aksi cepat'),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    FilledButton.icon(onPressed: () => context.go(AppRoutes.diagnosis), icon: const Icon(Icons.center_focus_strong), label: const Text('Mulai Diagnosis')),
                    OutlinedButton.icon(onPressed: () => context.push(AppRoutes.store), icon: const Icon(Icons.storefront_outlined), label: const Text('Store Modul')),
                    OutlinedButton.icon(onPressed: () => context.push(AppRoutes.plants), icon: const Icon(Icons.add), label: const Text('Tambah Tanaman')),
                    OutlinedButton.icon(onPressed: () => context.push(AppRoutes.history), icon: const Icon(Icons.history), label: const Text('Riwayat')),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                SectionHeader(
                  title: 'Aktivitas terakhir',
                  trailing: TextButton(onPressed: () => context.push(AppRoutes.history), child: const Text('Lihat riwayat')),
                ),
                AppCard(
                  child: data.lastActivityText == null
                      ? const Text('Belum ada aktivitas. Mulai dengan memasang modul atau menambah tanaman.')
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(data.lastActivityText!, style: Theme.of(context).textTheme.bodyLarge),
                            if (data.lastActivityAt != null)
                              Padding(
                                padding: const EdgeInsets.only(top: AppSpacing.xs),
                                child: Text(
                                  Formatters.dateTime(data.lastActivityAt!),
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                                      ),
                                ),
                              ),
                          ],
                        ),
                ),
                const SizedBox(height: AppSpacing.lg),
                SectionHeader(
                  title: 'Jadwal pantau',
                  trailing: TextButton(onPressed: () => context.push(AppRoutes.monitoring), child: const Text('Buka pemantauan')),
                ),
                if (data.upcomingMonitoring.isEmpty)
                  const EmptyState(
                    icon: Icons.monitor_heart_outlined,
                    title: 'Belum ada jadwal',
                    message: 'Tambahkan tanaman dan catat pemantauan untuk melihat jadwal berikutnya di sini.',
                  )
                else
                  ...data.upcomingMonitoring.map((item) => Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: AppCard(
                          child: ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.event_outlined),
                            title: Text(item.notes?.isNotEmpty == true ? item.notes! : 'Pemantauan tanaman'),
                            subtitle: Text(item.nextCheckAt == null ? 'Tanpa jadwal berikutnya' : 'Cek berikutnya: ${Formatters.dateTime(item.nextCheckAt!)} • Status: ${item.status.label}'),
                          ),
                        ),
                      )),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value, required this.icon});
  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 160,
      child: AppCard(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: theme.colorScheme.primary),
            const SizedBox(height: AppSpacing.sm),
            Text(value, style: theme.textTheme.headlineSmall),
            Text(label, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}
