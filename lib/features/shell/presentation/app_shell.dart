import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/app_router.dart';
import '../../../app/theme/app_spacing.dart';

class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _goBranch(int index) {
    navigationShell.goBranch(index, initialLocation: index == navigationShell.currentIndex);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = navigationShell.currentIndex;
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: selected > 4 ? 4 : selected,
        onDestinationSelected: (index) {
          if (index == 4) {
            _showMoreMenu(context);
            return;
          }
          _goBranch(index);
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: 'Beranda'),
          NavigationDestination(icon: Icon(Icons.center_focus_weak_outlined), selectedIcon: Icon(Icons.center_focus_strong), label: 'Diagnosis'),
          NavigationDestination(icon: Icon(Icons.menu_book_outlined), selectedIcon: Icon(Icons.menu_book), label: 'Panduan'),
          NavigationDestination(icon: Icon(Icons.extension_outlined), selectedIcon: Icon(Icons.extension), label: 'Modul'),
          NavigationDestination(icon: Icon(Icons.more_horiz), selectedIcon: Icon(Icons.more_horiz), label: 'Lainnya'),
        ],
      ),
      drawer: Drawer(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              const ListTile(
                leading: Icon(Icons.eco, color: Color(0xFF2D7A5A)),
                title: Text('PlantCare AI'),
                subtitle: Text('Offline-first • Modular'),
              ),
              const Divider(),
              _drawerItem(context, Icons.dashboard_outlined, 'Dashboard', () => _goBranch(0)),
              _drawerItem(context, Icons.center_focus_strong_outlined, 'Diagnosis', () => _goBranch(1)),
              _drawerItem(context, Icons.history, 'Riwayat Diagnosis', () => context.push(AppRoutes.history)),
              _drawerItem(context, Icons.storefront_outlined, 'Modul Tanaman / Store', () => context.push(AppRoutes.store)),
              _drawerItem(context, Icons.extension_outlined, 'Modul Terinstal', () => _goBranch(3)),
              _drawerItem(context, Icons.menu_book_outlined, 'Panduan Perawatan', () => _goBranch(2)),
              _drawerItem(context, Icons.support_agent_outlined, 'Asisten Interaktif', () => context.push(AppRoutes.assistant)),
              _drawerItem(context, Icons.yard_outlined, 'Tanaman Saya', () => context.push(AppRoutes.plants)),
              _drawerItem(context, Icons.monitor_heart_outlined, 'Pemantauan', () => context.push(AppRoutes.monitoring)),
              _drawerItem(context, Icons.picture_as_pdf_outlined, 'Pusat PDF / Ekspor', () => context.push(AppRoutes.pdf)),
              _drawerItem(context, Icons.settings_outlined, 'Pengaturan', () => context.push(AppRoutes.settings)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _drawerItem(BuildContext context, IconData icon, String label, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      onTap: () {
        Navigator.of(context).pop();
        onTap();
      },
    );
  }

  void _showMoreMenu(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              const ListTile(title: Text('Menu lainnya'), subtitle: Text('Fitur tambahan PlantCare AI')),
              ListTile(leading: const Icon(Icons.history), title: const Text('Riwayat Diagnosis'), onTap: () { Navigator.pop(context); context.push(AppRoutes.history); }),
              ListTile(leading: const Icon(Icons.yard_outlined), title: const Text('Tanaman Saya'), onTap: () { Navigator.pop(context); context.push(AppRoutes.plants); }),
              ListTile(leading: const Icon(Icons.monitor_heart_outlined), title: const Text('Pemantauan'), onTap: () { Navigator.pop(context); context.push(AppRoutes.monitoring); }),
              ListTile(leading: const Icon(Icons.support_agent_outlined), title: const Text('Asisten Interaktif'), onTap: () { Navigator.pop(context); context.push(AppRoutes.assistant); }),
              ListTile(leading: const Icon(Icons.picture_as_pdf_outlined), title: const Text('Pusat PDF / Ekspor'), onTap: () { Navigator.pop(context); context.push(AppRoutes.pdf); }),
              ListTile(leading: const Icon(Icons.settings_outlined), title: const Text('Pengaturan'), onTap: () { Navigator.pop(context); context.push(AppRoutes.settings); }),
              const SizedBox(height: AppSpacing.md),
            ],
          ),
        );
      },
    );
  }
}
