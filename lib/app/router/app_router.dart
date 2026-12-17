import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/diagnosis/presentation/diagnosis_screen.dart';
import '../../features/guides/presentation/guides_screen.dart';
import '../../features/history/presentation/history_screen.dart';
import '../../features/modules/presentation/modules_screen.dart';
import '../../features/plants/presentation/plants_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/shell/presentation/app_shell.dart';
import '../../features/assistant/presentation/assistant_screen.dart';
import '../../features/monitoring/presentation/monitoring_screen.dart';
import '../../features/pdf/presentation/pdf_center_screen.dart';

class AppRoutes {
  static const dashboard = '/';
  static const diagnosis = '/diagnosis';
  static const guides = '/guides';
  static const modules = '/modules';
  static const store = '/store';
  static const plants = '/plants';
  static const monitoring = '/monitoring';
  static const history = '/history';
  static const pdf = '/pdf';
  static const settings = '/settings';
  static const assistant = '/assistant';
  static const more = '/more';
}

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.dashboard,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) => AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: AppRoutes.dashboard, builder: (context, state) => const DashboardScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: AppRoutes.diagnosis, builder: (context, state) => const DiagnosisScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: AppRoutes.guides, builder: (context, state) => const GuidesScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: AppRoutes.modules, builder: (context, state) => const ModulesScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: AppRoutes.more, builder: (context, state) => const _MoreScreen()),
          ]),
        ],
      ),
      GoRoute(path: AppRoutes.store, builder: (context, state) => const ModulesScreen(initialTab: 1)),
      GoRoute(path: AppRoutes.plants, builder: (context, state) => const PlantsScreen()),
      GoRoute(path: AppRoutes.monitoring, builder: (context, state) => const MonitoringScreen()),
      GoRoute(path: AppRoutes.history, builder: (context, state) => const HistoryScreen()),
      GoRoute(path: AppRoutes.pdf, builder: (context, state) => const PdfCenterScreen()),
      GoRoute(path: AppRoutes.settings, builder: (context, state) => const SettingsScreen()),
      GoRoute(path: AppRoutes.assistant, builder: (context, state) => const AssistantScreen()),
    ],
  );
});

class _MoreScreen extends StatelessWidget {
  const _MoreScreen();

  @override
  Widget build(BuildContext context) {
    // This is routed as a tab but the shell shows a menu sheet; keep a fallback.
    return const Scaffold(body: SafeArea(child: Center(child: Text('Menu lainnya'))));
  }
}
