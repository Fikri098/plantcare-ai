import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';
import 'package:open_filex/open_filex.dart';

import '../../../app/di/providers.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../data/models/diagnosis_record.dart';
import '../../../data/models/pdf_document.dart';
import '../../diagnosis/data/diagnosis_providers.dart';
import '../../guides/presentation/guides_screen.dart';
import '../data/pdf_service.dart';

final pdfDocumentsProvider = FutureProvider<List<PdfDocument>>((ref) {
  return ref.watch(pdfRepositoryProvider).all();
});

class PdfCenterScreen extends ConsumerWidget {
  const PdfCenterScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final documents = ref.watch(pdfDocumentsProvider);
    final diagnoses = ref.watch(diagnosisHistoryProvider);
    final guides = ref.watch(guidesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Pusat PDF')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.pagePadding),
        children: [
          Text('Ekspor laporan',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          AppCard(
            child: diagnoses.when(
              loading: () => const LinearProgressIndicator(),
              error: (error, _) => Text('Riwayat diagnosis tidak dapat dimuat: $error'),
              data: (items) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Laporan diagnosis: ${items.length} tersedia'),
                  const SizedBox(height: AppSpacing.sm),
                  FilledButton.icon(
                    onPressed: items.isEmpty
                        ? null
                        : () => _exportLatestDiagnosis(context, ref, items.first),
                    icon: const Icon(Icons.picture_as_pdf_outlined),
                    label: const Text('Ekspor diagnosis terbaru'),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  OutlinedButton.icon(
                    onPressed: items.isEmpty
                        ? null
                        : () => _exportCombined(context, ref, items),
                    icon: const Icon(Icons.library_books_outlined),
                    label: const Text('Gabungkan semua riwayat'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppCard(
            child: guides.when(
              loading: () => const LinearProgressIndicator(),
              error: (error, _) => Text('Panduan tidak dapat dimuat: $error'),
              data: (items) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Panduan: ${items.length} tersedia'),
                  const SizedBox(height: AppSpacing.sm),
                  for (final guide in items.take(5))
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                      child: OutlinedButton(
                        onPressed: () => _exportGuide(context, ref, guide),
                        child: Text('PDF — ${guide.title}'),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text('Dokumen tersimpan',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          AsyncValueView(
            value: documents,
            onRetry: () => ref.invalidate(pdfDocumentsProvider),
            data: (items) {
              if (items.isEmpty) {
                return const EmptyState(
                  icon: Icons.picture_as_pdf_outlined,
                  title: 'Belum ada PDF',
                  message: 'Ekspor laporan diagnosis atau panduan untuk menyimpannya secara lokal.',
                );
              }
              return Column(
                children: [
                  for (final document in items)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(document.title,
                                style: Theme.of(context).textTheme.titleMedium),
                            const SizedBox(height: AppSpacing.xs),
                            Text('${document.kind.label} • ${Formatters.dateTime(document.createdAt)}'),
                            Text(Formatters.bytes(document.sizeBytes),
                                style: Theme.of(context).textTheme.bodySmall),
                            const SizedBox(height: AppSpacing.sm),
                            Wrap(
                              spacing: AppSpacing.sm,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: () => _open(context, ref, document),
                                  icon: const Icon(Icons.open_in_new),
                                  label: const Text('Buka'),
                                ),
                                TextButton.icon(
                                  onPressed: () => _share(context, ref, document),
                                  icon: const Icon(Icons.share_outlined),
                                  label: const Text('Bagikan'),
                                ),
                                TextButton.icon(
                                  onPressed: () => _delete(context, ref, document),
                                  icon: const Icon(Icons.delete_outline),
                                  label: const Text('Hapus'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Future<PdfService> _service(WidgetRef ref) async =>
      PdfService(
        storage: ref.read(localStorageProvider),
        repository: ref.read(pdfRepositoryProvider),
      );

  Future<void> _exportLatestDiagnosis(
      BuildContext context, WidgetRef ref, dynamic record) async {
    final service = await _service(ref);
    try {
      await service.exportDiagnosis(record);
      ref.invalidate(pdfDocumentsProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('PDF diagnosis berhasil disimpan.')),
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

  Future<void> _exportCombined(
      BuildContext context,
      WidgetRef ref,
      List<DiagnosisRecord> records) async {
    final service = await _service(ref);
    try {
      await service.exportCombined(records);
      ref.invalidate(pdfDocumentsProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('PDF gabungan berhasil disimpan.')),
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

  Future<void> _exportGuide(
      BuildContext context, WidgetRef ref, dynamic guide) async {
    final service = await _service(ref);
    try {
      await service.exportGuide(guide);
      ref.invalidate(pdfDocumentsProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('PDF panduan berhasil disimpan.')),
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

  Future<void> _open(
      BuildContext context, WidgetRef ref, PdfDocument document) async {
    final file = ref.read(localStorageProvider).resolve(document.filePath);
    if (!await file.exists()) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('File PDF tidak ditemukan.')),
        );
      }
      return;
    }
    await OpenFilex.open(file.path);
  }

  Future<void> _share(
      BuildContext context, WidgetRef ref, PdfDocument document) async {
    final file = ref.read(localStorageProvider).resolve(document.filePath);
    if (!await file.exists()) return;
    await Printing.sharePdf(
      bytes: await File(file.path).readAsBytes(),
      filename: file.uri.pathSegments.last,
    );
  }

  Future<void> _delete(
      BuildContext context, WidgetRef ref, PdfDocument document) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Hapus PDF?'),
        content: const Text('Salinan PDF ini akan dihapus dari penyimpanan lokal.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Hapus')),
        ],
      ),
    );
    if (result != true) return;
    final file = ref.read(localStorageProvider).resolve(document.filePath);
    if (await file.exists()) await file.delete();
    await ref.read(pdfRepositoryProvider).delete(document.id);
    ref.invalidate(pdfDocumentsProvider);
  }
}
