import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/app_router.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/info_banner.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../services/diagnosis_service.dart';
import '../../modules/data/modules_providers.dart';
import '../data/diagnosis_providers.dart';

class DiagnosisScreen extends ConsumerStatefulWidget {
  const DiagnosisScreen({super.key});

  @override
  ConsumerState<DiagnosisScreen> createState() => _DiagnosisScreenState();
}

class _DiagnosisScreenState extends ConsumerState<DiagnosisScreen> {
  final _notesController = TextEditingController();

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final modulesAsync = ref.watch(diagnosisModulesProvider);
    final selected = ref.watch(selectedDiagnosisModuleProvider);
    final image = ref.watch(pickedDiagnosisImageProvider);
    final diagnosisState = ref.watch(diagnosisControllerProvider);
    final hasSelectedModule =
        modulesAsync.asData?.value.any(
          (module) => module.moduleId == selected?.moduleId,
        ) ??
        false;
    final canRunDiagnosis =
        hasSelectedModule &&
        image != null &&
        !diagnosisState.isLoading &&
        !kIsWeb;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Diagnosis Tanaman'),
        actions: [
          IconButton(
            tooltip: 'Riwayat',
            onPressed: () => context.push(AppRoutes.history),
            icon: const Icon(Icons.history),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.pagePadding),
        children: [
          const InfoBanner.warning(
            title: 'Identifikasi otomatis belum tersedia',
            message: 'Model pengenal jenis tanaman belum tersedia. Pilih tanaman secara manual; diagnosis penyakit hanya bisa dilakukan jika modul dan modelnya tersedia.',
          ),
          if (kIsWeb) ...[
            const SizedBox(height: AppSpacing.md),
            const InfoBanner.info(
              title: 'Preview web',
              message: 'Web hanya untuk pratinjau tampilan. Jalankan diagnosis dan penyimpanan foto melalui APK Android.',
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          const SectionHeader(title: '1. Ambil / pilih foto tanaman'),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (image != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.memory(
                      image,
                      height: 220,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  )
                else
                  Container(
                    height: 180,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Theme.of(context)
                          .colorScheme
                          .surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Center(child: Text('Belum ada foto dipilih')),
                  ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    FilledButton.icon(
                      onPressed: () => ref
                          .read(diagnosisControllerProvider.notifier)
                          .pickImage(ImageSource.camera),
                      icon: const Icon(Icons.camera_alt_outlined),
                      label: const Text('Kamera'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => ref
                          .read(diagnosisControllerProvider.notifier)
                          .pickImage(ImageSource.gallery),
                      icon: const Icon(Icons.photo_library_outlined),
                      label: const Text('Galeri'),
                    ),
                    if (image != null)
                      TextButton(
                        onPressed: () => ref
                            .read(diagnosisControllerProvider.notifier)
                            .clearImage(),
                        child: const Text('Hapus foto'),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          const SectionHeader(title: '2. Konfirmasi jenis tanaman'),
          modulesAsync.when(
            data: (modules) {
              if (modules.isEmpty) {
                return AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const InfoBanner.warning(
                        title: 'Belum ada modul diagnosis aktif',
                        message: 'Pasang modul tanaman yang mendukung diagnosis. Draf di Store/Katalog belum bisa dipakai untuk menganalisis foto.',
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      FilledButton.icon(
                        onPressed: () => context.push(AppRoutes.store),
                        icon: const Icon(Icons.storefront_outlined),
                        label: const Text('Buka Store Modul'),
                      ),
                    ],
                  ),
                );
              }
              final effectiveSelected = selected ?? modules.first;
              if (selected == null && modules.isNotEmpty) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) {
                    ref.read(selectedDiagnosisModuleProvider.notifier).state =
                        modules.first;
                  }
                });
              }
              return AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Pengenalan dari foto belum tersedia. Pilih tanaman secara manual untuk menentukan modul diagnosis.',
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    DropdownButtonFormField<String>(
                      initialValue:
                          modules.any(
                            (m) => m.moduleId == effectiveSelected.moduleId,
                          )
                          ? effectiveSelected.moduleId
                          : modules.first.moduleId,
                      decoration: const InputDecoration(
                        labelText: 'Tanaman / modul',
                      ),
                      items: modules
                          .map(
                            (m) => DropdownMenuItem(
                              value: m.moduleId,
                              child: Text(
                                '${m.moduleName}${m.isMock ? " (MOCK)" : ""}',
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (id) {
                        if (id == null) return;
                        final m = modules.firstWhere((e) => e.moduleId == id);
                        ref
                                .read(selectedDiagnosisModuleProvider.notifier)
                                .state =
                            m;
                      },
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Tanaman: ${effectiveSelected.plantName} â€¢ v${effectiveSelected.version} â€¢ ${effectiveSelected.classCount} kelas',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    if (effectiveSelected.isMock)
                      const Padding(
                        padding: EdgeInsets.only(top: AppSpacing.sm),
                        child: InfoBanner.warning(
                          message: AppConstants.mockBanner,
                        ),
                      ),
                  ],
                ),
              );
            },
            loading: () => const Padding(
              padding: EdgeInsets.all(AppSpacing.md),
              child: LinearProgressIndicator(),
            ),
            error: (e, _) => InfoBanner.error(message: '$e'),
          ),
          const SizedBox(height: AppSpacing.lg),
          const SectionHeader(title: '3. Catatan (opsional)'),
          TextField(
            controller: _notesController,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText:
                  'Contoh: bercak muncul 3 hari lalu, daun bawah menguning...',
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton.icon(
            onPressed: canRunDiagnosis
                ? () => ref
                      .read(diagnosisControllerProvider.notifier)
                      .runDiagnosis(
                        notes: _notesController.text.trim().isEmpty
                            ? null
                            : _notesController.text.trim(),
                      )
                : null,
            icon: diagnosisState.isLoading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.biotech_outlined),
            label: Text(
              diagnosisState.isLoading
                  ? 'Menganalisis...'
                  : 'Diagnosis Penyakit',
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          diagnosisState.when(
            data: (result) {
              if (result == null) return const SizedBox.shrink();
              return _DiagnosisResultCard(outcome: result);
            },
            loading: () => const SizedBox.shrink(),
            error: (e, _) => InfoBanner.error(
              title: 'Diagnosis gagal',
              message: e.toString(),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }
}

class _DiagnosisResultCard extends StatelessWidget {
  const _DiagnosisResultCard({required this.outcome});
  final DiagnosisOutcome outcome;

  @override
  Widget build(BuildContext context) {
    final r = outcome.record;
    final theme = Theme.of(context);
    final confidencePct = (r.confidence * 100).toStringAsFixed(1);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Hasil diagnosis'),
        if (r.isMock)
          const Padding(
            padding: EdgeInsets.only(bottom: AppSpacing.sm),
            child: InfoBanner.warning(
              title: 'Hasil MOCK',
              message: AppConstants.mockBanner,
            ),
          ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      r.displayLabel,
                      style: theme.textTheme.headlineSmall,
                    ),
                  ),
                  StatusChip(
                    label: r.status.label,
                    tone: _statusTone(r.status.name),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Keyakinan model: $confidencePct%',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Tanaman: ${r.plantType} â€¢ Modul: ${r.moduleName} v${r.moduleVersion}',
              ),
              Text('Waktu: ${Formatters.dateTime(r.timestamp)}'),
              Text('No. laporan: ${r.reportNumber}'),
              if (r.explanation != null) ...[
                const SizedBox(height: AppSpacing.md),
                Text(r.explanation!, style: theme.textTheme.bodyMedium),
              ],
              const SizedBox(height: AppSpacing.md),
              const InfoBanner.info(message: AppConstants.diagnosisDisclaimer),
              if (r.symptoms.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Text('Gejala terkait', style: theme.textTheme.titleSmall),
                ...r.symptoms.map(
                  (s) => Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text('â€¢ $s'),
                  ),
                ),
              ],
              if (r.recommendations.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Tindakan awal yang disarankan',
                  style: theme.textTheme.titleSmall,
                ),
                ...r.recommendations.map(
                  (s) => Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text('â€¢ $s'),
                  ),
                ),
              ],
              if (r.safety.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Keamanan / catatan penting',
                  style: theme.textTheme.titleSmall,
                ),
                ...r.safety.map(
                  (s) => Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text('â€¢ $s'),
                  ),
                ),
              ],
              if (outcome.topK.length > 1) ...[
                const SizedBox(height: AppSpacing.md),
                Text('Alternatif teratas', style: theme.textTheme.titleSmall),
                ...outcome.topK.map(
                  (a) => Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'â€¢ ${a.displayLabel} (${(a.confidence * 100).toStringAsFixed(1)}%)',
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  StatusTone _statusTone(String status) {
    switch (status) {
      case 'accepted':
        return StatusTone.success;
      case 'lowConfidence':
      case 'unknownClass':
      case 'ambiguous':
        return StatusTone.warning;
      default:
        return StatusTone.danger;
    }
  }
}
