import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di/providers.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/info_banner.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../data/models/plant_guide.dart';
import '../../pdf/data/pdf_service.dart';

final guidesProvider = FutureProvider<List<PlantGuide>>((ref) {
  return ref.watch(guideRepositoryProvider).list();
});

class GuidesScreen extends ConsumerWidget {
  const GuidesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final guides = ref.watch(guidesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Panduan Perawatan')),
      body: AsyncValueView(
        value: guides,
        onRetry: () => ref.invalidate(guidesProvider),
        data: (items) {
          if (items.isEmpty) {
            return const EmptyState(
              icon: Icons.menu_book_outlined,
              title: 'Panduan akan muncul setelah modul dipasang',
              message: 'Panduan perawatan bersifat spesifik per tanaman dan berasal dari modul yang terpasang.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(AppSpacing.pagePadding),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
            itemBuilder: (_, index) {
              final guide = items[index];
              return AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            guide.title,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        StatusChip(
                          label: guide.category.label,
                          tone: StatusTone.neutral,
                        ),
                      ],
                    ),
                    if (guide.summary.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(guide.summary),
                    ],
                    if (guide.isMock)
                      const Padding(
                        padding: EdgeInsets.only(top: AppSpacing.sm),
                        child: InfoBanner.warning(
                          message:
                              'Konten fixture MOCK, belum tervalidasi ahli.',
                        ),
                      ),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      children: [
                        FilledButton(
                          onPressed: () => _showGuide(context, guide),
                          child: const Text('Buka panduan'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => _exportGuide(context, ref, guide),
                          icon: const Icon(Icons.picture_as_pdf_outlined),
                          label: const Text('PDF'),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _showGuide(BuildContext context, PlantGuide guide) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: DraggableScrollableSheet(
          initialChildSize: 0.85,
          minChildSize: 0.5,
          expand: false,
          builder: (context, controller) => ListView(
            controller: controller,
            padding: const EdgeInsets.all(AppSpacing.pagePadding),
            children: [
              Text(
                guide.title,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Tanaman: ${guide.plantName} • Versi: ${guide.contentVersion}',
              ),
              Text('Status sumber: ${guide.sourceStatus}'),
              Text('Tinjauan ahli: ${guide.expertReviewStatusLabel}'),
              if (guide.reviewer.isNotEmpty)
                Text(
                  'Reviewer: ${guide.reviewer}'
                  '${guide.expertReviewerRole.isEmpty ? "" : " • ${guide.expertReviewerRole}"}',
                ),
              if (guide.expertReviewedAt.isNotEmpty)
                Text('Tanggal tinjauan: ${guide.expertReviewedAt}'),
              if (guide.description.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Text(guide.description),
              ],
              if (guide.symptoms.isNotEmpty)
                _section(context, 'Gejala / kondisi', guide.symptoms),
              if (guide.causes.isNotEmpty)
                _section(context, 'Kemungkinan penyebab', guide.causes),
              if (guide.materials.isNotEmpty)
                _section(context, 'Alat dan bahan', guide.materials),
              if (guide.steps.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Text('Langkah', style: Theme.of(context).textTheme.titleMedium),
                for (var i = 0; i < guide.steps.length; i++) ...[
                  const SizedBox(height: AppSpacing.sm),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${i + 1}. ${guide.steps[i].title}',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(guide.steps[i].body),
                        if (guide.steps[i].warning != null) ...[
                          const SizedBox(height: AppSpacing.sm),
                          InfoBanner.warning(message: guide.steps[i].warning!),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
              if (guide.safety.isNotEmpty)
                _section(context, 'Keamanan', guide.safety),
              if (guide.prevention.isNotEmpty)
                _section(context, 'Pencegahan', guide.prevention),
              if (guide.monitoringCriteria.isNotEmpty)
                _section(
                  context,
                  'Kriteria pemantauan',
                  guide.monitoringCriteria,
                ),
              if (guide.references.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Referensi',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                for (final ref in guide.references)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xs),
                    child: Text(
                      '${ref.organization} — ${ref.title}${ref.url.isEmpty ? "" : " — ${ref.url}"}',
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _section(BuildContext context, String title, List<String> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: AppSpacing.md),
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        for (final item in items)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Text('• $item'),
          ),
      ],
    );
  }

  Future<void> _exportGuide(
    BuildContext context,
    WidgetRef ref,
    PlantGuide guide,
  ) async {
    final service = PdfService(
      storage: ref.read(localStorageProvider),
      repository: ref.read(pdfRepositoryProvider),
    );
    try {
      final document = await service.exportGuide(guide);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('PDF disimpan: ${document.title}')),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Gagal membuat PDF: $error')));
      }
    }
  }
}
