import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di/providers.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/info_banner.dart';
import '../../../modules/knowledge/disease_info.dart';

final assistantFlowsProvider = FutureProvider<List<InteractiveFlow>>((ref) async {
  final modules = await ref.watch(moduleRepositoryProvider).all();
  final enabled = modules.where((m) => m.enabled).toList(growable: false);
  final loader = ref.watch(moduleKnowledgeLoaderProvider);
  final flows = <InteractiveFlow>[];
  for (final module in enabled) {
    try {
      final bundle = await loader.load(module);
      flows.addAll(bundle.flows);
    } catch (_) {
      // A damaged module must not prevent other local assistant flows.
    }
  }
  return flows;
});

class AssistantScreen extends ConsumerStatefulWidget {
  const AssistantScreen({super.key});

  @override
  ConsumerState<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends ConsumerState<AssistantScreen> {
  InteractiveFlow? _flow;
  InteractiveNode? _node;

  @override
  Widget build(BuildContext context) {
    final flows = ref.watch(assistantFlowsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Asisten Interaktif')),
      body: AsyncValueView(
        value: flows,
        onRetry: () => ref.invalidate(assistantFlowsProvider),
        data: (items) {
          if (items.isEmpty) {
            return const EmptyState(
              icon: Icons.support_agent_outlined,
              title: 'Asisten siap setelah modul dipasang',
              message: 'Alur asisten bersifat offline dan berasal dari modul tanaman. Modul contoh menyediakan alur pemeriksaan teknis.',
            );
          }
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.pagePadding),
            children: [
              DropdownButtonFormField<InteractiveFlow>(
                initialValue: _flow != null && items.contains(_flow)
                    ? _flow
                    : items.first,
                decoration: const InputDecoration(labelText: 'Alur bantuan'),
                items: items
                    .map((flow) => DropdownMenuItem(value: flow, child: Text(flow.title)))
                    .toList(),
                onChanged: (flow) {
                  if (flow == null) return;
                  setState(() {
                    _flow = flow;
                    _node = flow.nodes[flow.startNodeId];
                  });
                },
              ),
              const SizedBox(height: AppSpacing.md),
              Builder(builder: (_) {
                final flow = _flow ?? items.first;
                _node ??= flow.nodes[flow.startNodeId];
                final node = _node!;
                return AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(flow.title, style: Theme.of(context).textTheme.titleMedium),
                      if (flow.description.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text(flow.description,
                            style: Theme.of(context).textTheme.bodySmall),
                      ],
                      const SizedBox(height: AppSpacing.md),
                      if (!node.isTerminal) ...[
                        Text(node.question,
                            style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: AppSpacing.sm),
                        for (final option in node.options)
                          Padding(
                            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                            child: SizedBox(
                              width: double.infinity,
                              child: OutlinedButton(
                                onPressed: option.nextNodeId == null
                                    ? null
                                    : () => _moveTo(flow, option.nextNodeId!),
                                child: Text(option.label),
                              ),
                            ),
                          ),
                      ] else ...[
                        Text(node.resultTitle ?? 'Hasil',
                            style: Theme.of(context).textTheme.titleMedium),
                        if (node.resultBody != null) ...[
                          const SizedBox(height: AppSpacing.sm),
                          Text(node.resultBody!),
                        ],
                        if (node.safety.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.sm),
                          InfoBanner.warning(
                            title: 'Catatan keselamatan',
                            message: node.safety.join('\n'),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.md),
                        OutlinedButton(
                          onPressed: () => setState(() {
                            _node = flow.nodes[flow.startNodeId];
                          }),
                          child: const Text('Mulai ulang'),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.sm),
                      const InfoBanner.info(
                        message: 'Alur ini berbasis aturan lokal dan tidak menggantikan diagnosis ahli.',
                      ),
                    ],
                  ),
                );
              }),
            ],
          );
        },
      ),
    );
  }

  void _moveTo(InteractiveFlow flow, String nodeId) {
    final next = flow.nodes[nodeId];
    if (next == null) return;
    setState(() => _node = next);
  }
}
