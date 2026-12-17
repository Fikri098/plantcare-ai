import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../../app/di/providers.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../data/models/enums.dart';
import '../../../data/models/monitoring_record.dart';
import '../../../data/models/plant.dart';
import '../../plants/presentation/plants_screen.dart';

final monitoringProvider = FutureProvider<List<MonitoringRecord>>((ref) {
  return ref.watch(monitoringRepositoryProvider).all();
});

class MonitoringScreen extends ConsumerWidget {
  const MonitoringScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final records = ref.watch(monitoringProvider);
    final plants = ref.watch(plantsProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pemantauan'),
        actions: [
          IconButton(
            tooltip: 'Tambah catatan',
            onPressed: () => _showRecordDialog(context, ref),
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showRecordDialog(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Tambah catatan'),
      ),
      body: AsyncValueView(
        value: records,
        onRetry: () => ref.invalidate(monitoringProvider),
        data: (items) => plants.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => EmptyState(
            icon: Icons.error_outline,
            title: 'Tanaman tidak dapat dimuat',
            message: '$error',
          ),
          data: (plantItems) {
            if (items.isEmpty) {
              return EmptyState(
                icon: Icons.monitor_heart_outlined,
                title: 'Belum ada data pemantauan',
                message: plantItems.isEmpty
                    ? 'Tambahkan tanaman terlebih dahulu, lalu catat kondisi pemulihan.'
                    : 'Catat kondisi tanaman untuk membandingkan perkembangan dari waktu ke waktu.',
              );
            }
            final names = {for (final plant in plantItems) plant.id: plant.name};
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
                            child: Text(names[record.plantId] ?? 'Tanaman',
                                style: Theme.of(context).textTheme.titleMedium),
                          ),
                          StatusChip(label: record.status.label, tone: _tone(record.status)),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text('Dicatat: ${Formatters.dateTime(record.createdAt)}'),
                      if (record.nextCheckAt != null)
                        Text('Cek berikutnya: ${Formatters.dateTime(record.nextCheckAt!)}'),
                      if (record.notes?.isNotEmpty == true) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Text(record.notes!),
                      ],
                      if (record.photoPath?.isNotEmpty == true)
                        Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.sm),
                          child: Text('Foto perkembangan tersimpan',
                              style: Theme.of(context).textTheme.bodySmall),
                        ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () => _deleteRecord(context, ref, record),
                          child: const Text('Hapus'),
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  StatusTone _tone(RecoveryStatus status) {
    if (status == RecoveryStatus.improving) return StatusTone.success;
    if (status == RecoveryStatus.worsening || status == RecoveryStatus.requiresExpertReview) {
      return StatusTone.danger;
    }
    return StatusTone.neutral;
  }

  Future<void> _showRecordDialog(BuildContext context, WidgetRef ref) async {
    final plantItems = await ref.read(plantsProvider.future);
    if (!context.mounted) return;
    if (plantItems.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tambahkan tanaman terlebih dahulu.')),
        );
      }
      return;
    }
    final selectedPlant = ValueNotifier<Plant>(plantItems.first);
    final selectedStatus = ValueNotifier<RecoveryStatus>(RecoveryStatus.monitoring);
    final notes = TextEditingController();
    DateTime? nextCheck;
    String? photoPath;
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Catatan pemantauan'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<Plant>(
                  initialValue: plantItems.first,
                  decoration: const InputDecoration(labelText: 'Tanaman'),
                  items: plantItems
                      .map((p) => DropdownMenuItem(value: p, child: Text(p.name)))
                      .toList(),
                  onChanged: (value) {
                    if (value != null) selectedPlant.value = value;
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                DropdownButtonFormField<RecoveryStatus>(
                  initialValue: RecoveryStatus.monitoring,
                  decoration: const InputDecoration(labelText: 'Status'),
                  items: RecoveryStatus.values
                      .map((status) => DropdownMenuItem(
                            value: status,
                            child: Text(status.label),
                          ))
                      .toList(),
                  onChanged: (value) {
                    if (value != null) selectedStatus.value = value;
                  },
                ),
                TextField(
                  controller: notes,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Catatan'),
                ),
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton.icon(
                  onPressed: () async {
                    final file = await ImagePicker().pickImage(
                      source: ImageSource.gallery,
                      imageQuality: 90,
                      maxWidth: 2048,
                      maxHeight: 2048,
                    );
                    if (file == null) return;
                    photoPath = await ref.read(localStorageProvider).saveImage(
                          await file.readAsBytes(),
                        );
                    setState(() {});
                  },
                  icon: const Icon(Icons.photo_outlined),
                  label: Text(photoPath == null ? 'Tambah foto' : 'Foto ditambahkan'),
                ),
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: nextCheck ?? DateTime.now().add(const Duration(days: 7)),
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (picked != null) setState(() => nextCheck = picked);
                  },
                  child: Text(nextCheck == null
                      ? 'Atur jadwal cek berikutnya'
                      : 'Cek: ${Formatters.date(nextCheck!)}'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Batal')),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Simpan')),
          ],
        ),
      ),
    );
    if (result != true) return;
    final record = MonitoringRecord(
      id: const Uuid().v4(),
      plantId: selectedPlant.value.id,
      status: selectedStatus.value,
      notes: notes.text.trim().isEmpty ? null : notes.text.trim(),
      photoPath: photoPath,
      createdAt: DateTime.now(),
      nextCheckAt: nextCheck,
    );
    await ref.read(monitoringRepositoryProvider).add(record);
    await ref.read(plantRepositoryProvider).updateCondition(
          selectedPlant.value.id,
          selectedStatus.value.label,
        );
    ref.invalidate(monitoringProvider);
    ref.invalidate(plantsProvider);
  }

  Future<void> _deleteRecord(
      BuildContext context, WidgetRef ref, MonitoringRecord record) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Hapus catatan?'),
        content: const Text('Catatan pemantauan ini akan dihapus.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Hapus')),
        ],
      ),
    );
    if (result == true) {
      await ref.read(monitoringRepositoryProvider).delete(record.id);
      ref.invalidate(monitoringProvider);
    }
  }
}
