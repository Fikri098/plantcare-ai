import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di/providers.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/info_banner.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../data/models/diagnosis_record.dart';
import '../../diagnosis/data/diagnosis_providers.dart';
import '../../pdf/data/pdf_service.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(diagnosisHistoryProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat Diagnosis')),
      body: AsyncValueView(
        value: history,
        onRetry: () => ref.invalidate(diagnosisHistoryProvider),
        data: (items) {
          if (items.isEmpty) {
            return const EmptyState(
              icon: Icons.history,
              title: 'Belum ada riwayat diagnosis',
              message: 'Hasil diagnosis yang disimpan akan tampil di sini lengkap dengan foto, label, keyakinan, dan waktu.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(AppSpacing.pagePadding),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
            itemBuilder: (_, index) {
              final record = items[index];
              return AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(record.displayLabel,
                              style: Theme.of(context).textTheme.titleMedium),
                        ),
                        StatusChip(
                          label: record.status.label,
                          tone: record.status.isConclusive
                              ? StatusTone.success
                              : StatusTone.warning,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text('${record.plantType} • ${record.moduleName} v${record.moduleVersion}'),
                    Text('${Formatters.dateTime(record.timestamp)} • ${(record.confidence * 100).toStringAsFixed(1)}%'),
                    Text('Laporan: ${record.reportNumber}',
                        style: Theme.of(context).textTheme.bodySmall),
                    if (record.isMock)
                      const Padding(
                        padding: EdgeInsets.only(top: AppSpacing.sm),
                        child: InfoBanner.warning(message: 'Hasil MOCK — bukan diagnosis nyata.'),
                      ),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () => _export(context, ref, record),
                          icon: const Icon(Icons.picture_as_pdf_outlined),
                          label: const Text('Ekspor PDF'),
                        ),
                        if (record.imagePath != null)
                          TextButton(
                            onPressed: () => _showImage(context, ref, record),
                            child: const Text('Lihat foto'),
                          ),
                        TextButton(
                          onPressed: () => _delete(context, ref, record),
                          child: const Text('Hapus'),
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

  Future<void> _export(BuildContext context, WidgetRef ref, DiagnosisRecord record) async {
    final storage = ref.read(localStorageProvider);
    final service = PdfService(
      storage: storage,
      repository: ref.read(pdfRepositoryProvider),
    );
    try {
      final document = await service.exportDiagnosis(record);
      ref.invalidate(diagnosisHistoryProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('PDF disimpan: ${document.title}')),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal membuat PDF: $error')),
        );
      }
    }
  }

  Future<void> _showImage(
      BuildContext context, WidgetRef ref, DiagnosisRecord record) async {
    final file = ref.read(localStorageProvider).resolve(record.imagePath!);
    if (!await file.exists()) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('File foto tidak ditemukan.')),
        );
      }
      return;
    }
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        child: InteractiveViewer(
          child: Image.file(File(file.path), fit: BoxFit.contain),
        ),
      ),
    );
  }

  Future<void> _delete(
      BuildContext context, WidgetRef ref, DiagnosisRecord record) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Hapus riwayat?'),
        content: const Text('Riwayat diagnosis ini akan dihapus dari perangkat.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Hapus')),
        ],
      ),
    );
    if (result == true) {
      await ref.read(diagnosisRepositoryProvider).delete(record.id);
      ref.invalidate(diagnosisHistoryProvider);
    }
  }
}
