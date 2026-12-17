import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../../app/di/providers.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../data/models/plant.dart';

final plantsProvider = FutureProvider<List<Plant>>((ref) {
  return ref.watch(plantRepositoryProvider).all();
});

class PlantsScreen extends ConsumerWidget {
  const PlantsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plants = ref.watch(plantsProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tanaman Saya'),
        actions: [
          IconButton(
            tooltip: 'Tambah tanaman',
            onPressed: () => _showPlantDialog(context, ref),
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showPlantDialog(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Tambah tanaman'),
      ),
      body: AsyncValueView(
        value: plants,
        onRetry: () => ref.invalidate(plantsProvider),
        data: (items) {
          if (items.isEmpty) {
            return const EmptyState(
              icon: Icons.yard_outlined,
              title: 'Belum ada tanaman',
              message: 'Tambahkan tanaman untuk melacak profil, diagnosis, perawatan, dan pemantauan.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(AppSpacing.pagePadding),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
            itemBuilder: (_, index) {
              final plant = items[index];
              return AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(plant.name,
                              style: Theme.of(context).textTheme.titleMedium),
                        ),
                        IconButton(
                          tooltip: 'Edit tanaman',
                          onPressed: () => _showPlantDialog(context, ref, plant: plant),
                          icon: const Icon(Icons.edit_outlined),
                        ),
                        IconButton(
                          tooltip: 'Hapus tanaman',
                          onPressed: () => _deletePlant(context, ref, plant),
                          icon: const Icon(Icons.delete_outline),
                        ),
                      ],
                    ),
                    Text('Jenis: ${plant.plantType}${plant.variety == null ? "" : " • Varietas: ${plant.variety}"}'),
                    if (plant.location?.isNotEmpty == true) Text('Lokasi: ${plant.location}'),
                    if (plant.growthStage?.isNotEmpty == true) Text('Fase: ${plant.growthStage}'),
                    if (plant.plantingDate != null)
                      Text('Ditanam: ${Formatters.date(plant.plantingDate!)}'),
                    if (plant.latestCondition?.isNotEmpty == true)
                      Text('Kondisi terbaru: ${plant.latestCondition}',
                          style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _showPlantDialog(BuildContext context, WidgetRef ref, {Plant? plant}) async {
    final name = TextEditingController(text: plant?.name ?? '');
    final type = TextEditingController(text: plant?.plantType ?? '');
    final variety = TextEditingController(text: plant?.variety ?? '');
    final location = TextEditingController(text: plant?.location ?? '');
    final stage = TextEditingController(text: plant?.growthStage ?? '');
    DateTime? plantingDate = plant?.plantingDate;
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(plant == null ? 'Tambah tanaman' : 'Edit tanaman'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: name, decoration: const InputDecoration(labelText: 'Nama tanaman')),
                TextField(controller: type, decoration: const InputDecoration(labelText: 'Jenis tanaman')),
                TextField(controller: variety, decoration: const InputDecoration(labelText: 'Varietas')),
                TextField(controller: location, decoration: const InputDecoration(labelText: 'Lokasi atau area')),
                TextField(controller: stage, decoration: const InputDecoration(labelText: 'Fase pertumbuhan')),
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: plantingDate ?? DateTime.now(),
                      firstDate: DateTime(2000),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (picked != null) setState(() => plantingDate = picked);
                  },
                  child: Text(plantingDate == null
                      ? 'Pilih tanggal tanam'
                      : Formatters.date(plantingDate!)),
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
    if (name.text.trim().isEmpty || type.text.trim().isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Nama dan jenis tanaman wajib diisi.')),
        );
      }
      return;
    }
    final now = DateTime.now();
    final saved = Plant(
      id: plant?.id ?? const Uuid().v4(),
      plantType: type.text.trim(),
      name: name.text.trim(),
      createdAt: plant?.createdAt ?? now,
      updatedAt: now,
      variety: variety.text.trim().isEmpty ? null : variety.text.trim(),
      plantingDate: plantingDate,
      location: location.text.trim().isEmpty ? null : location.text.trim(),
      growthStage: stage.text.trim().isEmpty ? null : stage.text.trim(),
      latestCondition: plant?.latestCondition,
      moduleId: plant?.moduleId,
    );
    await ref.read(plantRepositoryProvider).save(saved);
    ref.invalidate(plantsProvider);
  }

  Future<void> _deletePlant(BuildContext context, WidgetRef ref, Plant plant) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Hapus tanaman?'),
        content: Text('Tanaman ${plant.name} dan catatan terkait akan dihapus.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Hapus')),
        ],
      ),
    );
    if (result == true) {
      await ref.read(plantRepositoryProvider).delete(plant.id);
      ref.invalidate(plantsProvider);
    }
  }
}
