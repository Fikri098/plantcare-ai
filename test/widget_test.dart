import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:plantcare_ai/app/theme/app_theme.dart';
import 'package:plantcare_ai/data/models/installed_module.dart';
import 'package:plantcare_ai/features/diagnosis/presentation/diagnosis_screen.dart';
import 'package:plantcare_ai/features/modules/data/modules_providers.dart';
import 'package:plantcare_ai/modules/knowledge/disease_info.dart';

void main() {
  test('AppTheme builds light and dark themes', () {
    final light = AppTheme.light();
    final dark = AppTheme.dark();
    expect(light.useMaterial3, isTrue);
    expect(dark.useMaterial3, isTrue);
  });

  testWidgets(
    'diagnosis keeps photo selection available when no module is installed',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            diagnosisModulesProvider.overrideWith(
              (ref) async => const <InstalledModule>[],
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const DiagnosisScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('1. Ambil / pilih foto tanaman'), findsOneWidget);
      expect(find.text('Kamera'), findsOneWidget);
      expect(find.text('2. Konfirmasi jenis tanaman'), findsOneWidget);
      expect(find.text('Belum ada modul diagnosis aktif'), findsOneWidget);
    },
  );

  test('Interactive module flow accepts node_id fixture format', () {
    final flow = InteractiveFlow.fromJson({
      'id': 'test_flow',
      'title': 'Alur Uji',
      'start_node_id': 'q1',
      'nodes': [
        {
          'node_id': 'q1',
          'type': 'question',
          'question': 'Apa gejala utama?',
          'options': [
            {'label': 'Sehat', 'next_node_id': 'r1'},
          ],
        },
        {
          'node_id': 'r1',
          'type': 'result',
          'title': 'Pantau tanaman',
          'body': 'Catat perubahan dalam 3 hari.',
          'related_guide_ids': ['guide_1'],
        },
      ],
    });

    expect(flow.isComplete(), isTrue);
    expect(flow.nodes['q1']?.options.first.nextNodeId, 'r1');
    expect(flow.nodes['r1']?.isTerminal, isTrue);
    expect(flow.nodes['r1']?.guideIds, ['guide_1']);
  });
}
